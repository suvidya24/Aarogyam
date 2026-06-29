import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AppointmentModel {
  final String? appointmentId;
  final String patientId;
  final String patientName; // Legacy support or just display name
  final String? patientAccountName;
  final String? patientDisplayName;
  final String? patientEmail;
  final String? patientPhone;
  final String? patientAge;
  final String? patientGender;
  final String? patientBloodGroup;
  final String doctorId;
  final String doctorName;
  final String appointmentDate;
  final String appointmentTime;
  final String status; // pending, approved, completed, cancelled
  final String symptoms;
  final String? diagnosis;
  final int reportsUploadedCount;
  final int prescriptionCount;
  final String? approvedBy;
  final DateTime? approvedAt;
  final DateTime? completedAt;
  final String? completedBy;
  final DateTime? cancelledAt;
  final String? rejectionReason;
  final String? rejectedBy;
  final DateTime? rejectedAt;
  final String? consultationNotes;
  final String? followUpDate;
  final DateTime? createdAt;
  final String? queueNumber;
  
  // Enterprise Architecture Fields
  final String? originalDoctorId;
  final String? originalDoctorName;
  final List<String>? referredDoctors;
  final String? doctorRole;
  final String? specialization;
  final String? escalationStatus;
  final String? lastModifiedBy;
  final DateTime? lastModifiedAt;

  AppointmentModel({
    this.appointmentId,
    required this.patientId,
    required this.patientName,
    this.patientAccountName,
    this.patientDisplayName,
    this.patientEmail,
    this.patientPhone,
    this.patientAge,
    this.patientGender,
    this.patientBloodGroup,
    required this.doctorId,
    required this.doctorName,
    required this.appointmentDate,
    required this.appointmentTime,
    required this.status,
    this.symptoms = '',
    this.diagnosis,
    this.reportsUploadedCount = 0,
    this.prescriptionCount = 0,
    this.approvedBy,
    this.approvedAt,
    this.completedAt,
    this.completedBy,
    this.cancelledAt,
    this.rejectionReason,
    this.rejectedBy,
    this.rejectedAt,
    this.consultationNotes,
    this.followUpDate,
    this.createdAt,
    this.queueNumber,
    this.originalDoctorId,
    this.originalDoctorName,
    this.referredDoctors,
    this.doctorRole,
    this.specialization,
    this.escalationStatus,
    this.lastModifiedBy,
    this.lastModifiedAt,
  });

  factory AppointmentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Safely parse dates which might be strings or Timestamps
    String parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate().toString().split(' ')[0];
      if (val is String) return val;
      return '';
    }

    String parseTime(dynamic val) {
      if (val is Timestamp) {
        final dt = val.toDate();
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
      if (val is String) return val;
      return '';
    }

    final model = AppointmentModel(
      appointmentId: doc.id,
      patientId: data['patientId']?.toString() ?? '',
      patientName: data['patientName']?.toString() ?? '',
      patientAccountName: data['patientAccountName']?.toString(),
      patientDisplayName: data['patientDisplayName']?.toString(),
      patientEmail: data['patientEmail']?.toString(),
      patientPhone: data['patientPhone']?.toString(),
      patientAge: data['patientAge']?.toString(),
      patientGender: data['patientGender']?.toString(),
      patientBloodGroup: data['patientBloodGroup']?.toString(),
      doctorId: data['doctorId']?.toString() ?? '',
      doctorName: data['doctorName']?.toString() ?? '',
      appointmentDate: parseDate(data['appointmentDate']),
      appointmentTime: parseTime(data['appointmentTime']),
      status: data['status']?.toString() ?? 'Pending',
      symptoms: data['symptoms']?.toString() ?? '',
      diagnosis: data['diagnosis']?.toString(),
      reportsUploadedCount: data['reportsUploadedCount'] ?? 0,
      prescriptionCount: data['prescriptionCount'] ?? 0,
      approvedBy: data['approvedBy']?.toString(),
      approvedAt: data['approvedAt'] is Timestamp 
          ? (data['approvedAt'] as Timestamp).toDate() : null,
      completedAt: data['completedAt'] is Timestamp 
          ? (data['completedAt'] as Timestamp).toDate() : null,
      completedBy: data['completedBy']?.toString(),
      cancelledAt: data['cancelledAt'] is Timestamp 
          ? (data['cancelledAt'] as Timestamp).toDate() : null,
      rejectionReason: data['rejectionReason']?.toString(),
      rejectedBy: data['rejectedBy']?.toString(),
      rejectedAt: data['rejectedAt'] is Timestamp 
          ? (data['rejectedAt'] as Timestamp).toDate() : null,
      consultationNotes: data['consultationNotes']?.toString(),
      followUpDate: data['followUpDate']?.toString(),
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : (data['createdAt'] != null ? DateTime.tryParse(data['createdAt'].toString()) : null),
      queueNumber: data['queueNumber']?.toString(),
      originalDoctorId: data['originalDoctorId']?.toString(),
      originalDoctorName: data['originalDoctorName']?.toString(),
      referredDoctors: (data['referredDoctors'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
      doctorRole: data['doctorRole']?.toString(),
      specialization: data['specialization']?.toString(),
      escalationStatus: data['escalationStatus']?.toString(),
      lastModifiedBy: data['lastModifiedBy']?.toString(),
      lastModifiedAt: data['lastModifiedAt'] is Timestamp 
          ? (data['lastModifiedAt'] as Timestamp).toDate() : null,
    );
    
    debugPrint('Appointment: ${model.appointmentId} | Patient: ${model.patientName}');
    
    return model;
  }

  Color getStatusColor() {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'approved':
        return Colors.green;
      case 'in_consultation':
        return Colors.blue;
      case 'cancelled':
      case 'rejected':
        return Colors.red;
      case 'completed':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  Map<String, dynamic> toFirestore() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      if (patientAccountName != null) 'patientAccountName': patientAccountName,
      if (patientDisplayName != null) 'patientDisplayName': patientDisplayName,
      if (patientEmail != null) 'patientEmail': patientEmail,
      if (patientPhone != null) 'patientPhone': patientPhone,
      if (patientAge != null) 'patientAge': patientAge,
      if (patientGender != null) 'patientGender': patientGender,
      if (patientBloodGroup != null) 'patientBloodGroup': patientBloodGroup,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'appointmentDate': appointmentDate,
      'appointmentTime': appointmentTime,
      'status': status,
      'symptoms': symptoms,
      'approvedBy': approvedBy,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'completedBy': completedBy,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (rejectedBy != null) 'rejectedBy': rejectedBy,
      if (rejectedAt != null) 'rejectedAt': Timestamp.fromDate(rejectedAt!),
      if (consultationNotes != null) 'consultationNotes': consultationNotes,
      if (followUpDate != null) 'followUpDate': followUpDate,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      if (queueNumber != null) 'queueNumber': queueNumber,
      if (originalDoctorId != null) 'originalDoctorId': originalDoctorId,
      if (originalDoctorName != null) 'originalDoctorName': originalDoctorName,
      if (referredDoctors != null) 'referredDoctors': referredDoctors,
      if (doctorRole != null) 'doctorRole': doctorRole,
      if (specialization != null) 'specialization': specialization,
      if (escalationStatus != null) 'escalationStatus': escalationStatus,
      if (lastModifiedBy != null) 'lastModifiedBy': lastModifiedBy,
      if (lastModifiedAt != null) 'lastModifiedAt': Timestamp.fromDate(lastModifiedAt!),
    };
  }
}
