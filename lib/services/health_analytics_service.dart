import 'package:aarogyam/models/health_analytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/health_timeline_event.dart';
import 'health_timeline_service.dart';

class HealthAnalyticsService {
  final FirebaseFirestore _db;
  static const String _graphsCol = 'health_graphs';
  static const String _recordsCol = 'graph_records';

  HealthAnalyticsService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  // Graph Operations

  Future<String> createGraph(HealthGraph graph) async {
    final docRef = await _db.collection(_graphsCol).add(graph.toMap());
    
    await HealthTimelineService().logEvent(
      patientId: graph.patientId,
      eventType: TimelineEventType.healthGraphAdded,
      title: 'Health Graph Added',
      description: 'Tracking started for .',
      doctorId: null,
      doctorName: null,
      sourceDocId: docRef.id,
    );
    
    return docRef.id;
  }

  Future<void> deleteGraph(String graphId) async {
    // Delete all records associated with this graph
    final recordsSnap = await _db
        .collection(_recordsCol)
        .where('graphId', isEqualTo: graphId)
        .get();

    final batch = _db.batch();
    for (var doc in recordsSnap.docs) {
      batch.delete(doc.reference);
    }
    
    // Delete the graph itself
    batch.delete(_db.collection(_graphsCol).doc(graphId));
    
    await batch.commit();
  }

  Stream<List<HealthGraph>> getGraphsStream(String patientId) {
    return _db
        .collection(_graphsCol)
        .where('patientId', isEqualTo: patientId)
        .snapshots()
        .map((snap) {
          final graphs = snap.docs
              .map((doc) => HealthGraph.fromMap(doc.data(), doc.id))
              .toList();
          graphs.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
          return graphs;
        });
  }

  // Record Operations

  Future<void> addRecord(GraphRecord record) async {
    final batch = _db.batch();
    
    // Add the record
    final recordRef = _db.collection(_recordsCol).doc();
    batch.set(recordRef, record.toMap());

    // Update the graph's updatedAt timestamp
    final graphRef = _db.collection(_graphsCol).doc(record.graphId);
    batch.update(graphRef, {'updatedAt': FieldValue.serverTimestamp()});

    await batch.commit();
  }

  Future<void> updateRecord(String recordId, String graphId, Map<String, dynamic> data) async {
    final batch = _db.batch();
    
    final recordRef = _db.collection(_recordsCol).doc(recordId);
    batch.update(recordRef, data);

    final graphRef = _db.collection(_graphsCol).doc(graphId);
    batch.update(graphRef, {'updatedAt': FieldValue.serverTimestamp()});

    await batch.commit();
  }

  Future<void> deleteRecord(String recordId, String graphId) async {
    final batch = _db.batch();
    
    final recordRef = _db.collection(_recordsCol).doc(recordId);
    batch.delete(recordRef);

    final graphRef = _db.collection(_graphsCol).doc(graphId);
    batch.update(graphRef, {'updatedAt': FieldValue.serverTimestamp()});

    await batch.commit();
  }

  Stream<List<GraphRecord>> getRecordsStream(String graphId) {
    return _db
        .collection(_recordsCol)
        .where('graphId', isEqualTo: graphId)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => GraphRecord.fromMap(doc.data(), doc.id))
            .toList());
  }
}
