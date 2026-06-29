import 'package:cloud_firestore/cloud_firestore.dart';

class MedicalReportModel {
  final String id;
  final String patientId;
  final String patientName;
  final String? appointmentId;
  final String? doctorId;
  final String? doctorName;
  final String? uploaderId;
  final String? uploaderRole;
  final String title;
  final String category; // e.g., Radiology, Pathology, Cardiology
  final String? description;
  final String fileUrl; // This will now store Cloudinary secure_url
  final String? cloudinaryPublicId;
  final String fileName;
  final String fileType;
  final int? fileSize;
  final String status;
  final String? hospitalId;
  final DateTime date;
  final DateTime createdAt;
  final DateTime? updatedAt;

  MedicalReportModel({
    required this.id,
    required this.patientId,
    required this.patientName,
    this.appointmentId,
    this.doctorId,
    this.doctorName,
    this.uploaderId,
    this.uploaderRole,
    required this.title,
    required this.category,
    this.description,
    required this.fileUrl,
    this.cloudinaryPublicId,
    required this.fileName,
    required this.fileType,
    this.fileSize,
    this.status = 'verified',
    this.hospitalId,
    required this.date,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'appointmentId': appointmentId,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'uploaderId': uploaderId,
      'uploaderRole': uploaderRole,
      'title': title,
      'category': category,
      'description': description,
      'fileUrl': fileUrl,
      'cloudinaryPublicId': cloudinaryPublicId,
      'fileName': fileName,
      'fileType': fileType,
      'fileSize': fileSize,
      'status': status,
      'hospitalId': hospitalId,
      'date': Timestamp.fromDate(date),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : FieldValue.serverTimestamp(),
    };
  }

  factory MedicalReportModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MedicalReportModel(
      id: doc.id,
      patientId: data['patientId'] ?? '',
      patientName: data['patientName'] ?? '',
      appointmentId: data['appointmentId'],
      doctorId: data['doctorId'],
      doctorName: data['doctorName'],
      uploaderId: data['uploaderId'],
      uploaderRole: data['uploaderRole'],
      title: data['title'] ?? '',
      category: data['category'] ?? 'General',
      description: data['description'],
      fileUrl: data['fileUrl'] ?? '',
      cloudinaryPublicId: data['cloudinaryPublicId'],
      fileName: data['fileName'] ?? 'document.pdf',
      fileType: data['fileType'] ?? 'pdf',
      fileSize: data['fileSize'],
      status: data['status'] ?? 'verified',
      hospitalId: data['hospitalId'],
      date: data['date'] is Timestamp ? (data['date'] as Timestamp).toDate() : DateTime.now(),
      createdAt: data['createdAt'] is Timestamp ? (data['createdAt'] as Timestamp).toDate() : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp ? (data['updatedAt'] as Timestamp).toDate() : null,
    );
  }
}
