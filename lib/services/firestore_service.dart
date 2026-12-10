import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/incident.dart';
import '../models/polling_result.dart';

/// All database access lives here so screens stay simple.
/// Queries are deliberately index-free: we sort/filter on the device.
class FirestoreService {
  final _db = FirebaseFirestore.instance;

  // ---------- Incidents ----------

  Stream<List<Incident>> incidents() {
    return _db
        .collection('incidents')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((s) => s.docs.map(Incident.fromDoc).toList());
  }

  Stream<List<Incident>> myIncidents(String uid) {
    return _db
        .collection('incidents')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((s) {
      final list = s.docs.map(Incident.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> addIncident(Map<String, dynamic> data) {
    return _db.collection('incidents').add({
      ...data,
      'confirmedBy': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setConfirmed(String incidentId, String uid, bool confirmed) {
    return _db.collection('incidents').doc(incidentId).update({
      'confirmedBy': confirmed ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid]),
    });
  }

  // ---------- Polling unit results ----------

  Stream<List<PollingResult>> results() {
    return _db
        .collection('results')
        .orderBy('createdAt', descending: true)
        .limit(500)
        .snapshots()
        .map((s) => s.docs.map(PollingResult.fromDoc).toList());
  }

  Stream<List<PollingResult>> myResults(String uid) {
    return _db
        .collection('results')
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((s) {
      final list = s.docs.map(PollingResult.fromDoc).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> addResult(Map<String, dynamic> data) {
    return _db.collection('results').add({
      ...data,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
