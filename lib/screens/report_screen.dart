import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../constants.dart';
import '../services/device_service.dart';
import '../services/firestore_service.dart';
import '../services/user_service.dart';
import '../utils/helpers.dart';
import '../widgets/location_fields.dart';

class ReportScreen extends StatefulWidget {
  final VoidCallback onSubmitted;
  const ReportScreen({super.key, required this.onSubmitted});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _maxPhotos = 3;
  static const _maxPayloadChars = 850000; // Firestore documents are capped at 1 MiB

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _unit = TextEditingController();
  final _device = DeviceService();
  final _service = FirestoreService();

  String _category = incidentCategories.first.id;
  String? _state;
  String? _lga;
  String? _ward;
  bool _showErrors = false;
  final List<String> _photos = [];
  Position? _pos;
  bool _locating = false;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _unit.dispose();
    super.dispose();
  }

  Future<void> _captureLocation() async {
    setState(() => _locating = true);
    final p = await _device.currentPosition();
    if (!mounted) return;
    setState(() {
      _pos = p;
      _locating = false;
    });
    if (p == null) {
      showSnack(context, 'Could not get location. Turn on GPS and allow permission.', error: true);
    }
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= _maxPhotos) {
      showSnack(context, 'You can add up to $_maxPhotos photos.');
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take a photo'),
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
      if (b64 != null && mounted) setState(() => _photos.add(b64));
    } catch (_) {
      if (mounted) showSnack(context, 'Could not open the camera or gallery.', error: true);
    }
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
    final payload = _photos.fold<int>(0, (a, b) => a + b.length);
    if (payload > _maxPayloadChars) {
      showSnack(context, 'Photos are too large. Remove one and try again.', error: true);
      return;
    }

    setState(() => _busy = true);
    var queued = false;
    try {
      _pos ??= await _device.currentPosition();
      await _service.addIncident({
        'userId': user.uid,
        'authorName': UserService.nameOf(user),
        'category': _category,
        'title': _title.text.trim(),
        'description': _desc.text.trim(),
        'state': _state,
        'lga': _lga,
        'ward': _ward ?? '',
        'pollingUnit': _unit.text.trim(),
        'lat': _pos?.latitude,
        'lng': _pos?.longitude,
        'images': List<String>.from(_photos),
      }).timeout(const Duration(seconds: 20));
    } on TimeoutException {
      // No internet: Firestore keeps the write and sends it when we are back online.
      queued = true;
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, 'Could not submit. Please try again.', error: true);
      }
      return;
    }
    if (!mounted) return;
    _formKey.currentState!.reset();
    _title.clear();
    _desc.clear();
    _unit.clear();
    setState(() {
      _photos.clear();
      _pos = null;
      _state = null;
      _lga = null;
      _ward = null;
      _showErrors = false;
      _busy = false;
    });
    showSnack(context, queued
        ? 'No connection. Your report is saved and will upload automatically.'
        : 'Report posted. Thank you.');
    widget.onSubmitted();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('What happened?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final c in incidentCategories)
                ChoiceChip(
                  avatar: Icon(c.icon, size: 16, color: c.color),
                  label: Text(c.label),
                  selected: _category == c.id,
                  onSelected: (_) => setState(() => _category = c.id),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Short title', hintText: 'e.g. Thugs snatching ballot box'),
            maxLength: 80,
            validator: (v) => (v ?? '').trim().length < 4 ? 'Enter a short title' : null,
          ),
          TextFormField(
            controller: _desc,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Details (what, who, how many)', alignLabelWithHint: true),
            minLines: 3,
            maxLines: 6,
            maxLength: 600,
            validator: (v) => (v ?? '').trim().length < 10 ? 'Describe what you saw' : null,
          ),
          const SizedBox(height: 8),
          Text('Where did it happen?', style: Theme.of(context).textTheme.titleMedium),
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
                labelText: 'Polling unit / place', prefixIcon: Icon(Icons.how_to_vote_outlined)),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter the polling unit or place' : null,
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(_pos == null ? Icons.location_off_outlined : Icons.my_location,
                  color: _pos == null ? null : Colors.green),
              title: Text(_pos == null ? 'GPS location not captured' : 'Location captured'),
              subtitle: Text(_pos == null
                  ? 'Tap to attach your coordinates (recommended)'
                  : '${_pos!.latitude.toStringAsFixed(5)}, ${_pos!.longitude.toStringAsFixed(5)}'),
              trailing: _locating
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : TextButton(onPressed: _captureLocation, child: Text(_pos == null ? 'Capture' : 'Refresh')),
            ),
          ),
          const SizedBox(height: 8),
          Text('Photos (${_photos.length}/$_maxPhotos)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SizedBox(
            height: 96,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (var i = 0; i < _photos.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Base64Image(_photos[i], height: 96, width: 96),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: InkWell(
                            onTap: () => setState(() => _photos.removeAt(i)),
                            child: const CircleAvatar(
                              radius: 11,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_photos.length < _maxPhotos)
                  InkWell(
                    onTap: _addPhoto,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 96,
                      decoration: BoxDecoration(
                        border: Border.all(color: Theme.of(context).colorScheme.outline),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.add_a_photo_outlined, size: 30),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : _submit,
            icon: _busy
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                : const Icon(Icons.send),
            label: Text(_busy ? 'Posting...' : 'Post report'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          const SizedBox(height: 8),
          Text(
            'Only report what you personally saw. Your email is never shown to other users.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
