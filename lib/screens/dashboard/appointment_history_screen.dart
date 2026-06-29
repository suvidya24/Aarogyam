import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/screens/dashboard/diet_plan_screen.dart';

class AppointmentHistoryScreen extends StatelessWidget {
  final String patientId;
  final bool canManage;

  const AppointmentHistoryScreen({
    super.key,
    required this.patientId,
    this.canManage = true,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSoftWhite,
      appBar: AppBar(
        title: const Text(
          'Appointment History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<AppointmentModel>>(
        stream: context.watch<AppointmentProvider>().getPatientHistoryStream(
          patientId,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'History Error:\n${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final appointments = snapshot.data ?? [];
          debugPrint("Patient appointments loaded: ${appointments.length}");

          if (appointments.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy_rounded, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No appointments found',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: appointments.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final appointment = appointments[index];
              return _buildHistoryCard(context, appointment);
            },
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, AppointmentModel appointment) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: appointment.getStatusColor().withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.event_note_rounded,
                  color: appointment.getStatusColor(),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.doctorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      '${appointment.appointmentDate} • ${appointment.queueNumber ?? appointment.appointmentTime}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    if (appointment.status.toLowerCase() == 'completed') ...[
                      const SizedBox(height: 4),
                      const Row(
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.green, size: 14),
                          SizedBox(width: 4),
                          Text('Completed Consultation', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Row(
                        children: [
                          Icon(Icons.description_rounded, color: Colors.blue, size: 14),
                          SizedBox(width: 4),
                          Text('Prescription Available', style: TextStyle(color: Colors.blue, fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DietPlanScreen(
                                patientId: appointment.patientId,
                                appointmentId: appointment.appointmentId,
                              ),
                            ),
                          );
                        },
                        child: const Row(
                          children: [
                            Icon(Icons.restaurant_menu_rounded, color: Colors.orange, size: 14),
                            SizedBox(width: 4),
                            Text('View Diet Plan', style: TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (canManage)
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                  onPressed: () =>
                      _showDeleteDialog(context, appointment),
                ),
            ],
          ),
          if (appointment.symptoms.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Symptoms: ${appointment.symptoms}',
                style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.blueGrey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StatusChip(appointment: appointment),
              if (canManage &&
                  appointment.status.toLowerCase() == 'pending')
                TextButton.icon(
                  onPressed: () => _showCancelDialog(context, appointment),
                  icon: const Icon(
                    Icons.cancel_outlined,
                    size: 18,
                    color: Colors.red,
                  ),
                  label: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, AppointmentModel appointment) {
    final isActive = appointment.status.toLowerCase() == 'pending' || appointment.status.toLowerCase() == 'approved';
    final title = isActive ? 'Delete Appointment?' : 'Delete Appointment History?';
    final content = isActive 
        ? 'This appointment is currently active.\n\nDeleting this history will also cancel your current appointment and remove it from doctor/admin queues.\n\nDo you want to continue?'
        : 'This action cannot be undone.';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: isActive ? const Text('No') : const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (appointment.appointmentId == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Invalid Appointment ID')));
                return;
              }
              await context.read<AppointmentProvider>().deleteAppointment(appointment.appointmentId!);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(isActive ? 'Yes, Delete' : 'Delete', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showCancelDialog(BuildContext context, AppointmentModel appointment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Appointment'),
        content: const Text(
          'Are you sure you want to cancel this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('No'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            onPressed: () async {
              try {
                await context.read<AppointmentProvider>().cancelAppointment(
                  appointment,
                );
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
            child: const Text(
              'Yes, Cancel',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final AppointmentModel appointment;
  const _StatusChip({required this.appointment});

  @override
  Widget build(BuildContext context) {
    final color = appointment.getStatusColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        appointment.status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
