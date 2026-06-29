import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../utils/admin_theme.dart';
import '../../providers/admin_analytics_provider.dart';
import '../../models/admin_analytics_model.dart';

class AdminAnalyticsScreen extends StatelessWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AdminAnalyticsProvider(),
      child: const _AdminAnalyticsScreenContent(),
    );
  }
}

class _AdminAnalyticsScreenContent extends StatefulWidget {
  const _AdminAnalyticsScreenContent();

  @override
  State<_AdminAnalyticsScreenContent> createState() => _AdminAnalyticsScreenContentState();
}

class _AdminAnalyticsScreenContentState extends State<_AdminAnalyticsScreenContent> {
  final List<String> _filters = ['Today', 'Weekly', 'Monthly', 'Yearly'];
  
  // Dynamic Graph Controller State
  int _selectedKpiIndex = 0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width > 1100;
    final isTablet = width > 800 && width <= 1100;

    return Consumer<AdminAnalyticsProvider>(
      builder: (context, provider, child) {
        final data = provider.analyticsData;

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 16, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(provider),
              const SizedBox(height: 32),
              _buildKPIOverview(isDesktop, isTablet, data),
              const SizedBox(height: 32),
              
              _buildDynamicLargeGraph(data),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(AdminAnalyticsProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analytics Dashboard',
              style: AdminTheme.heading.copyWith(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.5),
            ),
            const SizedBox(height: 4),
            Text(
              'Hospital performance and operational insights',
              style: AdminTheme.body.copyWith(color: AdminTheme.textPrimary.withValues(alpha: 0.6), fontWeight: FontWeight.w500),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: AdminTheme.border)),
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: _filters.map((f) => _buildFilterBtn(f, provider)).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: AdminTheme.border)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_month_rounded, color: AdminTheme.textPrimary.withValues(alpha: 0.6), size: 16),
                  const SizedBox(width: 8),
                  Text(provider.getDateRangeText(), style: AdminTheme.body.copyWith(color: AdminTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterBtn(String label, AdminAnalyticsProvider provider) {
    final selected = provider.selectedFilter == label;
    return GestureDetector(
      onTap: () => provider.setFilter(label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(color: selected ? AdminTheme.primary : Colors.transparent, borderRadius: BorderRadius.circular(20)),
        child: Text(
          label,
          style: AdminTheme.body.copyWith(
            color: selected ? Colors.white : AdminTheme.textPrimary.withValues(alpha: 0.7),
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildKPIOverview(bool isDesktop, bool isTablet, AdminAnalyticsModel data) {
    int crossAxisCount = isDesktop ? 6 : (isTablet ? 3 : 2);
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        _buildKPICard(0, 'Total Patients', data.totalPatients, true, Icons.group_rounded, AdminTheme.primary, data.miniPatientSpots),
        _buildKPICard(1, 'Pending Approvals', data.pendingApprovals, false, Icons.pending_actions_rounded, AdminTheme.warning, data.miniPendingSpots),
        _buildKPICard(2, 'Rejected', data.rejected, false, Icons.highlight_off_rounded, AdminTheme.danger, data.miniRejectedSpots),
        _buildKPICard(3, 'Active Doctors', data.activeDoctors, true, Icons.medical_services_rounded, AdminTheme.secondary, data.miniDoctorSpots),
        _buildKPICard(4, 'Completed Visits', data.completedVisits, true, Icons.check_circle_outline_rounded, AdminTheme.success, data.miniCompletedSpots),
        _buildKPICard(5, 'Total Appointments', data.totalAppointments, true, Icons.event_available_rounded, AdminTheme.primary, data.miniAppointmentSpots),
      ],
    );
  }

  Widget _buildKPICard(int index, String label, int value, bool isPositive, IconData icon, Color color, List<FlSpot> miniGraphSpots) {
    final bool isSelected = _selectedKpiIndex == index;
    
    return GestureDetector(
      onTap: () => setState(() => _selectedKpiIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.05) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : AdminTheme.border, width: isSelected ? 2 : 1),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: color, size: 20),
                ),
                // Removed percentage badges as requested
              ],
            ),
            const Spacer(),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: value),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (context, val, child) {
                // Format with commas if over 999
                String formatted = val.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
                return Text(formatted, style: AdminTheme.heading.copyWith(fontSize: 26, fontWeight: FontWeight.w800));
              },
            ),
            FittedBox(fit: BoxFit.scaleDown, child: Text(label, style: AdminTheme.caption.copyWith(fontWeight: FontWeight.w600, color: AdminTheme.textPrimary.withValues(alpha: 0.6)))),
            const SizedBox(height: 8),
            SizedBox(
              height: 20,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false), 
                  titlesData: const FlTitlesData(show: false), 
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: miniGraphSpots,
                      isCurved: true, 
                      color: isPositive ? AdminTheme.success : AdminTheme.danger, 
                      barWidth: 2, 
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
      ),
    );
  }

  Widget _buildCardWrap({Key? key, required String title, String? subtitle, required Widget child}) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AdminTheme.border),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AdminTheme.title.copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: AdminTheme.caption.copyWith(color: AdminTheme.textPrimary.withValues(alpha: 0.6))),
          ],
          const SizedBox(height: 32),
          child,
        ],
      ),
    );
  }
  
  Widget _buildDynamicLargeGraph(AdminAnalyticsModel data) {
    Widget graphWidget;
    switch (_selectedKpiIndex) {
      case 0: // Total Patients
        graphWidget = _buildAreaChart('Patient Growth Trend', 'Monthly Patient Registration Growth', AdminTheme.primary, data.patientGrowthSpots);
        break;
      case 1: // Pending Approvals
        graphWidget = _buildBarChart('Pending Approval Trend', 'Monthly Pending Appointment Requests', AdminTheme.warning, data.pendingApprovalValues);
        break;
      case 2: // Rejected Appointments
        graphWidget = _buildBarChart('Rejected Appointment Analysis', 'Monthly Rejected Appointment Statistics', AdminTheme.danger, data.rejectedValues);
        break;
      case 3: // Active Doctors
        graphWidget = _buildLineChart('Doctor Activity Trend', 'Monthly Active Doctor Availability', AdminTheme.secondary, data.activeDoctorSpots);
        break;
      case 4: // Completed Visits
        graphWidget = _buildAreaChart('Completed Visits Trend', 'Monthly Completed Consultation Statistics', AdminTheme.success, data.completedVisitSpots);
        break;
      case 5: // Total Appointments
        graphWidget = _buildLineChart('Appointment Growth Analysis', 'Monthly Appointment Growth Statistics', AdminTheme.primary, data.appointmentGrowthSpots);
        break;
      default:
        graphWidget = const SizedBox();
    }
    
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation, 
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.0, 0.02), end: Offset.zero).animate(animation), 
            child: child
          )
        );
      },
      child: graphWidget,
    );
  }

  FlTitlesData _getBottomTitles() {
    return FlTitlesData(
      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          getTitlesWidget: (value, meta) {
            const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
            if (value.toInt() >= 0 && value.toInt() < months.length) {
              return Padding(padding: const EdgeInsets.only(top: 8.0), child: Text(months[value.toInt()], style: const TextStyle(fontSize: 12, color: Colors.grey)));
            }
            return const Text('');
          },
        ),
      ),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    );
  }

  Widget _buildAreaChart(String title, String subtitle, Color color, List<FlSpot> spots) {
    return _buildCardWrap(
      key: ValueKey(title),
      title: title,
      subtitle: subtitle,
      child: SizedBox(
        height: 400,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: AdminTheme.border, strokeWidth: 1)),
            titlesData: _getBottomTitles(),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: color,
                barWidth: 3,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  color: color.withValues(alpha: 0.15),
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        ),
      ),
    );
  }

  Widget _buildLineChart(String title, String subtitle, Color color, List<FlSpot> spots) {
    return _buildCardWrap(
      key: ValueKey(title),
      title: title,
      subtitle: subtitle,
      child: SizedBox(
        height: 400,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: AdminTheme.border, strokeWidth: 1)),
            titlesData: _getBottomTitles(),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: color,
                barWidth: 3,
                dotData: const FlDotData(show: true),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        ),
      ),
    );
  }

  Widget _buildBarChart(String title, String subtitle, Color color, List<double> values) {
    return _buildCardWrap(
      key: ValueKey(title),
      title: title,
      subtitle: subtitle,
      child: SizedBox(
        height: 400,
        child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.spaceAround,
            maxY: (values.reduce((a, b) => a > b ? a : b) * 1.2).ceilToDouble(),
            barTouchData: BarTouchData(enabled: false),
            titlesData: _getBottomTitles(),
            gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (value) => FlLine(color: AdminTheme.border, strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            barGroups: List.generate(
              values.length,
              (index) => BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: values[index],
                    color: color,
                    width: 16,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            ),
          ),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        ),
      ),
    );
  }
}
