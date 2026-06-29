import 'package:aarogyam/providers/medical_report_model.dart';
import 'package:aarogyam/providers/report_repository.dart';
import 'package:flutter/material.dart';

class ReportProvider extends ChangeNotifier {
  final ReportRepository _repository = ReportRepository();

  bool _isLoading = false;
  String? _errorMessage;
  String _selectedCategory = 'All';

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get selectedCategory => _selectedCategory;

  Stream<List<MedicalReportModel>> getReports(String patientId) {
    return _repository.getReportsStream(patientId, category: _selectedCategory);
  }

  Stream<List<MedicalReportModel>> getPatientReports(String patientId) {
    return _repository.getPatientReports(patientId);
  }

  Stream<List<MedicalReportModel>> getAppointmentReports(String appointmentId) {
    return _repository.getAppointmentReports(appointmentId);
  }

  Stream<List<MedicalReportModel>> getDoctorUploadedReports(String doctorId) {
    return _repository.getDoctorUploadedReports(doctorId);
  }

  /// Update the category filter and notify listeners to rebuild streams
  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  /// Handles PDF upload and metadata storage
  Future<bool> uploadNewReport({
    required String patientId,
    required String patientName,
    String? appointmentId,
    String? doctorId,
    String? doctorName,
    String? uploaderId,
    String? uploaderRole,
    required String title,
    required String category,
    String? description,
    required dynamic fileBytes, // Should be Uint8List
    required String fileName,
    required String fileType,
    required DateTime reportDate,
    Function(double)? onProgress,
  }) async {
    _setLoading(true);
    try {
      final uploadResult = await _repository.uploadDocument(
        fileBytes, fileName, category, patientId, 
        appointmentId: appointmentId,
        onProgress: onProgress,
      );

      if (uploadResult == null) throw 'Upload failed. Could not retrieve Cloudinary URL.';

      final report = MedicalReportModel(
        id: '',
        patientId: patientId,
        patientName: patientName,
        appointmentId: appointmentId,
        doctorId: doctorId,
        doctorName: doctorName,
        uploaderId: uploaderId,
        uploaderRole: uploaderRole,
        title: title,
        category: category,
        description: description,
        fileUrl: uploadResult['url'],
        cloudinaryPublicId: uploadResult['public_id'],
        fileName: fileName,
        fileType: fileType,
        date: reportDate,
        createdAt: DateTime.now(),
      );

      await _repository.createReport(report, fileSize: uploadResult['bytes']);

      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> deleteReport(String id) async {
    try {
      await _repository.deleteReport(id);
    } catch (e) {
      _errorMessage = "Failed to delete report: $e";
      notifyListeners();
    }
  }

  Future<bool> updateReport(String reportId, Map<String, dynamic> data) async {
    _setLoading(true);
    try {
      await _repository.updateReport(reportId, data);
      _errorMessage = null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
