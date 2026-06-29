import 'package:aarogyam/models/health_timeline_event.dart';
import 'package:aarogyam/services/notification_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Service layer for reading and writing [HealthTimelineEvent] documents
/// in the `healthTimeline` Firestore collection.
class HealthTimelineService {
  HealthTimelineService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _col = 'healthTimeline';

  // ── Write a timeline event ────────────────────────────────────

  /// Adds a new event to the `healthTimeline` collection.
  Future<void> addEvent(HealthTimelineEvent event) async {
    try {
      await _db.collection(_col).add(event.toMap());
      
      // Broadcast this timeline event globally
      NotificationService().logNotification(
        title: event.title,
        message: event.description,
        type: event.eventType.name,
      );
    } catch (e) {
      // Non-critical – never break core flows because of timeline writes.
    }
  }

  /// Convenience factory that writes an event directly from field values.
  Future<void> logEvent({
    required String patientId,
    required TimelineEventType eventType,
    required String title,
    required String description,
    String? doctorId,
    String? doctorName,
    String? sourceDocId,
  }) async {
    final event = HealthTimelineEvent(
      eventId:     '',
      patientId:   patientId,
      eventType:   eventType,
      title:       title,
      description: description,
      createdAt:   DateTime.now(),
      doctorId:    doctorId,
      doctorName:  doctorName,
      sourceDocId: sourceDocId,
    );
    await addEvent(event);
  }

  // ── Read streams ───────────────────────────────────────────────

  /// Real-time stream of all events for a patient, newest first.
  Stream<List<HealthTimelineEvent>> getEventsStream(String patientId) {
    return _db
        .collection(_col)
        .where('patientId', isEqualTo: patientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => HealthTimelineEvent.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// One-shot fetch of the 3 most recent follow-up events.
  Future<List<HealthTimelineEvent>> getUpcomingFollowUps(String patientId) async {
    final snap = await _db
        .collection(_col)
        .where('patientId', isEqualTo: patientId)
        .where('eventType', isEqualTo: TimelineEventType.followUpScheduled.key)
        .orderBy('createdAt', descending: true)
        .limit(3)
        .get();
    return snap.docs
        .map((doc) => HealthTimelineEvent.fromMap(doc.data(), doc.id))
        .toList();
  }

  // ── Counts ─────────────────────────────────────────────────────

  Stream<Map<String, int>> getSummaryCountsStream(String patientId) {
    return _db
        .collection(_col)
        .where('patientId', isEqualTo: patientId)
        .snapshots()
        .map((snap) {
      int appointments = 0;
      int prescriptions = 0;
      int reports = 0;
      int doctorNotes = 0;

      for (final doc in snap.docs) {
        final type = parseEventType(doc.data()['eventType'] as String? ?? '');
        switch (type.filterCategory) {
          case 'Appointments':  appointments++;  break;
          case 'Prescriptions': prescriptions++; break;
          case 'Reports':       reports++;       break;
          case 'Doctor Notes':  doctorNotes++;   break;
        }
      }
      return {
        'appointments':  appointments,
        'prescriptions': prescriptions,
        'reports':       reports,
        'doctorNotes':   doctorNotes,
      };
    });
  }
}
