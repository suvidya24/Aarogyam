import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import '../models/doctor_analytics_models.dart';

class FakeDoctorAnalyticsService {
  final Random _random = Random(123);

  SeniorDoctorAnalyticsModel getSeniorAnalyticsFor(String filter) {
    switch (filter) {
      case 'Today':
        return _generateSeniorData(patients: 18, prescriptions: 12, reports: 8, docs: 5, graphs: 15, cancelled: 2, points: 10, days: 1);
      case 'Weekly':
        return _generateSeniorData(patients: 104, prescriptions: 86, reports: 58, docs: 44, graphs: 91, cancelled: 7, points: 7, days: 7);
      case 'Monthly':
        return _generateSeniorData(patients: 486, prescriptions: 412, reports: 325, docs: 210, graphs: 398, cancelled: 24, points: 12, days: 30);
      case 'Yearly':
      default:
        return _generateSeniorData(patients: 5460, prescriptions: 4820, reports: 3950, docs: 2840, graphs: 4620, cancelled: 180, points: 12, days: 365);
    }
  }

  JuniorDoctorAnalyticsModel getJuniorAnalyticsFor(String filter) {
    switch (filter) {
      case 'Today':
        return _generateJuniorData(patients: 18, prescriptions: 12, reports: 8, docs: 5, graphs: 15, cancelled: 2, points: 10, days: 1);
      case 'Weekly':
        return _generateJuniorData(patients: 104, prescriptions: 86, reports: 58, docs: 44, graphs: 91, cancelled: 7, points: 7, days: 7);
      case 'Monthly':
        return _generateJuniorData(patients: 486, prescriptions: 412, reports: 325, docs: 210, graphs: 398, cancelled: 24, points: 12, days: 30);
      case 'Yearly':
      default:
        return _generateJuniorData(patients: 5460, prescriptions: 4820, reports: 3950, docs: 2840, graphs: 4620, cancelled: 180, points: 12, days: 365);
    }
  }

  SeniorDoctorAnalyticsModel _generateSeniorData({
    required int patients, required int prescriptions, required int reports, required int docs, required int graphs, required int cancelled, required int points, required int days,
  }) {
    int totalApps = patients + cancelled;
    int completed = (totalApps * 0.84).toInt();
    int pending = (totalApps * 0.07).toInt();
    int rejected = (totalApps * 0.01).toInt();
    int rescheduled = (totalApps * 0.04).toInt();
    int cancelledCount = totalApps - completed - pending - rejected - rescheduled;

    return SeniorDoctorAnalyticsModel(
      totalPatients: patients,
      totalPrescriptions: prescriptions,
      reportsReviewed: reports,
      documentsUploaded: docs,
      healthGraphsGenerated: graphs,
      cancelledAppointments: cancelled,
      
      totalAppointments: totalApps,
      completionRate: (completed / totalApps) * 100,
      cancellationRate: (cancelledCount / totalApps) * 100,
      pendingCount: pending,
      completedCount: completed,
      cancelledCount: cancelledCount,
      rejectedCount: rejected,
      rescheduledCount: rescheduled,
      
      newPatients: (patients * 0.3).toInt(),
      returningPatients: (patients * 0.5).toInt(),
      followUpPatients: (patients * 0.2).toInt(),
      consultationCompletionRate: 92.5,
      patientTrend: _generateTrend(points, (i) => patients / points + _random.nextDouble() * (patients / 5)),
      
      activePrescriptions: (prescriptions * 0.15).toInt(),
      completedPrescriptions: (prescriptions * 0.8).toInt(),
      pendingApproval: (prescriptions * 0.05).toInt(),
      avgPrescriptionsPerDay: (prescriptions / days).ceil(),
      prescriptionTrend: _generateTrend(points, (i) => prescriptions / points + _random.nextDouble() * (prescriptions / 4)),
      
      graphsViewed: graphs,
      trendsGenerated: (graphs * 0.6).toInt(),
      patientProgressReviewed: (graphs * 0.75).toInt(),
      vitalRecordsAnalyzed: (graphs * 0.8).toInt(),
      healthGraphTrend: _generateTrend(points, (i) => graphs / points + _random.nextDouble() * (graphs / 5)),
      
      diseaseDistribution: [patients * 0.3, patients * 0.25, patients * 0.2, patients * 0.1, patients * 0.08, patients * 0.07],
    );
  }

  JuniorDoctorAnalyticsModel _generateJuniorData({
    required int patients, required int prescriptions, required int reports, required int docs, required int graphs, required int cancelled, required int points, required int days,
  }) {
    int totalApps = patients + cancelled;
    int completed = (totalApps * 0.84).toInt();
    int pending = (totalApps * 0.07).toInt();
    int rejected = (totalApps * 0.01).toInt();
    int rescheduled = (totalApps * 0.04).toInt();
    int cancelledCount = totalApps - completed - pending - rejected - rescheduled;
    
    return JuniorDoctorAnalyticsModel(
      totalPatients: patients,
      prescriptionsAssisted: prescriptions,
      reportsUploaded: reports,
      documentsUploaded: docs,
      healthGraphsReviewed: graphs,
      cancelledRecords: cancelled,
      
      totalAppointments: totalApps,
      completionRate: (completed / totalApps) * 100,
      cancellationRate: (cancelledCount / totalApps) * 100,
      pendingCount: pending,
      completedCount: completed,
      cancelledCount: cancelledCount,
      rejectedCount: rejected,
      rescheduledCount: rescheduled,
      
      newPatients: (patients * 0.3).toInt(),
      returningPatients: (patients * 0.5).toInt(),
      followUpPatients: (patients * 0.2).toInt(),
      consultationCompletionRate: 92.5,
      patientTrend: _generateTrend(points, (i) => patients / points + _random.nextDouble() * (patients / 5)),
      
      activePrescriptions: (prescriptions * 0.15).toInt(),
      completedPrescriptions: (prescriptions * 0.8).toInt(),
      pendingApproval: (prescriptions * 0.05).toInt(),
      avgPrescriptionsPerDay: (prescriptions / days).ceil(),
      prescriptionTrend: _generateTrend(points, (i) => prescriptions / points + _random.nextDouble() * (prescriptions / 4)),
      
      graphsViewed: graphs,
      trendsGenerated: (graphs * 0.6).toInt(),
      patientProgressReviewed: (graphs * 0.75).toInt(),
      vitalRecordsAnalyzed: (graphs * 0.8).toInt(),
      healthGraphTrend: _generateTrend(points, (i) => graphs / points + _random.nextDouble() * (graphs / 5)),
      
      workDistribution: [0.25, 0.20, 0.15, 0.25, 0.10, 0.05],
    );
  }

  List<FlSpot> _generateTrend(int count, double Function(int) generator) {
    return List.generate(count, (i) => FlSpot(i.toDouble(), generator(i)));
  }
}
