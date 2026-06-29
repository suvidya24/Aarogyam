import 'package:cloud_firestore/cloud_firestore.dart';

class HealthGraph {
  final String graphId;
  final String patientId;
  final String patientName;
  final String creatorId;
  final String creatorName;
  final String creatorRole;
  final String graphTitle;
  final String description;
  final String unit;
  final String colorHex;
  final DateTime createdAt;
  final DateTime updatedAt;

  const HealthGraph({
    required this.graphId,
    required this.patientId,
    required this.patientName,
    required this.creatorId,
    required this.creatorName,
    required this.creatorRole,
    required this.graphTitle,
    required this.description,
    required this.unit,
    required this.colorHex,
    required this.createdAt,
    required this.updatedAt,
  });

  factory HealthGraph.fromMap(Map<String, dynamic> map, String id) {
    return HealthGraph(
      graphId: id,
      patientId: map['patientId'] as String? ?? '',
      patientName: map['patientName'] as String? ?? 'Unknown Patient',
      creatorId: map['creatorId'] as String? ?? '',
      creatorName: map['creatorName'] as String? ?? 'Unknown',
      creatorRole: map['creatorRole'] as String? ?? 'Patient',
      graphTitle: map['graphTitle'] as String? ?? '',
      description: map['description'] as String? ?? '',
      unit: map['unit'] as String? ?? '',
      colorHex: map['colorHex'] as String? ?? '#000000',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'patientId': patientId,
      'patientName': patientName,
      'creatorId': creatorId,
      'creatorName': creatorName,
      'creatorRole': creatorRole,
      'graphTitle': graphTitle,
      'description': description,
      'unit': unit,
      'colorHex': colorHex,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

class GraphRecord {
  final String recordId;
  final String graphId;
  final String patientId;
  final DateTime date;
  final double value;
  final String note;
  final DateTime createdAt;

  const GraphRecord({
    required this.recordId,
    required this.graphId,
    required this.patientId,
    required this.date,
    required this.value,
    required this.note,
    required this.createdAt,
  });

  factory GraphRecord.fromMap(Map<String, dynamic> map, String id) {
    return GraphRecord(
      recordId: id,
      graphId: map['graphId'] as String? ?? '',
      patientId: map['patientId'] as String? ?? '',
      date: (map['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      value: (map['value'] as num? ?? 0.0).toDouble(),
      note: map['note'] as String? ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'graphId': graphId,
      'patientId': patientId,
      'date': Timestamp.fromDate(date),
      'value': value,
      'note': note,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
