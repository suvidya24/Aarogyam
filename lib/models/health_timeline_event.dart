import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Enum for every timeline event type supported by Aarogyam.
enum TimelineEventType {
  appointmentBooked,
  appointmentApproved,
  appointmentCancelled,
  appointmentCompleted,
  appointmentRejected,
  appointmentReferred,
  appointmentEscalated,
  consultationStarted,
  consultationCompleted,
  prescriptionCreated,
  prescriptionUpdated,
  reportUploaded,
  reportUpdated,
  documentUploaded,
  doctorNoteAdded,
  followUpScheduled,
  dietPlanAdded,
  dietPlanUpdated,
  healthGraphAdded,
  profileUpdated,
  emergencyInfoUpdated,
}

/// Extension helpers for [TimelineEventType].
extension TimelineEventTypeX on TimelineEventType {
  // ─── Display label ────────────────────────────────────────────
  String get label {
    switch (this) {
      case TimelineEventType.appointmentBooked:    return 'Appointment Booked';
      case TimelineEventType.appointmentApproved:  return 'Appointment Approved';
      case TimelineEventType.appointmentCancelled: return 'Appointment Cancelled';
      case TimelineEventType.appointmentCompleted: return 'Appointment Completed';
      case TimelineEventType.appointmentRejected:  return 'Appointment Rejected';
      case TimelineEventType.appointmentReferred:  return 'Appointment Referred';
      case TimelineEventType.appointmentEscalated: return 'Appointment Escalated';
      case TimelineEventType.consultationStarted:  return 'Consultation Started';
      case TimelineEventType.consultationCompleted:return 'Consultation Completed';
      case TimelineEventType.prescriptionCreated:  return 'Prescription Added';
      case TimelineEventType.prescriptionUpdated:  return 'Prescription Updated';
      case TimelineEventType.reportUploaded:       return 'Medical Report Uploaded';
      case TimelineEventType.reportUpdated:        return 'Medical Report Updated';
      case TimelineEventType.documentUploaded:     return 'Document Uploaded';
      case TimelineEventType.doctorNoteAdded:      return 'Doctor Note Added';
      case TimelineEventType.followUpScheduled:    return 'Follow-Up Scheduled';
      case TimelineEventType.dietPlanAdded:        return 'Diet & Wellness Plan Added';
      case TimelineEventType.dietPlanUpdated:      return 'Diet & Wellness Plan Updated';
      case TimelineEventType.healthGraphAdded:     return 'Health Graph Added';
      case TimelineEventType.profileUpdated:       return 'Profile Updated';
      case TimelineEventType.emergencyInfoUpdated: return 'Emergency Info Updated';
    }
  }

  // ─── Firestore string key ─────────────────────────────────────
  String get key {
    switch (this) {
      case TimelineEventType.appointmentBooked:    return 'appointmentBooked';
      case TimelineEventType.appointmentApproved:  return 'appointmentApproved';
      case TimelineEventType.appointmentCancelled: return 'appointmentCancelled';
      case TimelineEventType.appointmentCompleted: return 'appointmentCompleted';
      case TimelineEventType.appointmentRejected:  return 'appointmentRejected';
      case TimelineEventType.appointmentReferred:  return 'appointmentReferred';
      case TimelineEventType.appointmentEscalated: return 'appointmentEscalated';
      case TimelineEventType.consultationStarted:  return 'consultationStarted';
      case TimelineEventType.consultationCompleted:return 'consultationCompleted';
      case TimelineEventType.prescriptionCreated:  return 'prescriptionCreated';
      case TimelineEventType.prescriptionUpdated:  return 'prescriptionUpdated';
      case TimelineEventType.reportUploaded:       return 'reportUploaded';
      case TimelineEventType.reportUpdated:        return 'reportUpdated';
      case TimelineEventType.documentUploaded:     return 'documentUploaded';
      case TimelineEventType.doctorNoteAdded:      return 'doctorNoteAdded';
      case TimelineEventType.followUpScheduled:    return 'followUpScheduled';
      case TimelineEventType.dietPlanAdded:        return 'dietPlanAdded';
      case TimelineEventType.dietPlanUpdated:      return 'dietPlanUpdated';
      case TimelineEventType.healthGraphAdded:     return 'healthGraphAdded';
      case TimelineEventType.profileUpdated:       return 'profileUpdated';
      case TimelineEventType.emergencyInfoUpdated: return 'emergencyInfoUpdated';
    }
  }

  // ─── Filter category ──────────────────────────────────────────
  String get filterCategory {
    switch (this) {
      case TimelineEventType.appointmentBooked:
      case TimelineEventType.appointmentApproved:
      case TimelineEventType.appointmentCancelled:
      case TimelineEventType.appointmentCompleted:
      case TimelineEventType.appointmentRejected:
      case TimelineEventType.appointmentReferred:
      case TimelineEventType.appointmentEscalated:
        return 'Appointments';
      case TimelineEventType.prescriptionCreated:
      case TimelineEventType.prescriptionUpdated:
        return 'Prescriptions';
      case TimelineEventType.reportUploaded:
      case TimelineEventType.reportUpdated:
      case TimelineEventType.documentUploaded:
        return 'Reports';
      case TimelineEventType.doctorNoteAdded:
      case TimelineEventType.followUpScheduled:
      case TimelineEventType.consultationStarted:
      case TimelineEventType.consultationCompleted:
      case TimelineEventType.dietPlanAdded:
      case TimelineEventType.dietPlanUpdated:
      case TimelineEventType.healthGraphAdded:
        return 'Doctor Notes';
      case TimelineEventType.profileUpdated:
      case TimelineEventType.emergencyInfoUpdated:
        return 'All Activity';
    }
  }

  // ─── Icon ─────────────────────────────────────────────────────
  IconData get icon {
    switch (this) {
      case TimelineEventType.appointmentBooked:    return Icons.calendar_today_rounded;
      case TimelineEventType.appointmentApproved:  return Icons.check_circle_rounded;
      case TimelineEventType.appointmentCancelled: return Icons.cancel_rounded;
      case TimelineEventType.appointmentCompleted: return Icons.check_circle_outline_rounded;
      case TimelineEventType.appointmentRejected:  return Icons.cancel_outlined;
      case TimelineEventType.appointmentReferred:  return Icons.forward_to_inbox_rounded;
      case TimelineEventType.appointmentEscalated: return Icons.priority_high_rounded;
      case TimelineEventType.consultationStarted:  return Icons.play_circle_fill_rounded;
      case TimelineEventType.consultationCompleted:return Icons.check_circle_rounded;
      case TimelineEventType.prescriptionCreated:  return Icons.medication_rounded;
      case TimelineEventType.prescriptionUpdated:  return Icons.edit_note_rounded;
      case TimelineEventType.reportUploaded:       return Icons.upload_file_rounded;
      case TimelineEventType.reportUpdated:        return Icons.insert_drive_file_rounded;
      case TimelineEventType.documentUploaded:     return Icons.description_rounded;
      case TimelineEventType.doctorNoteAdded:      return Icons.note_alt_rounded;
      case TimelineEventType.followUpScheduled:    return Icons.event_repeat_rounded;
      case TimelineEventType.dietPlanAdded:        return Icons.restaurant_menu_rounded;
      case TimelineEventType.dietPlanUpdated:      return Icons.edit_calendar_rounded;
      case TimelineEventType.healthGraphAdded:     return Icons.show_chart_rounded;
      case TimelineEventType.profileUpdated:       return Icons.person_rounded;
      case TimelineEventType.emergencyInfoUpdated: return Icons.health_and_safety_rounded;
    }
  }

  // ─── Accent colour ────────────────────────────────────────────
  Color get color {
    switch (this) {
      case TimelineEventType.appointmentBooked:    return const Color(0xFF3B82F6);
      case TimelineEventType.appointmentApproved:  return const Color(0xFF10B981);
      case TimelineEventType.appointmentCancelled: return const Color(0xFFEF4444);
      case TimelineEventType.appointmentCompleted: return const Color(0xFF14B8A6);
      case TimelineEventType.appointmentRejected:  return const Color(0xFF6B7280);
      case TimelineEventType.appointmentReferred:  return const Color(0xFF0D9488);
      case TimelineEventType.appointmentEscalated: return const Color(0xFFEA580C);
      case TimelineEventType.consultationStarted:  return const Color(0xFF8B5CF6);
      case TimelineEventType.consultationCompleted:return const Color(0xFF10B981);
      case TimelineEventType.prescriptionCreated:  return const Color(0xFF8B5CF6);
      case TimelineEventType.prescriptionUpdated:  return const Color(0xFF7C3AED);
      case TimelineEventType.reportUploaded:       return const Color(0xFFF59E0B);
      case TimelineEventType.reportUpdated:        return const Color(0xFFD97706);
      case TimelineEventType.documentUploaded:     return const Color(0xFF64748B);
      case TimelineEventType.doctorNoteAdded:      return const Color(0xFF0EA5E9);
      case TimelineEventType.followUpScheduled:    return const Color(0xFFEC4899);
      case TimelineEventType.dietPlanAdded:        return const Color(0xFF22C55E);
      case TimelineEventType.dietPlanUpdated:      return const Color(0xFF16A34A);
      case TimelineEventType.healthGraphAdded:     return const Color(0xFF0284C7);
      case TimelineEventType.profileUpdated:       return const Color(0xFF475569);
      case TimelineEventType.emergencyInfoUpdated: return const Color(0xFFDC2626);
    }
  }
}

/// Parse a [TimelineEventType] from its Firestore key string.
TimelineEventType parseEventType(String key) {
  return TimelineEventType.values.firstWhere(
    (e) => e.key == key,
    orElse: () => TimelineEventType.appointmentBooked,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────────────────────────────────────────────

/// A single entry in the patient's Health Timeline.
class HealthTimelineEvent {
  const HealthTimelineEvent({
    required this.eventId,
    required this.patientId,
    required this.eventType,
    required this.title,
    required this.description,
    required this.createdAt,
    this.doctorId,
    this.doctorName,
    this.sourceDocId,
  });

  final String eventId;
  final String patientId;
  final TimelineEventType eventType;
  final String title;
  final String description;
  final DateTime createdAt;
  final String? doctorId;
  final String? doctorName;
  final String? sourceDocId; // appointment / prescription / report doc ID

  // ── Firestore serialisation ──────────────────────────────────
  factory HealthTimelineEvent.fromMap(Map<String, dynamic> map, String id) {
    return HealthTimelineEvent(
      eventId:     id,
      patientId:   map['patientId']  as String? ?? '',
      eventType:   parseEventType(map['eventType'] as String? ?? ''),
      title:       map['title']       as String? ?? '',
      description: map['description'] as String? ?? '',
      createdAt:  (map['createdAt']  as Timestamp?)?.toDate() ?? DateTime.now(),
      doctorId:    map['doctorId']    as String?,
      doctorName:  map['doctorName']  as String?,
      sourceDocId: map['sourceDocId'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'patientId':   patientId,
    'eventType':   eventType.key,
    'title':       title,
    'description': description,
    'createdAt':   FieldValue.serverTimestamp(),
    if (doctorId   != null) 'doctorId':   doctorId,
    if (doctorName != null) 'doctorName': doctorName,
    if (sourceDocId!= null) 'sourceDocId':sourceDocId,
  };
}
