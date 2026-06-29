import 'package:fl_chart/fl_chart.dart';

class AdminAnalyticsModel {
  final int totalPatients;
  final int pendingApprovals;
  final int rejected;
  final int activeDoctors;
  final int completedVisits;
  final int totalAppointments;

  // Graph Data (15-30 data points each)
  final List<FlSpot> patientGrowthSpots;
  final List<double> pendingApprovalValues;
  final List<double> rejectedValues;
  final List<FlSpot> activeDoctorSpots;
  final List<FlSpot> completedVisitSpots;
  final List<FlSpot> appointmentGrowthSpots;

  // Mini graph data (15-30 points)
  final List<FlSpot> miniPatientSpots;
  final List<FlSpot> miniPendingSpots;
  final List<FlSpot> miniRejectedSpots;
  final List<FlSpot> miniDoctorSpots;
  final List<FlSpot> miniCompletedSpots;
  final List<FlSpot> miniAppointmentSpots;

  AdminAnalyticsModel({
    required this.totalPatients,
    required this.pendingApprovals,
    required this.rejected,
    required this.activeDoctors,
    required this.completedVisits,
    required this.totalAppointments,
    required this.patientGrowthSpots,
    required this.pendingApprovalValues,
    required this.rejectedValues,
    required this.activeDoctorSpots,
    required this.completedVisitSpots,
    required this.appointmentGrowthSpots,
    required this.miniPatientSpots,
    required this.miniPendingSpots,
    required this.miniRejectedSpots,
    required this.miniDoctorSpots,
    required this.miniCompletedSpots,
    required this.miniAppointmentSpots,
  });
}
