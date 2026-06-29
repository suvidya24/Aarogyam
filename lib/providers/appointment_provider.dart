import 'package:flutter/material.dart';
import '../models/appointment_model.dart';
import '../models/health_timeline_event.dart';
import '../services/appointment_service.dart';
import '../services/health_timeline_service.dart';

class AppointmentProvider extends ChangeNotifier {
  final AppointmentService _service = AppointmentService();
  final HealthTimelineService _timeline = HealthTimelineService();
  bool _isLoading = false;

  bool get isLoading => _isLoading;

  // Reactive Streams for the UI
  Stream<List<AppointmentModel>> get allAppointmentsStream =>
      _service.getAllAppointments();

  Future<int> getPatientCount() => _service.getCountByRole('Patient');
  Future<int> getJuniorDoctorCount() =>
      _service.getCountByRole('Junior Doctor');
  Future<int> getSeniorDoctorCount() =>
      _service.getCountByRole('Senior Doctor');
  Future<int> getAdminCount() => _service.getCountByRole('Admin');
  Future<int> getPrescriptionCount() => _service.getPrescriptionCount();
  Future<int> getTodayAppointmentCount() => _service.getTodayAppointmentCount();
  Future<int> getPendingAppointmentCount() => _service.getPendingAppointmentCount();
  Future<int> getCompletedAppointmentCount() => _service.getCompletedAppointmentCount();

  Stream<List<AppointmentModel>> getTodayDoctorAppointmentsStream(String doctorId) =>
      _service.getTodayDoctorAppointmentsStream(doctorId);

  Stream<List<AppointmentModel>> getDoctorAppointmentsStream(String doctorId) =>
      _service.getDoctorAppointments(doctorId);

  Stream<List<AppointmentModel>> getApprovedAppointmentsStream() =>
      _service.getApprovedAppointments();

  Stream<List<AppointmentModel>> getPendingAppointmentsStream() =>
      _service.getPendingAppointments();

  /// Stream: Completed appointments for a specific doctor
  Stream<List<AppointmentModel>> getCompletedDoctorAppointmentsStream(String doctorId) =>
      _service.getDoctorAppointments(doctorId).map((list) => list.where((a) => a.status.toLowerCase() == 'completed').toList());

  /// Stream: Pending appointments for a specific doctor (before admin approval)
  Stream<List<AppointmentModel>> getPendingDoctorAppointmentsStream(String doctorId) =>
      _service.getPendingDoctorAppointments(doctorId);

  /// Stream: Approved appointments for a specific doctor (after admin approval)
  Stream<List<AppointmentModel>> getApprovedDoctorAppointmentsStream(String doctorId) =>
      _service.getApprovedDoctorAppointments(doctorId).map((list) => list.where((a) => a.approvedBy != null && a.approvedAt != null).toList());

  /// Stream: All patient requests (pending + approved) for a specific doctor
  /// This is the "My Patient Requests" section
  Stream<List<AppointmentModel>> getDoctorPatientRequestsStream(String doctorId) =>
      _service.getDoctorPatientRequests(doctorId);

  Stream<List<AppointmentModel>> getPatientHistoryStream(String patientId) =>
      _service.getPatientAppointments(patientId);

  Stream<AppointmentModel?> getLatestUpcomingStream(String patientId) =>
      _service.getLatestUpcomingAppointment(patientId);

  Stream<List<Map<String, dynamic>>> get doctorsStream =>
      _service.getDoctorsStream();


  // Business Logic
  Future<String> bookAppointment(AppointmentModel appointment) async {
    _setLoading(true);
    try {

      final queueNumber = await _service.createAppointment(appointment);

      // ── Log timeline event ──────────────────────────────────
      await _timeline.logEvent(
        patientId:   appointment.patientId,
        eventType:   TimelineEventType.appointmentBooked,
        title:       'Appointment Booked',
        description: 'You booked an appointment with ${appointment.doctorName} on '
            '${appointment.appointmentDate} at ${appointment.appointmentTime}.',
        doctorId:    appointment.doctorId,
        doctorName:  appointment.doctorName,
      );

      notifyListeners();
      return queueNumber;
    } finally {
      _setLoading(false);
    }
  }



  Future<void> updateStatus(String appointmentId, String newStatus) async {
    try {
      await _service.updateAppointmentStatus(appointmentId, newStatus);

      // ── Log timeline event for Approved / Rejected ────────
      final eventType = switch (newStatus.toLowerCase()) {
        'approved'  => TimelineEventType.appointmentApproved,
        'rejected'  => TimelineEventType.appointmentRejected,
        'completed' => TimelineEventType.appointmentCompleted,
        'cancelled' => TimelineEventType.appointmentCancelled,
        _           => null,
      };
      if (eventType != null) {
        // We log with patientId unknown here — doctor dashboard will handle its own log.
        debugPrint('[Timeline] Status updated to $newStatus for $appointmentId');
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error updating appointment: $e');
      rethrow;
    }
  }

  Future<void> rejectAppointment(AppointmentModel appointment, String reason, String rejectedBy) async {
    _setLoading(true);
    try {
      await _service.rejectAppointment(appointment.appointmentId!, reason: reason, rejectedBy: rejectedBy);

      // ── Log timeline event ──────────────────────────────────
      await _timeline.logEvent(
        patientId:   appointment.patientId,
        eventType:   TimelineEventType.appointmentRejected,
        title:       'Appointment Rejected',
        description: 'Your appointment with ${appointment.doctorName} on '
            '${appointment.appointmentDate} was rejected. Reason: $reason',
        doctorId:    appointment.doctorId,
        doctorName:  appointment.doctorName,
        sourceDocId: appointment.appointmentId,
      );
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error rejecting appointment: $e');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> cancelAppointment(AppointmentModel appointment) async {
    if (appointment.status.toLowerCase() == 'completed') {
      throw 'Completed appointments cannot be cancelled.';
    }

    _setLoading(true);
    try {
      await _service.cancelAppointment(appointment.appointmentId!);

      // ── Log timeline event ──────────────────────────────────
      await _timeline.logEvent(
        patientId:   appointment.patientId,
        eventType:   TimelineEventType.appointmentCancelled,
        title:       'Appointment Cancelled',
        description: 'Your appointment with ${appointment.doctorName} on '
            '${appointment.appointmentDate} has been cancelled.',
        doctorId:    appointment.doctorId,
        doctorName:  appointment.doctorName,
        sourceDocId: appointment.appointmentId,
      );
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteAppointment(String id) async {
    _setLoading(true);
    try {
      await _service.deleteAppointment(id);
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
