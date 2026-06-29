import 'package:aarogyam/models/diet_wellness_plan.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/health_timeline_event.dart';
import 'health_timeline_service.dart';


/// Service for `diet_wellness_plans` Firestore collection.
class DietWellnessService {
  DietWellnessService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  static const _col = 'diet_wellness_plans';

  // ── Save (create or update) ────────────────────────────────────

  /// Creates a new plan document. Returns the new planId.
  Future<String> createPlan(DietWellnessPlan plan) async {
    final ref = await _db.collection(_col).add(plan.toMap());
    
    await HealthTimelineService().logEvent(
      patientId: plan.patientId,
      eventType: TimelineEventType.dietPlanAdded,
      title: 'Diet & Wellness Plan Added',
      description: 'A new diet and wellness plan was created.',
      doctorId: plan.doctorId,
      doctorName: plan.doctorName,
      sourceDocId: ref.id,
    );
    
    return ref.id;
  }

  /// Updates all editable fields of an existing plan.
  Future<void> updatePlan(DietWellnessPlan plan) async {
    await _db.collection(_col).doc(plan.planId).update(plan.toUpdateMap());
    
    await HealthTimelineService().logEvent(
      patientId: plan.patientId,
      eventType: TimelineEventType.dietPlanUpdated,
      title: 'Diet & Wellness Plan Updated',
      description: 'Your diet and wellness plan was updated.',
      doctorId: plan.doctorId,
      doctorName: plan.doctorName,
      sourceDocId: plan.planId,
    );
  }

  // ── Read ───────────────────────────────────────────────────────

  /// Real-time stream of all plans for a patient (History).
  Stream<List<DietWellnessPlan>> getAllPlansStream(String patientId) {
    return _db
        .collection(_col)
        .where('patientId', isEqualTo: patientId)
        .snapshots()
        .map((snap) {
      final plans = snap.docs.map((doc) => DietWellnessPlan.fromMap(doc.data(), doc.id)).toList();
      plans.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return plans;
    });
  }

  /// Real-time stream of all plans for a specific appointment.
  Stream<List<DietWellnessPlan>> getPlansByAppointmentStream(String appointmentId) {
    return _db
        .collection(_col)
        .where('appointmentId', isEqualTo: appointmentId)
        .snapshots()
        .map((snap) {
      final plans = snap.docs.map((doc) => DietWellnessPlan.fromMap(doc.data(), doc.id)).toList();
      plans.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return plans;
    });
  }

  /// Real-time stream of the latest plan for a patient.
  Stream<DietWellnessPlan?> getLatestPlanStream(String patientId) {
    return _db
        .collection(_col)
        .where('patientId', isEqualTo: patientId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      final doc = snap.docs.first;
      return DietWellnessPlan.fromMap(doc.data(), doc.id);
    });
  }

  /// One-shot fetch of the latest plan for a patient.
  Future<DietWellnessPlan?> getLatestPlan(String patientId) async {
    final snap = await _db
        .collection(_col)
        .where('patientId', isEqualTo: patientId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return DietWellnessPlan.fromMap(doc.data(), doc.id);
  }
}
