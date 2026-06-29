import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import '../models/admin_analytics_model.dart';

class FakeAdminAnalyticsService {
  final Random _random = Random(42); // fixed seed for consistent demo

  AdminAnalyticsModel getAnalyticsFor(String filter) {
    switch (filter) {
      case 'Today':
        return _generateData(
          patients: 48,
          pending: 4,
          rejected: 1,
          doctors: 12,
          completed: 41,
          appointments: 62,
          points: 15,
        );
      case 'Weekly':
        return _generateData(
          patients: 326,
          pending: 15,
          rejected: 6,
          doctors: 18,
          completed: 298,
          appointments: 410,
          points: 20,
        );
      case 'Monthly':
        return _generateData(
          patients: 2348,
          pending: 124,
          rejected: 58,
          doctors: 42,
          completed: 1896,
          appointments: 3245,
          points: 25,
        );
      case 'Yearly':
      default:
        return _generateData(
          patients: 24650,
          pending: 542,
          rejected: 186,
          doctors: 55,
          completed: 18750,
          appointments: 32890,
          points: 30,
        );
    }
  }

  AdminAnalyticsModel _generateData({
    required int patients,
    required int pending,
    required int rejected,
    required int doctors,
    required int completed,
    required int appointments,
    required int points,
  }) {
    // Generate mini spots for small graphs (15-30 points)
    List<FlSpot> miniPatientSpots = _generateTrend(points, (i) => i * (patients / points) + _random.nextDouble() * (patients / 10));
    List<FlSpot> miniPendingSpots = _generateTrend(points, (i) => pending / 2 + _random.nextDouble() * pending);
    List<FlSpot> miniRejectedSpots = _generateTrend(points, (i) => max(0, rejected - i * (rejected / points) + _random.nextDouble() * (rejected / 5)));
    List<FlSpot> miniDoctorSpots = _generateTrend(points, (i) => doctors - 2 + _random.nextDouble() * 4);
    List<FlSpot> miniCompletedSpots = _generateTrend(points, (i) => i * (completed / points) + _random.nextDouble() * (completed / 10));
    List<FlSpot> miniAppointmentSpots = _generateTrend(points, (i) => i * (appointments / points) + _random.nextDouble() * (appointments / 10));

    // Generate large graph data
    List<FlSpot> patientGrowth = _generateTrend(12, (i) => i * (patients / 12) + _random.nextDouble() * (patients / 5));
    List<double> pendingApproval = List.generate(12, (i) => pending / 12 + _random.nextDouble() * (pending / 6));
    List<double> rejectedStats = List.generate(12, (i) => max(0, rejected / 12 + _random.nextDouble() * (rejected / 6) - (i * 0.2)));
    List<FlSpot> doctorActivity = _generateTrend(12, (i) => doctors - 5 + _random.nextDouble() * 10);
    List<FlSpot> completedVisits = _generateTrend(12, (i) => i * (completed / 12) + _random.nextDouble() * (completed / 5));
    List<FlSpot> appointmentGrowth = _generateTrend(12, (i) => i * (appointments / 12) + _random.nextDouble() * (appointments / 5));

    return AdminAnalyticsModel(
      totalPatients: patients,
      pendingApprovals: pending,
      rejected: rejected,
      activeDoctors: doctors,
      completedVisits: completed,
      totalAppointments: appointments,
      patientGrowthSpots: patientGrowth,
      pendingApprovalValues: pendingApproval,
      rejectedValues: rejectedStats,
      activeDoctorSpots: doctorActivity,
      completedVisitSpots: completedVisits,
      appointmentGrowthSpots: appointmentGrowth,
      miniPatientSpots: miniPatientSpots,
      miniPendingSpots: miniPendingSpots,
      miniRejectedSpots: miniRejectedSpots,
      miniDoctorSpots: miniDoctorSpots,
      miniCompletedSpots: miniCompletedSpots,
      miniAppointmentSpots: miniAppointmentSpots,
    );
  }

  List<FlSpot> _generateTrend(int count, double Function(int) generator) {
    return List.generate(count, (i) => FlSpot(i.toDouble(), generator(i)));
  }
}
