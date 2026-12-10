import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants.dart';
import '../models/incident.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';
import '../widgets/cards.dart';

class IncidentDetailScreen extends StatefulWidget {
  final Incident incident;
  const IncidentDetailScreen({super.key, required this.incident});

  @override
  State<IncidentDetailScreen> createState() => _IncidentDetailScreenState();
}

class _IncidentDetailScreenState extends State<IncidentDetailScreen> {
  final _service = FirestoreService();
  late final List<String> _confirmed = List<String>.from(widget.incident.confirmedBy);
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  bool get _iSawIt => _confirmed.contains(_uid);
  bool get _isMine => widget.incident.userId == _uid;

  Future<void> _toggle() async {
    final next = !_iSawIt;
    setState(() => next ? _confirmed.add(_uid) : _confirmed.remove(_uid));
    try {
      await _service.setConfirmed(widget.incident.id, _uid, next);
    } catch (_) {
      if (!mounted) return;
      setState(() => next ? _confirmed.remove(_uid) : _confirmed.add(_uid));
      showSnack(context, 'Could not update. Try again.', error: true);
    }
  }

  Future<void> _openMap() async {
    final i = widget.incident;
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${i.lat},${i.lng}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) showSnack(context, 'Could not open maps.', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.incident;
    final cat = categoryById(i.category);
    return Scaffold(
      appBar: AppBar(title: const Text('Incident')),
      body: ListView(
        children: [
          if (i.images.isNotEmpty)
            SizedBox(
              height: 260,
              child: PageView(
                children: [for (final img in i.images) Base64Image(img, width: double.infinity)],
              ),
            ),
          if (i.images.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Center(
                  child: Text('${i.images.length} photos, swipe to see more',
                      style: Theme.of(context).textTheme.bodySmall)),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Chip(
                  avatar: Icon(cat.icon, size: 18, color: cat.color),
                  label: Text(cat.label),
                ),
                const SizedBox(height: 8),
                Text(i.title,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(DateFormat('EEE d MMM yyyy, h:mm a').format(i.createdAt),
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 14),
                if (i.description.trim().isNotEmpty)
                  Text(i.description, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(i.placeLabel),
                  subtitle: i.lat == null
                      ? const Text('GPS not captured')
                      : Text('${i.lat!.toStringAsFixed(5)}, ${i.lng!.toStringAsFixed(5)}'),
                  trailing: i.lat == null
                      ? null
                      : TextButton.icon(
                          onPressed: _openMap,
                          icon: const Icon(Icons.map_outlined),
                          label: const Text('Map'),
                        ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text('Reported by ${i.authorName}'),
                ),
                const Divider(height: 28),
                Row(
                  children: [
                    const Icon(Icons.visibility_outlined),
                    const SizedBox(width: 8),
                    Text('${_confirmed.length} people also saw this'),
                  ],
                ),
                const SizedBox(height: 12),
                if (!_isMine)
                  FilledButton.tonalIcon(
                    onPressed: _toggle,
                    icon: Icon(_iSawIt ? Icons.check_circle : Icons.visibility),
                    label: Text(_iSawIt ? 'You saw this (tap to undo)' : 'I also saw this'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  )
                else
                  const Text('This is your report.'),
                const SizedBox(height: 16),
                const UnverifiedBanner(text: 'Citizen report, not verified by any authority.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
