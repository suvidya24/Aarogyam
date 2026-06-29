// Removed dart:io import
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aarogyam/providers/medical_report_model.dart';
import 'package:flutter/foundation.dart';
import '../models/health_timeline_event.dart';
import '../services/health_timeline_service.dart';
import '../services/cloudinary_service.dart';


class ReportRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _collection = 'reports';

  Stream<List<MedicalReportModel>> getReportsStream(
    String patientId, {
    String? category,
  }) {
    Query query = _firestore
        .collection(_collection)
        .where('patientId', isEqualTo: patientId);

    if (category != null && category != 'All') {
      query = query.where('category', isEqualTo: category);
    }

    return query
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MedicalReportModel.fromFirestore(doc))
              .toList(),
        );
  }

  Future<Map<String, dynamic>?> uploadDocument(Uint8List fileBytes, String fileName, String category, String patientId, {String? appointmentId, Function(double)? onProgress}) async {
    return await CloudinaryService.uploadReportDocument(
      fileBytes: fileBytes,
      fileName: fileName,
      category: category,
      patientId: patientId,
      appointmentId: appointmentId,
      onProgress: onProgress,
    );
  }

  Future<void> createReport(MedicalReportModel report, {int? fileSize}) async {
    final docRef = _firestore.collection(_collection).doc();
    final reportData = report.toMap();
    if (fileSize != null) {
      reportData['fileSize'] = fileSize;
    }
    await docRef.set(reportData);
    
    // Log timeline event
    await HealthTimelineService().logEvent(
      patientId: report.patientId,
      eventType: TimelineEventType.reportUploaded,
      title: 'Medical Report Uploaded',
      description: '${report.title} (${report.category}) uploaded${report.uploaderRole != null ? ' by ${report.uploaderRole}' : ''}.',
      doctorId: report.doctorId,
      doctorName: report.doctorName,
      sourceDocId: docRef.id,
    );
  }

  Future<void> updateReport(String reportId, Map<String, dynamic> data) async {
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _firestore.collection(_collection).doc(reportId).update(data);
  }

  Future<void> deleteReport(String id) async {
    try {
      // In a full implementation we would also delete from Cloudinary using admin API
      await _firestore.collection(_collection).doc(id).delete();
    } catch (e) {
      debugPrint('Error deleting report: $e');
      rethrow;
    }
  }

  Stream<List<MedicalReportModel>> getPatientReports(String patientId) {
    return _firestore
        .collection(_collection)
        .where('patientId', isEqualTo: patientId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => MedicalReportModel.fromFirestore(doc)).toList());
  }

  Stream<List<MedicalReportModel>> getAppointmentReports(String appointmentId) {
    return _firestore
        .collection(_collection)
        .where('appointmentId', isEqualTo: appointmentId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => MedicalReportModel.fromFirestore(doc)).toList());
  }

  Stream<List<MedicalReportModel>> getDoctorUploadedReports(String doctorId) {
    return _firestore
        .collection(_collection)
        .where('uploaderId', isEqualTo: doctorId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => MedicalReportModel.fromFirestore(doc)).toList());
  }
}
