import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} hr ago';
  if (diff.inDays < 7) return '${diff.inDays} d ago';
  return '${d.day}/${d.month}/${d.year}';
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: error ? Colors.red.shade700 : null,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

/// Shows an image that is stored as a base64 string.
class Base64Image extends StatelessWidget {
  final String data;
  final BoxFit fit;
  final double? height;
  final double? width;
  const Base64Image(this.data, {super.key, this.fit = BoxFit.cover, this.height, this.width});

  @override
  Widget build(BuildContext context) {
    try {
      final Uint8List bytes = base64Decode(data);
      return Image.memory(bytes, fit: fit, height: height, width: width, gaplessPlayback: true);
    } catch (_) {
      return SizedBox(
        height: height,
        width: width,
        child: const Center(child: Icon(Icons.broken_image_outlined)),
      );
    }
  }
}
