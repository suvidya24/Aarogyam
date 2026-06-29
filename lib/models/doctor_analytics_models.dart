import 'package:fl_chart/fl_chart.dart';

class SeniorDoctorAnalyticsModel {
  // Summary Cards
  final int totalPatients;
  final int totalPrescriptions;
  final int reportsReviewed;
  final int documentsUploaded;
  final int healthGraphsGenerated;
  final int cancelledAppointments;

  // Appointment Status Analysis
  final int totalAppointments;
  final double completionRate;
  final double cancellationRate;
  final int pendingCount;
  final int completedCount;
  final int cancelledCount;
  final int rejectedCount;
  final int rescheduledCount;

  // Patient Analytics
  final int newPatients;
  final int returningPatients;
  final int followUpPatients;
  final double consultationCompletionRate;
  final List<FlSpot> patientTrend;

  // Prescription Analytics
  final int activePrescriptions;
  final int completedPrescriptions;
  final int pendingApproval;
  final int avgPrescriptionsPerDay;
  final List<FlSpot> prescriptionTrend;

  // Health Graph Analysis
  final int graphsViewed;
  final int trendsGenerated;
  final int patientProgressReviewed;
  final int vitalRecordsAnalyzed;
  final List<FlSpot> healthGraphTrend;

  // Other Existing
  final List<double> diseaseDistribution;

  SeniorDoctorAnalyticsModel({
    required this.totalPatients,
    required this.totalPrescriptions,
    required this.reportsReviewed,
    required this.documentsUploaded,
    required this.healthGraphsGenerated,
    required this.cancelledAppointments,
    required this.totalAppointments,
    required this.completionRate,
    required this.cancellationRate,
    required this.pendingCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.rejectedCount,
    required this.rescheduledCount,
    required this.newPatients,
    required this.returningPatients,
    required this.followUpPatients,
    required this.consultationCompletionRate,
    required this.patientTrend,
    required this.activePrescriptions,
    required this.completedPrescriptions,
    required this.pendingApproval,
    required this.avgPrescriptionsPerDay,
    required this.prescriptionTrend,
    required this.graphsViewed,
    required this.trendsGenerated,
    required this.patientProgressReviewed,
    required this.vitalRecordsAnalyzed,
    required this.healthGraphTrend,
    required this.diseaseDistribution,
  });
}

class JuniorDoctorAnalyticsModel {
  // Summary Cards
  final int totalPatients;
  final int prescriptionsAssisted;
  final int reportsUploaded;
  final int documentsUploaded;
  final int healthGraphsReviewed;
  final int cancelledRecords;

  // Appointment Status Analysis
  final int totalAppointments;
  final double completionRate;
  final double cancellationRate;
  final int pendingCount;
  final int completedCount;
  final int cancelledCount;
  final int rejectedCount;
  final int rescheduledCount;

  // Patient Analytics
  final int newPatients;
  final int returningPatients;
  final int followUpPatients;
  final double consultationCompletionRate;
  final List<FlSpot> patientTrend;

  // Prescription Analytics
  final int activePrescriptions;
  final int completedPrescriptions;
  final int pendingApproval;
  final int avgPrescriptionsPerDay;
  final List<FlSpot> prescriptionTrend;

  // Health Graph Analysis
  final int graphsViewed;
  final int trendsGenerated;
  final int patientProgressReviewed;
  final int vitalRecordsAnalyzed;
  final List<FlSpot> healthGraphTrend;

  // Other Existing
  final List<double> workDistribution;

  JuniorDoctorAnalyticsModel({
    required this.totalPatients,
    required this.prescriptionsAssisted,
    required this.reportsUploaded,
    required this.documentsUploaded,
    required this.healthGraphsReviewed,
    required this.cancelledRecords,
    required this.totalAppointments,
    required this.completionRate,
    required this.cancellationRate,
    required this.pendingCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.rejectedCount,
    required this.rescheduledCount,
    required this.newPatients,
    required this.returningPatients,
    required this.followUpPatients,
    required this.consultationCompletionRate,
    required this.patientTrend,
    required this.activePrescriptions,
    required this.completedPrescriptions,
    required this.pendingApproval,
    required this.avgPrescriptionsPerDay,
    required this.prescriptionTrend,
    required this.graphsViewed,
    required this.trendsGenerated,
    required this.patientProgressReviewed,
    required this.vitalRecordsAnalyzed,
    required this.healthGraphTrend,
    required this.workDistribution,
  });
}
