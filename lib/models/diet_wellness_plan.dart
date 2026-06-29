import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore collection: diet_wellness_plans
class DietWellnessPlan {
  const DietWellnessPlan({
    required this.planId,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.creatorRole,
    required this.creatorName,
    this.appointmentId,
    required this.breakfast,
    required this.lunch,
    required this.snack,
    required this.dinner,
    required this.waterIntake,
    this.calories,
    required this.startDate,
    required this.endDate,
    this.followUpDate,
    required this.specialInstructions,
    required this.doctorNotes,
    required this.createdAt,
    this.updatedAt,
  });

  final String planId;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String creatorRole;
  final String creatorName;
  final String? appointmentId;
  
  // Meal Plan
  final String breakfast;
  final String lunch;
  final String snack;
  final String dinner;
  final String waterIntake;
  final String? calories;

  // Duration
  final DateTime startDate;
  final DateTime endDate;
  final DateTime? followUpDate;

  // Notes
  final String specialInstructions;
  final String doctorNotes;

  final DateTime createdAt;
  final DateTime? updatedAt;

  // ── Firestore serialisation ──────────────────────────────────
  factory DietWellnessPlan.fromMap(Map<String, dynamic> map, String id) {
    return DietWellnessPlan(
      planId:              id,
      patientId:           map['patientId']           as String? ?? '',
      patientName:         map['patientName']         as String? ?? 'Unknown Patient',
      doctorId:            map['doctorId']            as String? ?? '',
      doctorName:          map['doctorName']          as String? ?? '',
      creatorRole:         map['creatorRole']         as String? ?? 'Senior Doctor',
      creatorName:         map['creatorName']         as String? ?? map['doctorName'] as String? ?? 'Unknown',
      appointmentId:       map['appointmentId']       as String?,
      
      // If legacy 'dietPlan' exists, fallback to it if breakfast is empty
      breakfast:           map['breakfast']           as String? ?? map['dietPlan'] as String? ?? '',
      lunch:               map['lunch']               as String? ?? '',
      snack:               map['snack']               as String? ?? '',
      dinner:              map['dinner']              as String? ?? '',
      waterIntake:         map['waterIntake']         as String? ?? '',
      calories:            map['calories']            as String?,
      
      startDate:           (map['startDate']          as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate:             (map['endDate']            as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 30)),
      followUpDate:        (map['followUpDate']       as Timestamp?)?.toDate(),
      
      // Fallback old fields for backwards compatibility
      specialInstructions: map['specialInstructions'] as String? ?? map['exerciseRecommendation'] as String? ?? '',
      doctorNotes:         map['doctorNotes']         as String? ?? map['additionalAdvice'] as String? ?? '',
      
      createdAt:           (map['createdAt']          as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:           (map['updatedAt']          as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'patientId':           patientId,
    'patientName':         patientName,
    'doctorId':            doctorId,
    'doctorName':          doctorName,
    'creatorRole':         creatorRole,
    'creatorName':         creatorName,
    if (appointmentId != null) 'appointmentId': appointmentId,
    'breakfast':           breakfast,
    'lunch':               lunch,
    'snack':               snack,
    'dinner':              dinner,
    'waterIntake':         waterIntake,
    if (calories != null) 'calories': calories,
    'startDate':           Timestamp.fromDate(startDate),
    'endDate':             Timestamp.fromDate(endDate),
    if (followUpDate != null) 'followUpDate': Timestamp.fromDate(followUpDate!),
    'specialInstructions': specialInstructions,
    'doctorNotes':         doctorNotes,
    'createdAt':           FieldValue.serverTimestamp(),
    'updatedAt':           FieldValue.serverTimestamp(),
  };

  Map<String, dynamic> toUpdateMap() => {
    'breakfast':           breakfast,
    'lunch':               lunch,
    'snack':               snack,
    'dinner':              dinner,
    'waterIntake':         waterIntake,
    if (calories != null) 'calories': calories,
    'startDate':           Timestamp.fromDate(startDate),
    'endDate':             Timestamp.fromDate(endDate),
    if (followUpDate != null) 'followUpDate': Timestamp.fromDate(followUpDate!),
    'specialInstructions': specialInstructions,
    'doctorNotes':         doctorNotes,
    'updatedAt':           FieldValue.serverTimestamp(),
  };
}
