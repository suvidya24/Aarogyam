import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/models/health_analytics_model.dart';
import 'package:aarogyam/models/health_timeline_event.dart';
import 'package:aarogyam/utils/app_colors.dart';

// ============================================================================
// HEADER CARD
// ============================================================================
class PatientHeaderCard extends StatelessWidget {
  final AppUser user;

  const PatientHeaderCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.headerGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGreen.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                backgroundImage: user.profileImage != null && user.profileImage!.isNotEmpty
                    ? NetworkImage(user.profileImage!)
                    : null,
                child: user.profileImage == null || user.profileImage!.isEmpty
                    ? const Icon(Icons.person, size: 32, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'ID: ${user.uid}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildVitalsInfo('Age', user.age?.toString() ?? '--', 'yrs'),
              _buildVitalsInfo('Blood', user.bloodGroup ?? '--', ''),
              _buildVitalsInfo('Height', user.height?.toString() ?? '--', 'cm'),
              _buildVitalsInfo('Weight', user.weight?.toString() ?? '--', 'kg'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVitalsInfo(String label, String value, String unit) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (unit.isNotEmpty) ...[
              const SizedBox(width: 2),
              Text(
                unit,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
              ),
            ]
          ],
        ),
      ],
    );
  }
}

// ============================================================================
// QUICK STATS GRID
// ============================================================================
class QuickStatsGrid extends StatelessWidget {
  final String uid;

  const QuickStatsGrid({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        final crossAxisCount = isMobile ? 2 : 4;

        return GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.2,
          ),
          children: [
            _StatStreamCard(
              title: 'Appointments',
              icon: Icons.event_available_rounded,
              color: Colors.blue,
              stream: FirebaseFirestore.instance.collection('appointments').where('patientId', isEqualTo: uid).snapshots(),
            ),
            _StatStreamCard(
              title: 'Prescriptions',
              icon: Icons.medical_services_rounded,
              color: Colors.orange,
              stream: FirebaseFirestore.instance.collection('prescriptions').where('patientId', isEqualTo: uid).snapshots(),
            ),
            _StatStreamCard(
              title: 'Reports',
              icon: Icons.description_rounded,
              color: Colors.purple,
              stream: FirebaseFirestore.instance.collection('users').doc(uid).collection('reports').snapshots(),
            ),
            _StatStreamCard(
              title: 'Timeline Events',
              icon: Icons.history_rounded,
              color: AppColors.primaryGreen,
              stream: FirebaseFirestore.instance.collection('health_timeline').where('patientId', isEqualTo: uid).snapshots(),
            ),
          ],
        );
      },
    );
  }
}

class _StatStreamCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Stream<QuerySnapshot> stream;

  const _StatStreamCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.stream,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          final count = snapshot.hasData ? snapshot.data!.docs.length.toString() : '...';
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  Text(
                    count,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                title,
                style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w600),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================================
// HEALTH SCORE CARD
// ============================================================================
class HealthScoreCard extends StatelessWidget {
  final String uid;

  const HealthScoreCard({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('appointments').where('patientId', isEqualTo: uid).snapshots(),
        builder: (context, apptSnapshot) {
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('health_analytics').where('patientId', isEqualTo: uid).orderBy('createdAt', descending: true).limit(1).snapshots(),
            builder: (context, analyticsSnapshot) {
              if (!apptSnapshot.hasData || !analyticsSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              int score = 70; // Base score
              
              // Appointment factor
              final appts = apptSnapshot.data!.docs;
              int completed = 0;
              int cancelled = 0;
              for (var doc in appts) {
                final status = (doc.data() as Map<String, dynamic>)['status']?.toString().toLowerCase() ?? '';
                if (status == 'completed') completed++;
                if (status == 'cancelled' || status == 'rejected') cancelled++;
              }
              score += (completed * 5);
              score -= (cancelled * 5);

              // BMI Factor
              if (analyticsSnapshot.data!.docs.isNotEmpty) {
                final latestAnalytics = HealthAnalyticsModel.fromFirestore(analyticsSnapshot.data!.docs.first);
                if (latestAnalytics.bmi != null) {
                  final bmi = latestAnalytics.bmi!;
                  if (bmi >= 18.5 && bmi <= 24.9) {
                    score += 15; // Healthy
                  } else if (bmi < 18.5 || (bmi > 25 && bmi < 30)) {
                    score -= 5; // Under/Over
                  } else {
                    score -= 15; // Obese
                  }
                }
              }

              score = score.clamp(0, 100);

              String statusText;
              Color statusColor;
              if (score >= 85) {
                statusText = 'Excellent';
                statusColor = AppColors.primaryGreen;
              } else if (score >= 70) {
                statusText = 'Good';
                statusColor = Colors.blue;
              } else if (score >= 50) {
                statusText = 'Needs Attention';
                statusColor = Colors.orange;
              } else {
                statusText = 'Critical';
                statusColor = Colors.red;
              }

              return Row(
                children: [
                  SizedBox(
                    height: 100,
                    width: 100,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: score / 100,
                          strokeWidth: 10,
                          backgroundColor: Colors.grey.withValues(alpha: 0.1),
                          valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                          strokeCap: StrokeCap.round,
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                score.toString(),
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: statusColor),
                              ),
                              const Text(
                                '/100',
                                style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Health Score: $statusText',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: statusColor),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Your overall health score based on your BMI, completed appointments, and medical adherence.',
                          style: TextStyle(fontSize: 14, color: Colors.grey, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

// ============================================================================
// VITAL TRENDS
// ============================================================================
class VitalTrendsSection extends StatefulWidget {
  final String uid;

  const VitalTrendsSection({super.key, required this.uid});

  @override
  State<VitalTrendsSection> createState() => _VitalTrendsSectionState();
}

class _VitalTrendsSectionState extends State<VitalTrendsSection> {
  String _selectedMetric = 'Weight';
  final List<String> _metrics = ['Weight', 'BMI', 'Blood Sugar'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Vital Trends',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              DropdownButton<String>(
                value: _selectedMetric,
                underline: const SizedBox(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primaryGreen),
                style: const TextStyle(color: AppColors.primaryGreen, fontWeight: FontWeight.bold),
                items: _metrics.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedMetric = val);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 250,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('health_analytics').where('patientId', isEqualTo: widget.uid).orderBy('createdAt', descending: false).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final docs = snapshot.data?.docs ?? [];
                if (docs.isEmpty) {
                  return _buildEmptyState();
                }

                final List<FlSpot> spots = [];
                for (int i = 0; i < docs.length; i++) {
                  final data = HealthAnalyticsModel.fromFirestore(docs[i]);
                  double? val;
                  if (_selectedMetric == 'Weight') val = data.weight;
                  if (_selectedMetric == 'BMI') val = data.bmi;
                  if (_selectedMetric == 'Blood Sugar') val = data.sugarLevel;

                  if (val != null) {
                    spots.add(FlSpot(i.toDouble(), val));
                  }
                }

                if (spots.length < 2) {
                  return _buildEmptyState(message: 'Not enough data points to plot trend. Please record more vitals.');
                }

                return LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: _selectedMetric == 'BMI' ? 5 : 20,
                      getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withValues(alpha: 0.2), strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (value, meta) => Text(value.toInt().toString(), style: const TextStyle(color: Colors.grey, fontSize: 12))),
                      ),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: AppColors.primaryGreen,
                        barWidth: 4,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: AppColors.primaryGreen.withValues(alpha: 0.1),
                        ),
                      ),
                    ],
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) => LineTooltipItem('${spot.y}', const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))).toList();
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({String message = 'No health analytics available yet.'}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.show_chart_rounded, size: 48, color: Colors.grey.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(color: Colors.grey), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ============================================================================
// RECENT ACTIVITY TIMELINE
// ============================================================================
class RecentActivityTimeline extends StatelessWidget {
  final String uid;

  const RecentActivityTimeline({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Medical Activity',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 24),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('health_timeline').where('patientId', isEqualTo: uid).orderBy('createdAt', descending: true).limit(5).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text('No recent activity recorded.', style: TextStyle(color: Colors.grey.shade500)),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                separatorBuilder: (context, index) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final event = HealthTimelineEvent.fromMap(docs[index].data() as Map<String, dynamic>, docs[index].id);
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: event.eventType.color.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(event.eventType.icon, color: event.eventType.color, size: 20),
                          ),
                          if (index != docs.length - 1)
                            Container(
                              height: 30,
                              width: 2,
                              color: Colors.grey.withValues(alpha: 0.2),
                              margin: const EdgeInsets.only(top: 4),
                            ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              event.description,
                              style: const TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('dd MMM yyyy, hh:mm a').format(event.createdAt),
                              style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CURRENT HEALTH STATUS SNAPSHOT
// ============================================================================
class CurrentHealthStatusCard extends StatelessWidget {
  final AppUser user;

  const CurrentHealthStatusCard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Health Snapshot',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 24),
          _buildInfoRow('Chronic Diseases', user.chronicDiseases),
          _buildInfoRow('Allergies', user.allergies),
          _buildInfoRow('Current Medications', user.currentMedications),
          if (user.medicalAlerts.isNotEmpty)
            _buildListRow('Medical Alerts', user.medicalAlerts),
          if (user.emergencyContactName != null && user.emergencyContactName!.isNotEmpty)
            _buildInfoRow('Emergency Contact', '${user.emergencyContactName} (${user.emergencyContactNumber ?? ''})'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String title, String? value) {
    if (value == null || value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildListRow(String title, List<String> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((e) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
              ),
              child: Text(e, style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
            )).toList(),
          ),
        ],
      ),
    );
  }
}
