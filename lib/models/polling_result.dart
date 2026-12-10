import 'package:cloud_firestore/cloud_firestore.dart';

class PollingResult {
  final String id;
  final String userId;
  final String authorName;
  final String state;
  final String lga;
  final String ward;
  final String pollingUnit;
  final int registered;
  final int accredited;
  final int totalVotes;
  final Map<String, int> scores;
  final String? sheetImage; // base64 photo of the result sheet
  final DateTime createdAt;

  const PollingResult({
    required this.id,
    required this.userId,
    required this.authorName,
    required this.state,
    required this.lga,
    required this.ward,
    required this.pollingUnit,
    required this.registered,
    required this.accredited,
    required this.totalVotes,
    required this.scores,
    required this.sheetImage,
    required this.createdAt,
  });

  factory PollingResult.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    final raw = Map<String, dynamic>.from(m['scores'] ?? const <String, dynamic>{});
    return PollingResult(
      id: d.id,
      userId: (m['userId'] ?? '') as String,
      authorName: ((m['authorName'] ?? '') as String).trim().isEmpty ? 'Citizen' : (m['authorName'] as String),
      state: (m['state'] ?? '') as String,
      lga: (m['lga'] ?? '') as String,
      ward: (m['ward'] ?? '') as String,
      pollingUnit: (m['pollingUnit'] ?? '') as String,
      registered: (m['registered'] as num?)?.toInt() ?? 0,
      accredited: (m['accredited'] as num?)?.toInt() ?? 0,
      totalVotes: (m['totalVotes'] as num?)?.toInt() ?? 0,
      scores: raw.map((k, v) => MapEntry(k, (v as num).toInt())),
      sheetImage: m['sheetImage'] as String?,
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Entries sorted highest first.
  List<MapEntry<String, int>> get ranked {
    final list = scores.entries.toList();
    list.sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Name of the leading party, or null if there are no scores or it is a tie.
  String? get leader {
    final r = ranked;
    if (r.isEmpty) return null;
    if (r.length > 1 && r[0].value == r[1].value) return null;
    return r.first.key;
  }

  String get placeLabel {
    final parts = [pollingUnit, ward, lga, state].where((e) => e.trim().isNotEmpty);
    return parts.join(', ');
  }
}
