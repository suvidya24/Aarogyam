import re
import sys

def patch_model():
    file_path = r'c:\FlutterProject\aarogyam\lib\models\appointment_model.dart'
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    if "final String? completedBy;" not in content:
        content = content.replace(
            "final DateTime? completedAt;",
            "final DateTime? completedAt;\n  final String? completedBy;"
        )
        content = content.replace(
            "this.completedAt,",
            "this.completedAt,\n    this.completedBy,"
        )
        content = content.replace(
            "completedAt: data['completedAt'] is Timestamp \n          ? (data['completedAt'] as Timestamp).toDate() : null,",
            "completedAt: data['completedAt'] is Timestamp \n          ? (data['completedAt'] as Timestamp).toDate() : null,\n      completedBy: data['completedBy']?.toString(),"
        )
        content = content.replace(
            "'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,",
            "'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,\n      'completedBy': completedBy,"
        )

        with open(file_path, 'w', encoding='utf-8') as f:
            f.write(content)
        print("Patched appointment_model.dart")
    else:
        print("appointment_model.dart already patched")

def patch_provider():
    file_path = r'c:\FlutterProject\aarogyam\lib\providers\appointment_provider.dart'
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    # Add getCompletedDoctorAppointmentsStream
    if "getCompletedDoctorAppointmentsStream" not in content:
        stream_def = """  /// Stream: Completed appointments for a specific doctor
  Stream<List<AppointmentModel>> getCompletedDoctorAppointmentsStream(String doctorId) =>
      _service.getDoctorAppointments(doctorId).map((list) => list.where((a) => a.status.toLowerCase() == 'completed').toList());

  /// Stream: Approved appointments for a specific doctor (after admin approval)"""
        
        content = content.replace(
            "  /// Stream: Approved appointments for a specific doctor (after admin approval)",
            stream_def
        )

    # Update completeAppointment
    old_complete = """  Future<void> completeAppointment(String appointmentId) async {
    _setLoading(true);
    try {
      await _service.completeAppointment(appointmentId);
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }"""

    new_complete = """  Future<void> completeAppointment(String appointmentId, String doctorId) async {
    _setLoading(true);
    try {
      await FirebaseFirestore.instance.collection('appointments').doc(appointmentId).update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'completedBy': doctorId,
      });
      notifyListeners();
    } finally {
      _setLoading(false);
    }
  }"""
    
    if old_complete in content:
        # We need to import FirebaseFirestore if not imported
        if "import 'package:cloud_firestore/cloud_firestore.dart';" not in content:
            content = content.replace(
                "import '../services/health_timeline_service.dart';",
                "import '../services/health_timeline_service.dart';\nimport 'package:cloud_firestore/cloud_firestore.dart';"
            )
        content = content.replace(old_complete, new_complete)
        print("Patched appointment_provider.dart")
        
        with open(file_path, 'w', encoding='utf-8') as f:
            f.write(content)
    else:
        print("appointment_provider.dart already patched or couldn't find old_complete")


if __name__ == "__main__":
    patch_model()
    patch_provider()
