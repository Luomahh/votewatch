import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

/// GPS + camera helpers.
class DeviceService {
  final _picker = ImagePicker();

  /// Returns null if location is off or permission is refused.
  Future<Position?> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Picks a photo, shrinks it, and returns it as base64 (about 60-150 KB).
  /// Photos are stored inside the Firestore document, so no paid Storage plan is needed.
  Future<String?> pickPhoto(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 720,
      maxHeight: 720,
      imageQuality: 55,
    );
    if (file == null) return null;
    return base64Encode(await file.readAsBytes());
  }
}
