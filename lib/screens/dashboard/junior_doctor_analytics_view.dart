import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../providers/doctor_analytics_provider.dart';
import '../../models/doctor_analytics_models.dart';

class JuniorDoctorAnalyticsView extends StatelessWidget {
  const JuniorDoctorAnalyticsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DoctorAnalyticsProvider>(
      builder: (context, provider, child) {
        final data = provider.juniorData;
        final isDesktop = MediaQuery.sizeOf(context).width > 1100;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummaryCards(data, isDesktop),
            const SizedBox(height: 32),
            _buildAppointmentStatusAnalysis(data, isDesktop),
            const SizedBox(height: 32),
            _buildPatientAnalytics(data, isDesktop),
            const SizedBox(height: 32),
            _buildPrescriptionAnalytics(data, isDesktop),
            const SizedBox(height: 32),
            _buildHealthGraphAnalysis(data, isDesktop),
            const SizedBox(height: 40),
          ],
        );
      },
    );
  }

  Widget _buildSummaryCards(JuniorDoctorAnalyticsModel data, bool isDesktop) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isDesktop ? 6 : 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        _buildAnimatedCard('Total Patients', data.totalPatients, Icons.people_rounded, const Color(0xFF6366F1)),
        _buildAnimatedCard('Prescriptions Assisted', data.prescriptionsAssisted, Icons.medication_rounded, const Color(0xFF10B981)),
        _buildAnimatedCard('Reports Uploaded', data.reportsUploaded, Icons.upload_file_rounded, const Color(0xFFF59E0B)),
        _buildAnimatedCard('Documents Uploaded', data.documentsUploaded, Icons.description_rounded, const Color(0xFFA855F7)),
        _buildAnimatedCard('Health Graphs Reviewed', data.healthGraphsReviewed, Icons.auto_graph_rounded, const Color(0xFF3B82F6)),
        _buildAnimatedCard('Cancelled Records', data.cancelledRecords, Icons.cancel_rounded, const Color(0xFFEC4899)),
      ],
    );
  }

  Widget _buildAnimatedCard(String label, int value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const Spacer(),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 600),
            builder: (context, val, child) => Text(val.toString(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          ),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildAppointmentStatusAnalysis(JuniorDoctorAnalyticsModel data, bool isDesktop) {
    return _ChartCard(
      title: 'Appointment Status Analysis',
      child: isDesktop 
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _buildAppointmentDonutChart(data)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(child: _buildSimpleCard('Total Appointments', data.totalAppointments.toString(), Icons.calendar_month_rounded)),
                          const SizedBox(width: 16),
                          Expanded(child: _buildSimpleCard('Completion Rate', '${data.completionRate.toStringAsFixed(1)}%', Icons.check_circle_rounded, valueColor: const Color(0xFF10B981))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: _buildSimpleCard('Cancellation Rate', '${data.cancellationRate.toStringAsFixed(1)}%', Icons.cancel_rounded, valueColor: const Color(0xFFEF4444))),
                          const SizedBox(width: 16),
                          Expanded(child: _buildSimpleCard('Pending Count', data.pendingCount.toString(), Icons.pending_actions_rounded, valueColor: const Color(0xFFF59E0B))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          )
        : Column(
            children: [
              SizedBox(height: 300, child: _buildAppointmentDonutChart(data)),
              const SizedBox(height: 32),
              Row(
                children: [
                  Expanded(child: _buildSimpleCard('Total Appointments', data.totalAppointments.toString(), Icons.calendar_month_rounded)),
                  const SizedBox(width: 16),
                  Expanded(child: _buildSimpleCard('Completion Rate', '${data.completionRate.toStringAsFixed(1)}%', Icons.check_circle_rounded, valueColor: const Color(0xFF10B981))),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildSimpleCard('Cancellation Rate', '${data.cancellationRate.toStringAsFixed(1)}%', Icons.cancel_rounded, valueColor: const Color(0xFFEF4444))),
                  const SizedBox(width: 16),
                  Expanded(child: _buildSimpleCard('Pending Count', data.pendingCount.toString(), Icons.pending_actions_rounded, valueColor: const Color(0xFFF59E0B))),
                ],
              ),
            ],
          ),
    );
  }

  Widget _buildAppointmentDonutChart(JuniorDoctorAnalyticsModel data) {
    return Column(
      children: [
        SizedBox(
          height: 250,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(enabled: true),
              borderData: FlBorderData(show: false),
              sectionsSpace: 4,
              centerSpaceRadius: 60,
              sections: [
                PieChartSectionData(value: data.completedCount.toDouble(), color: const Color(0xFF10B981), title: '', radius: 30),
                PieChartSectionData(value: data.pendingCount.toDouble(), color: const Color(0xFFF59E0B), title: '', radius: 30),
                PieChartSectionData(value: data.cancelledCount.toDouble(), color: const Color(0xFFEF4444), title: '', radius: 30),
                PieChartSectionData(value: data.rejectedCount.toDouble(), color: const Color(0xFF9CA3AF), title: '', radius: 30),
                PieChartSectionData(value: data.rescheduledCount.toDouble(), color: const Color(0xFF3B82F6), title: '', radius: 30),
              ],
            ),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            _buildLegendItem(const Color(0xFF10B981), 'Completed (${data.completedCount})'),
            _buildLegendItem(const Color(0xFFF59E0B), 'Pending (${data.pendingCount})'),
            _buildLegendItem(const Color(0xFFEF4444), 'Cancelled (${data.cancelledCount})'),
            _buildLegendItem(const Color(0xFF9CA3AF), 'Rejected (${data.rejectedCount})'),
            _buildLegendItem(const Color(0xFF3B82F6), 'Rescheduled (${data.rescheduledCount})'),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF4B5563))),
      ],
    );
  }

  Widget _buildPatientAnalytics(JuniorDoctorAnalyticsModel data, bool isDesktop) {
    return _ChartCard(
      title: 'Patient Analytics',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildMetricTile('Total Patients', data.totalPatients.toString())),
              Expanded(child: _buildMetricTile('New Patients', data.newPatients.toString())),
              Expanded(child: _buildMetricTile('Returning', data.returningPatients.toString())),
              if (isDesktop) Expanded(child: _buildMetricTile('Follow-ups', data.followUpPatients.toString())),
              if (isDesktop) Expanded(child: _buildMetricTile('Completion Rate', '${data.consultationCompletionRate}%')),
            ],
          ),
          if (!isDesktop) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildMetricTile('Follow-ups', data.followUpPatients.toString())),
                Expanded(child: _buildMetricTile('Completion Rate', '${data.consultationCompletionRate}%')),
              ],
            ),
          ],
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1)),
                titlesData: const FlTitlesData(rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.patientTrend,
                    isCurved: true,
                    color: const Color(0xFF6366F1),
                    barWidth: 4,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [const Color(0xFF6366F1).withValues(alpha: 0.3), const Color(0xFF6366F1).withValues(alpha: 0.0)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionAnalytics(JuniorDoctorAnalyticsModel data, bool isDesktop) {
    return _ChartCard(
      title: 'Prescription Analytics',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildMetricTile('Total', data.prescriptionsAssisted.toString())),
              Expanded(child: _buildMetricTile('Active', data.activePrescriptions.toString())),
              Expanded(child: _buildMetricTile('Completed', data.completedPrescriptions.toString())),
              if (isDesktop) Expanded(child: _buildMetricTile('Pending', data.pendingApproval.toString())),
              if (isDesktop) Expanded(child: _buildMetricTile('Avg / Day', data.avgPrescriptionsPerDay.toString())),
            ],
          ),
          if (!isDesktop) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildMetricTile('Pending', data.pendingApproval.toString())),
                Expanded(child: _buildMetricTile('Avg / Day', data.avgPrescriptionsPerDay.toString())),
              ],
            ),
          ],
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1)),
                titlesData: const FlTitlesData(rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.prescriptionTrend,
                    isCurved: true,
                    color: const Color(0xFFF59E0B),
                    barWidth: 4,
                    dotData: const FlDotData(show: false),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthGraphAnalysis(JuniorDoctorAnalyticsModel data, bool isDesktop) {
    return _ChartCard(
      title: 'Health Graph Analysis',
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildMetricTile('Graphs Viewed', data.graphsViewed.toString())),
              Expanded(child: _buildMetricTile('Trends Generated', data.trendsGenerated.toString())),
              if (isDesktop) Expanded(child: _buildMetricTile('Progress Reviewed', data.patientProgressReviewed.toString())),
              if (isDesktop) Expanded(child: _buildMetricTile('Vitals Analyzed', data.vitalRecordsAnalyzed.toString())),
            ],
          ),
          if (!isDesktop) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildMetricTile('Progress Reviewed', data.patientProgressReviewed.toString())),
                Expanded(child: _buildMetricTile('Vitals Analyzed', data.vitalRecordsAnalyzed.toString())),
              ],
            ),
          ],
          const SizedBox(height: 32),
          SizedBox(
            height: 250,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.shade200, strokeWidth: 1)),
                titlesData: const FlTitlesData(rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)), topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: data.healthGraphTrend,
                    isCurved: true,
                    color: const Color(0xFF3B82F6),
                    barWidth: 4,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [const Color(0xFF3B82F6).withValues(alpha: 0.2), const Color(0xFF3B82F6).withValues(alpha: 0.0)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1F2937))),
      ],
    );
  }

  Widget _buildSimpleCard(String title, String value, IconData icon, {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFF6366F1).withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(icon, color: const Color(0xFF6366F1)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: valueColor ?? const Color(0xFF1F2937))),
                Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1F2937), letterSpacing: -0.5)),
          const SizedBox(height: 32),
          child,
        ],
      ),
    );
  }
}
