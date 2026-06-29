import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/models/health_timeline_event.dart';
import 'package:aarogyam/services/health_timeline_service.dart';
import 'package:aarogyam/services/prescription_repository.dart';
import 'package:flutter/material.dart';

class PrescriptionProvider extends ChangeNotifier {
  final PrescriptionRepository _repository = PrescriptionRepository();
  final HealthTimelineService _timeline = HealthTimelineService();

  final List<PrescriptionModel> _prescriptions = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<PrescriptionModel> get prescriptions => _prescriptions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Fetches prescriptions based on user role and ID.
  Stream<List<PrescriptionModel>> getPrescriptions(String role, String userId) {
    return _repository.getPrescriptions(role, userId);
  }

  Future<void> addPrescription(PrescriptionModel prescription) async {
    _setLoading(true);
    try {
      await _repository.savePrescription(prescription);

      // ── Log timeline event ──────────────────────────────────
      await _timeline.logEvent(
        patientId:   prescription.patientId,
        eventType:   TimelineEventType.prescriptionCreated,
        title:       'Prescription Added',
        description: '${prescription.doctorName} added a prescription.',
        doctorId:    prescription.doctorId,
        doctorName:  prescription.doctorName,
        sourceDocId: prescription.prescriptionId,
      );

      _errorMessage = null;
    } catch (e) {
      _errorMessage = "Failed to save prescription: $e";
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deletePrescription(String id) async {
    try {
      await _repository.deletePrescription(id);
    } catch (e) {
      _errorMessage = "Error deleting: $e";
      notifyListeners();
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
