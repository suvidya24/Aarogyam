import 'package:cloud_firestore/cloud_firestore.dart';

class ConsultationNoteModel {
  final String? id;
  final String patientId;
  final String appointmentId;
  final String doctorId;
  final String doctorName;
  final String observations;
  final String recommendations;
  final String nextVisitNotes;
  final String privateNotes;
  final String publicNotes;
  final DateTime createdAt;

  ConsultationNoteModel({
    this.id,
    required this.patientId,
    required this.appointmentId,
    required this.doctorId,
    required this.doctorName,
    this.observations = '',
    this.recommendations = '',
    this.nextVisitNotes = '',
    this.privateNotes = '',
    this.publicNotes = '',
    required this.createdAt,
  });

  factory ConsultationNoteModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ConsultationNoteModel(
      id: doc.id,
      patientId: data['patientId']?.toString() ?? '',
      appointmentId: data['appointmentId']?.toString() ?? '',
      doctorId: data['doctorId']?.toString() ?? '',
      doctorName: data['doctorName']?.toString() ?? '',
      observations: data['observations']?.toString() ?? '',
      recommendations: data['recommendations']?.toString() ?? '',
      nextVisitNotes: data['nextVisitNotes']?.toString() ?? '',
      privateNotes: data['privateNotes']?.toString() ?? '',
      publicNotes: data['publicNotes']?.toString() ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'appointmentId': appointmentId,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'observations': observations,
      'recommendations': recommendations,
      'nextVisitNotes': nextVisitNotes,
      'privateNotes': privateNotes,
      'publicNotes': publicNotes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
