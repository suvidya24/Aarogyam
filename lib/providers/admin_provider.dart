import 'package:flutter/material.dart';
import '../models/appointment_model.dart';
import '../models/app_user.dart';
import '../services/admin_service.dart';

/// Provider class for Admin state management with real-time Firestore data
class AdminProvider extends ChangeNotifier {
  final AdminService _service = AdminService();
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  // ==================== STATISTICS COUNTS ====================

  int todayPatientsCount = 0;
  int pendingApprovalCount = 0;
  int waitingPatientsCount = 0;
  int rejectedAppointmentsCount = 0;
  int completedVisitsCount = 0;
  int activeDoctorsCount = 0;
  bool statsLoading = true;

  Future<void> fetchDashboardStats() async {
    statsLoading = true;
    notifyListeners();
    final results = await Future.wait([
      _service.getTodayPatientsCount(),
      _service.getPendingApprovalCount(),
      _service.getWaitingPatientsCount(),
      _service.getRejectedAppointmentsCount(),
      _service.getCompletedVisitsCount(),
      _service.getActiveDoctorsCount(),
    ]);
    todayPatientsCount = results[0];
    pendingApprovalCount = results[1];
    waitingPatientsCount = results[2];
    rejectedAppointmentsCount = results[3];
    completedVisitsCount = results[4];
    activeDoctorsCount = results[5];
    statsLoading = false;
    notifyListeners();
  }

  // ==================== PENDING APPOINTMENTS ====================

  late final Stream<List<AppointmentModel>> pendingAppointmentsStream =
      _service.getPendingAppointmentsStream();

  late final Stream<List<AppointmentModel>> approvedAppointmentsStream =
      _service.getApprovedAppointmentsStream();

  late final Stream<List<AppointmentModel>> activePatientRecordsStream =
      _service.getActivePatientRecordsStream();

  // ==================== LIVE QUEUE ====================

  late final Stream<List<AppointmentModel>> liveQueueStream =
      _service.getLiveQueueStream();

  /// Get queue status based on waiting patients
  String getQueueStatus(int waitingPatients) {
    return _service.calculateQueueStatus(waitingPatients);
  }

  // ==================== PATIENT RECORDS ====================

  late final Stream<List<AppUser>> allPatientsStream =
      _service.getAllPatientsStream();

  /// Get patient details by ID
  Future<AppUser?> getPatientById(String patientId) async {
    _setLoading(true);
    try {
      return await _service.getPatientById(patientId);
    } catch (e) {
      _setError(e.toString());
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Stream: Get patient's appointment history
  Stream<List<AppointmentModel>> getPatientAppointmentHistory(String patientId) {
    return _service.getPatientAppointmentHistory(patientId);
  }

  // ==================== APPOINTMENT ACTIONS ====================

  /// Approve an appointment
  Future<bool> approveAppointment(String appointmentId, String adminId) async {
    _setLoading(true);
    try {
      await _service.approveAppointment(appointmentId, adminId);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Reject an appointment
  Future<bool> rejectAppointment(String appointmentId) async {
    _setLoading(true);
    try {
      await _service.rejectAppointment(appointmentId);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Reschedule an appointment
  Future<bool> rescheduleAppointment(
    String appointmentId,
    String newDate,
    String newTime,
  ) async {
    _setLoading(true);
    try {
      await _service.rescheduleAppointment(appointmentId, newDate, newTime);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Complete an appointment
  Future<bool> completeAppointment(String appointmentId) async {
    _setLoading(true);
    try {
      await _service.completeAppointment(appointmentId);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Move to consultation
  Future<bool> moveToConsultation(String appointmentId) async {
    _setLoading(true);
    try {
      await _service.moveToConsultation(appointmentId);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Cancel an appointment
  Future<bool> cancelAppointment(String appointmentId) async {
    _setLoading(true);
    try {
      await _service.cancelAppointment(appointmentId);
      _clearError();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ==================== ANALYTICS ====================

  late final Stream<Map<String, int>> weeklyAppointmentStats =
      _service.getWeeklyAppointmentStats();

  // ==================== HELPER METHODS ====================

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    debugPrint('AdminProvider Error: $error');
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }
}