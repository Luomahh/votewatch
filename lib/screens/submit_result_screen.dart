import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../constants.dart';
import '../services/device_service.dart';
import '../services/firestore_service.dart';
import '../services/user_service.dart';
import '../utils/helpers.dart';
import '../widgets/location_fields.dart';
import '../widgets/party_badge.dart';

/// A party that is not in the registered list (for example a newly registered one).
class _CustomParty {
  final int id;
  final TextEditingController name = TextEditingController();
  final TextEditingController votes = TextEditingController();
  _CustomParty(this.id);
}

class SubmitResultScreen extends StatefulWidget {
  const SubmitResultScreen({super.key});

  @override
  State<SubmitResultScreen> createState() => _SubmitResultScreenState();
}

class _SubmitResultScreenState extends State<SubmitResultScreen> {
  final _formKey = GlobalKey<FormState>();
  final _unit = TextEditingController();
  final _registered = TextEditingController();
  final _accredited = TextEditingController();
  final _totalVotes = TextEditingController();

  // One vote field per registered party, keyed by abbreviation.
  final Map<String, TextEditingController> _votes = {
    for (final p in registeredParties) p.abbr: TextEditingController(),
  };

  // Custom rows. Removed rows stay in _allCustom so their controllers are only
  // disposed once, in dispose(), after the widgets using them are gone.
  final List<_CustomParty> _custom = [];
  final List<_CustomParty> _allCustom = [];
  int _nextId = 0;

  final _device = DeviceService();
  final _service = FirestoreService();

  String? _state;
  String? _lga;
  String? _ward;
  bool _showErrors = false;
  bool _showOthers = false;
  String? _sheet;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_unit, _registered, _accredited, _totalVotes]) {
      c.dispose();
    }
    for (final c in _votes.values) {
      c.dispose();
    }
    for (final r in _allCustom) {
      r.name.dispose();
      r.votes.dispose();
    }
    super.dispose();
  }

  void _addCustom() {
    final row = _CustomParty(_nextId++);
    _allCustom.add(row);
    setState(() => _custom.add(row));
  }

  void _removeCustom(_CustomParty row) {
    setState(() => _custom.remove(row));
  }

  Future<void> _pickSheet() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take a photo of the result sheet'),
              onTap: () => Navigator.pop(c, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(c, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final b64 = await _device.pickPhoto(source);
      if (b64 != null && mounted) setState(() => _sheet = b64);
    } catch (_) {
      if (mounted) showSnack(context, 'Could not open the camera or gallery.', error: true);
    }
  }

  int _int(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  /// Every score the user has typed, by party abbreviation. Blank fields are skipped.
  Map<String, int> _collect() {
    final out = <String, int>{};
    _votes.forEach((abbr, c) {
      final n = int.tryParse(c.text.trim());
      if (n != null) out[abbr] = n;
    });
    for (final r in _custom) {
      final name = r.name.text.trim().toUpperCase();
      final n = int.tryParse(r.votes.text.trim());
      if (name.isNotEmpty && n != null) out[name] = n;
    }
    return out;
  }

  String? _preview() {
    final scores = _collect();
    if (scores.isEmpty) return null;
    final sorted = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    if (sorted.first.value == 0) return null;
    if (sorted.length > 1 && sorted[0].value == sorted[1].value) {
      return 'Tie at the top with ${sorted.first.value} votes';
    }
    return 'Winning this unit: ${sorted.first.key} (${sorted.first.value})';
  }

  String? _required(String? v) => (v ?? '').trim().isEmpty ? 'Required' : null;

  String? _number(String? v, {bool optional = false}) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return optional ? null : 'Required';
    final n = int.tryParse(t);
    if (n == null || n < 0) return 'Whole number';
    return null;
  }

  Future<void> _submit() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _showErrors = true);
    if (!formOk) return;
    if (_state == null || _lga == null) {
      showSnack(context, 'Select the state and LGA.', error: true);
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Custom party names must be unique and not repeat a registered party.
    final seen = <String>{};
    for (final r in _custom) {
      final name = r.name.text.trim().toUpperCase();
      if (name.isEmpty) continue;
      if (_votes.containsKey(name) || !seen.add(name)) {
        showSnack(context, 'Party $name is listed twice.', error: true);
        return;
      }
    }

    final scores = _collect();
    if (scores.isEmpty) {
      showSnack(context, 'Enter the votes for at least one party.', error: true);
      return;
    }
    final total = _int(_totalVotes);
    final sum = scores.values.fold<int>(0, (a, b) => a + b);
    final accredited = _int(_accredited);
    final registered = _int(_registered);
    if (sum > total) {
      showSnack(context, 'Party scores add up to $sum, which is more than the $total votes cast.', error: true);
      return;
    }
    if (accredited > 0 && total > accredited) {
      showSnack(context, 'Votes cast ($total) cannot be more than accredited voters ($accredited).', error: true);
      return;
    }
    if (registered > 0 && accredited > registered) {
      showSnack(context, 'Accredited voters cannot be more than registered voters.', error: true);
      return;
    }

    setState(() => _busy = true);
    var queued = false;
    try {
      await _service.addResult({
        'userId': user.uid,
        'authorName': UserService.nameOf(user),
        'state': _state,
        'lga': _lga,
        'ward': _ward ?? '',
        'pollingUnit': _unit.text.trim(),
        'registered': registered,
        'accredited': accredited,
        'totalVotes': total,
        'scores': scores,
        'sheetImage': _sheet,
      }).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      queued = true;
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, 'Could not submit. Please try again.', error: true);
      }
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(queued
          ? 'No connection. Result saved and will upload automatically.'
          : 'Result submitted. Thank you.'),
    ));
  }

  Widget _votesField(TextEditingController c, {bool requireNumber = false}) {
    return SizedBox(
      width: 104,
      child: TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        textAlign: TextAlign.end,
        decoration: const InputDecoration(hintText: '0', isDense: true),
        validator: (v) => requireNumber ? _number(v) : _number(v, optional: true),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _partyRow(PoliticalParty p) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          PartyBadge(abbr: p.abbr, size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.abbr, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          _votesField(_votes[p.abbr]!),
        ],
      ),
    );
  }

  Widget _customRow(_CustomParty r) {
    return Padding(
      key: ValueKey('custom-${r.id}'),
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: r.name,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: 'Party abbreviation', isDense: true),
              validator: (v) {
                if ((v ?? '').trim().isEmpty && r.votes.text.trim().isNotEmpty) {
                  return 'Enter the party';
                }
                return null;
              },
            ),
          ),
          const SizedBox(width: 8),
          _votesField(r.votes),
          IconButton(
            tooltip: 'Remove',
            onPressed: () => _removeCustom(r),
            icon: const Icon(Icons.remove_circle_outline),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview();
    final finalList = registeredParties.where((p) => p.onFinalList);
    final others = registeredParties.where((p) => !p.onFinalList);

    return Scaffold(
      appBar: AppBar(title: const Text('Submit polling unit result')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Where', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            LocationFields(
              state: _state,
              lga: _lga,
              ward: _ward,
              showErrors: _showErrors,
              onChanged: (s, l, w) => setState(() {
                _state = s;
                _lga = l;
                _ward = w;
              }),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _unit,
              decoration: const InputDecoration(
                labelText: 'Polling unit name / code',
                prefixIcon: Icon(Icons.how_to_vote_outlined),
              ),
              validator: _required,
            ),
            const SizedBox(height: 20),
            Text('Turnout', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _registered,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Registered'),
                    validator: (v) => _number(v, optional: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _accredited,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Accredited'),
                    validator: (v) => _number(v, optional: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _totalVotes,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Votes cast'),
                    validator: _number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Votes per party', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              'Copy the scores from the result sheet. Leave a party blank if it has no score.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            for (final p in finalList) _partyRow(p),
            TextButton.icon(
              onPressed: () => setState(() => _showOthers = !_showOthers),
              icon: Icon(_showOthers ? Icons.expand_less : Icons.expand_more),
              label: Text(_showOthers
                  ? 'Hide other registered parties'
                  : 'Show other registered parties (${others.length})'),
            ),
            if (_showOthers) for (final p in others) _partyRow(p),
            for (final r in _custom) _customRow(r),
            TextButton.icon(
              onPressed: _addCustom,
              icon: const Icon(Icons.add),
              label: const Text('Add a party not listed'),
            ),
            if (preview != null)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events_outlined),
                    const SizedBox(width: 8),
                    Expanded(child: Text(preview, style: const TextStyle(fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Text('Proof (recommended)', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('A clear photo of the signed result sheet makes your figures far more credible.'),
            const SizedBox(height: 8),
            if (_sheet != null)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Base64Image(_sheet!, height: 180, width: double.infinity),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: InkWell(
                      onTap: () => setState(() => _sheet = null),
                      child: const CircleAvatar(
                        radius: 13,
                        backgroundColor: Colors.black54,
                        child: Icon(Icons.close, size: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              )
            else
              OutlinedButton.icon(
                onPressed: _pickSheet,
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Add photo of result sheet'),
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _submit,
              icon: _busy
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Icon(Icons.upload),
              label: Text(_busy ? 'Submitting...' : 'Submit result'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter only figures you saw on the result sheet at your polling unit.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
