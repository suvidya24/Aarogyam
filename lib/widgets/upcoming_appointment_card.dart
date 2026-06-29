import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/widgets/shimmer.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class UpcomingAppointmentCard extends StatefulWidget {
  const UpcomingAppointmentCard({super.key});

  @override
  State<UpcomingAppointmentCard> createState() => _UpcomingAppointmentCardState();
}

class _UpcomingAppointmentCardState extends State<UpcomingAppointmentCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutBack),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final patientId = context.watch<AppAuthProvider>().firebaseUser?.uid;

    if (patientId == null) return const SizedBox.shrink();

    return StreamBuilder<AppointmentModel?>(
      stream: context.read<AppointmentProvider>().getLatestUpcomingStream(
        patientId,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Shimmer(child: _LoadingCard());
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Data Error: Check console for logs.',
              style: TextStyle(color: Colors.red[300], fontSize: 12),
            ),
          );
        }

        final appointment = snapshot.data;

        if (appointment == null) {
          return const _EmptyCard();
        }

        // Restart animation if data changes (optional, but good for new tokens)
        _animationController.forward(from: 0.0);

        final themeColor = Theme.of(context).primaryColor;
        final statusColor = appointment.getStatusColor();

        return AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: child,
              ),
            );
          },
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Top Token Section ───────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        themeColor,
                        themeColor.withValues(alpha: 0.8),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'TOKEN NUMBER',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        appointment.queueNumber ?? '---',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.0,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Your Queue Position for Today',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _buildQueueRow(
                              icon: Icons.info_outline_rounded,
                              label: 'Status',
                              value: appointment.status.toUpperCase(),
                              valueColor: Colors.white,
                              showStatusBadge: true,
                              statusColor: statusColor,
                            ),
                            const SizedBox(height: 12),
                            _buildQueueRow(
                              icon: Icons.people_alt_rounded,
                              label: 'Queue Position',
                              value: appointment.queueNumber ?? 'N/A',
                              valueColor: Colors.white,
                            ),
                            const SizedBox(height: 12),
                            _buildQueueRow(
                              icon: Icons.timer_rounded,
                              label: 'Estimated Time',
                              value: _getEstimatedTime(appointment.appointmentTime),
                              valueColor: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Bottom Details Section ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildDetailItem(
                              icon: Icons.person_rounded,
                              title: 'Doctor',
                              subtitle: 'Dr. ${appointment.doctorName}',
                            ),
                          ),
                          Expanded(
                            child: _buildDetailItem(
                              icon: Icons.local_hospital_rounded,
                              title: 'Department',
                              subtitle: appointment.specialization ?? appointment.doctorRole ?? 'General Medicine',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: _buildDetailItem(
                              icon: Icons.access_time_filled_rounded,
                              title: 'Appointment Time',
                              subtitle: appointment.appointmentTime,
                            ),
                          ),
                          Expanded(
                            child: _buildDetailItem(
                              icon: Icons.calendar_today_rounded,
                              title: 'Date',
                              subtitle: appointment.appointmentDate,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQueueRow({
    required IconData icon,
    required String label,
    required String value,
    required Color valueColor,
    bool showStatusBadge = false,
    Color? statusColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.white70),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        if (showStatusBadge && statusColor != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _getStatusIcon(value),
                const SizedBox(width: 4),
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          )
        else
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
      ],
    );
  }

  Icon _getStatusIcon(String status) {
    status = status.toLowerCase();
    if (status.contains('waiting') || status.contains('pending')) {
      return const Icon(Icons.hourglass_empty_rounded, size: 12, color: Colors.white);
    } else if (status.contains('called') || status.contains('in_consultation')) {
      return const Icon(Icons.notifications_active_rounded, size: 12, color: Colors.white);
    } else if (status.contains('completed') || status.contains('approved')) {
      return const Icon(Icons.check_circle_rounded, size: 12, color: Colors.white);
    } else if (status.contains('cancel') || status.contains('reject')) {
      return const Icon(Icons.cancel_rounded, size: 12, color: Colors.white);
    }
    return const Icon(Icons.info_rounded, size: 12, color: Colors.white);
  }

  Widget _buildDetailItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: Theme.of(context).primaryColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getEstimatedTime(String baseTime) {
    // Simple helper to add ~15 mins for visual estimation if baseTime parses correctly
    try {
      final parts = baseTime.split(RegExp(r'[: ]'));
      if (parts.length >= 2) {
        int hour = int.parse(parts[0]);
        int min = int.parse(parts[1]);
        bool isPM = baseTime.toLowerCase().contains('pm');
        
        min += 15;
        if (min >= 60) {
          min -= 60;
          hour += 1;
        }
        if (hour > 12) {
          hour -= 12;
          if (!isPM && hour != 12) isPM = true;
        }
        
        final ampm = isPM ? 'PM' : 'AM';
        return '${hour.toString().padLeft(2, '0')}:${min.toString().padLeft(2, '0')} $ampm';
      }
    } catch (e) {
      // ignore
    }
    return baseTime;
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(Icons.event_available_rounded, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'No Active Tokens',
            style: TextStyle(
              color: Colors.black87,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Book an appointment to get your queue token.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 350,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
    );
  }
}
