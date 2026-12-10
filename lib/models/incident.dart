import 'package:cloud_firestore/cloud_firestore.dart';

class Incident {
  final String id;
  final String userId;
  final String category;
  final String title;
  final String description;
  final String state;
  final String lga;
  final String ward;
  final String pollingUnit;
  final String authorName;
  final double? lat;
  final double? lng;
  final List<String> images; // base64 strings
  final DateTime createdAt;
  final List<String> confirmedBy;

  const Incident({
    required this.id,
    required this.userId,
    required this.category,
    required this.title,
    required this.description,
    required this.state,
    required this.lga,
    required this.ward,
    required this.pollingUnit,
    required this.authorName,
    required this.lat,
    required this.lng,
    required this.images,
    required this.createdAt,
    required this.confirmedBy,
  });

  factory Incident.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    return Incident(
      id: d.id,
      userId: (m['userId'] ?? '') as String,
      category: (m['category'] ?? 'other') as String,
      title: (m['title'] ?? '') as String,
      description: (m['description'] ?? '') as String,
      state: (m['state'] ?? '') as String,
      lga: (m['lga'] ?? '') as String,
      ward: (m['ward'] ?? '') as String,
      pollingUnit: (m['pollingUnit'] ?? '') as String,
      authorName: ((m['authorName'] ?? '') as String).trim().isEmpty ? 'Citizen' : (m['authorName'] as String),
      lat: (m['lat'] as num?)?.toDouble(),
      lng: (m['lng'] as num?)?.toDouble(),
      images: List<String>.from(m['images'] ?? const <String>[]),
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      confirmedBy: List<String>.from(m['confirmedBy'] ?? const <String>[]),
    );
  }

  String get placeLabel {
    final parts = [pollingUnit, ward, lga, state].where((e) => e.trim().isNotEmpty);
    return parts.isEmpty ? 'Location not given' : parts.join(', ');
  }
}
