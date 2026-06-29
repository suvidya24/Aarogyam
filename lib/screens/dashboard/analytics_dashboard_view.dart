import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/doctor_analytics_provider.dart';
import 'senior_doctor_analytics_view.dart';
import 'junior_doctor_analytics_view.dart';

class AnalyticsDashboardView extends StatelessWidget {
  const AnalyticsDashboardView({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DoctorAnalyticsProvider(),
      child: const _AnalyticsDashboardContent(),
    );
  }
}

class _AnalyticsDashboardContent extends StatefulWidget {
  const _AnalyticsDashboardContent();

  @override
  State<_AnalyticsDashboardContent> createState() => _AnalyticsDashboardContentState();
}

class _AnalyticsDashboardContentState extends State<_AnalyticsDashboardContent> {
  final List<String> _filters = ['Today', 'Weekly', 'Monthly', 'Yearly'];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    final isSeniorDoctor = user?.subRole == 'Senior Doctor';
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width > 1100;

    return Consumer<DoctorAnalyticsProvider>(
      builder: (context, provider, child) {
        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 16, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(provider),
              const SizedBox(height: 32),
              if (isSeniorDoctor)
                const SeniorDoctorAnalyticsView()
              else
                const JuniorDoctorAnalyticsView(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(DoctorAnalyticsProvider provider) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Analytics Dashboard',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1F2937),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Personal performance and clinical insights',
              style: TextStyle(
                color: const Color(0xFF1F2937).withValues(alpha: 0.6),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: _filters.map((f) => _buildFilterBtn(f, provider)).toList(),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_month_rounded, color: const Color(0xFF1F2937).withValues(alpha: 0.6), size: 16),
                  const SizedBox(width: 8),
                  Text(
                    provider.getDateRangeText(),
                    style: const TextStyle(
                      color: Color(0xFF1F2937),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFilterBtn(String label, DoctorAnalyticsProvider provider) {
    final selected = provider.selectedFilter == label;
    return GestureDetector(
      onTap: () => provider.setFilter(label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF6366F1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : const Color(0xFF1F2937).withValues(alpha: 0.7),
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
