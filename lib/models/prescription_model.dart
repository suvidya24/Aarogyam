import 'package:aarogyam/models/medicine_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PrescriptionModel {
  final String prescriptionId;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String createdByRole;
  final String createdByName;
  final String? appointmentId;
  final List<MedicineModel> medicines;
  final String notes;
  final DateTime createdAt;

  PrescriptionModel({
    required this.prescriptionId,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.createdByRole,
    required this.createdByName,
    this.appointmentId,
    required this.medicines,
    required this.notes,
    required this.createdAt,
  });

  DateTime get date => createdAt;
  String get title => 'Medical Prescription';


  Map<String, dynamic> toMap() {
    return {
      'prescriptionId': prescriptionId,
      'patientId': patientId,
      'patientName': patientName,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'createdByRole': createdByRole,
      'createdByName': createdByName,
      if (appointmentId != null) 'appointmentId': appointmentId,
      'medicines': medicines.map((m) => m.toMap()).toList(),
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory PrescriptionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    
    return PrescriptionModel(
      prescriptionId: doc.id,
      patientId: data['patientId']?.toString() ?? '',
      patientName: data['patientName']?.toString() ?? 'Unknown Patient',
      doctorId: data['doctorId']?.toString() ?? '',
      doctorName: data['doctorName']?.toString() ?? 'Unknown Doctor',
      createdByRole: data['createdByRole']?.toString() ?? 'Senior Doctor',
      createdByName: data['createdByName']?.toString() ?? data['doctorName']?.toString() ?? 'Unknown',
      appointmentId: data['appointmentId']?.toString(),
      medicines: (data['medicines'] as List? ?? [])
          .map((m) => MedicineModel.fromMap(m as Map<String, dynamic>? ?? {}))
          .toList(),
      notes: data['notes']?.toString() ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
