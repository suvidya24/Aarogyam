import 'package:cloud_firestore/cloud_firestore.dart';

class HealthAnalyticsModel {
  final String? id;
  final String patientId;
  final String doctorId;
  final String doctorName;
  final double? weight;
  final double? height;
  final double? bmi;
  final String? bloodPressure;
  final double? sugarLevel;
  final int? heartRate;
  final int? oxygenLevel;
  final double? temperature;
  final DateTime createdAt;

  HealthAnalyticsModel({
    this.id,
    required this.patientId,
    required this.doctorId,
    required this.doctorName,
    this.weight,
    this.height,
    this.bmi,
    this.bloodPressure,
    this.sugarLevel,
    this.heartRate,
    this.oxygenLevel,
    this.temperature,
    required this.createdAt,
  });

  factory HealthAnalyticsModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return HealthAnalyticsModel(
      id: doc.id,
      patientId: data['patientId']?.toString() ?? '',
      doctorId: data['doctorId']?.toString() ?? '',
      doctorName: data['doctorName']?.toString() ?? '',
      weight: (data['weight'] as num?)?.toDouble(),
      height: (data['height'] as num?)?.toDouble(),
      bmi: (data['bmi'] as num?)?.toDouble(),
      bloodPressure: data['bloodPressure']?.toString(),
      sugarLevel: (data['sugarLevel'] as num?)?.toDouble(),
      heartRate: (data['heartRate'] as num?)?.toInt(),
      oxygenLevel: (data['oxygenLevel'] as num?)?.toInt(),
      temperature: (data['temperature'] as num?)?.toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'doctorId': doctorId,
      'doctorName': doctorName,
      if (weight != null) 'weight': weight,
      if (height != null) 'height': height,
      if (bmi != null) 'bmi': bmi,
      if (bloodPressure != null) 'bloodPressure': bloodPressure,
      if (sugarLevel != null) 'sugarLevel': sugarLevel,
      if (heartRate != null) 'heartRate': heartRate,
      if (oxygenLevel != null) 'oxygenLevel': oxygenLevel,
      if (temperature != null) 'temperature': temperature,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
