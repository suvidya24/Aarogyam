import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/utils/admin_theme.dart';
import 'package:aarogyam/widgets/queue_token_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AdminDoctorQueueScreen extends StatelessWidget {
  const AdminDoctorQueueScreen({
    super.key,
    required this.doctor,
    required this.appointments,
  });

  final AppUser doctor;
  final List<AppointmentModel> appointments;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.bgStart,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: AdminTheme.textPrimary),
        title: Text(
          'Queue: Dr. ${doctor.fullName}',
          style: AdminTheme.heading.copyWith(fontSize: 20),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AdminTheme.border)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AdminTheme.primary.withValues(alpha: 0.1),
                  backgroundImage: doctor.profileImage != null
                      ? NetworkImage(doctor.profileImage!)
                      : null,
                  child: doctor.profileImage == null
                      ? const Icon(Icons.person, color: AdminTheme.primary, size: 30)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dr. ${doctor.fullName}',
                        style: AdminTheme.title.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${doctor.subRole ?? 'Doctor'} • ${doctor.department ?? 'General'}',
                        style: AdminTheme.body.copyWith(color: AdminTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AdminTheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${appointments.length} Total Appointments',
                    style: const TextStyle(
                      color: AdminTheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: appointments.isEmpty
                ? const Center(
                    child: Text('No appointments in queue.'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: appointments.length,
                    itemBuilder: (context, index) {
                      return AppointmentQueueCard(appointment: appointments[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// Extracted AppointmentQueueCard for reuse
class AppointmentQueueCard extends StatelessWidget {
  final AppointmentModel appointment;

  const AppointmentQueueCard({super.key, required this.appointment});

  @override
  Widget build(BuildContext context) {
    final statusColor = appointment.getStatusColor();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: AdminTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Queue Token ──────────────────────────────────────────────
              QueueTokenWidget.responsive(
                context: context,
                queueNumber: appointment.queueNumber,
                accentColor: statusColor,
              ),
              const SizedBox(width: 16),
              // ── Center: Patient Info ─────────────────────────────────────
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patientName,
                      style: AdminTheme.title.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID: ${appointment.patientId}',
                      style: AdminTheme.caption.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.medical_services_rounded, size: 14, color: AdminTheme.primary),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Dr. ${appointment.doctorName}',
                            style: AdminTheme.body.copyWith(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (appointment.doctorRole != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        appointment.doctorRole!,
                        style: AdminTheme.caption.copyWith(color: AdminTheme.primary),
                      ),
                    ],
                    if (appointment.symptoms.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Reason: ${appointment.symptoms}',
                        style: AdminTheme.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              // ── Right: Status, Date, Time ────────────────────────────────
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 8, color: statusColor),
                        const SizedBox(width: 6),
                        Text(
                          appointment.status.toUpperCase(),
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 14, color: AdminTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(appointment.appointmentDate, style: AdminTheme.caption),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 14, color: AdminTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(appointment.appointmentTime, style: AdminTheme.caption.copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ],
          ),
          if (appointment.status.toLowerCase() == 'pending') ...[
            const SizedBox(height: 20),
            const Divider(height: 1, color: AdminTheme.border),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    if (appointment.appointmentId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Invalid Appointment ID')));
                      return;
                    }
                    await context.read<AppointmentProvider>().updateStatus(appointment.appointmentId!, 'Rejected');
                  },
                  icon: const Icon(Icons.close_rounded, size: 18, color: AdminTheme.danger),
                  label: const Text('Reject', style: TextStyle(color: AdminTheme.danger, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    if (appointment.appointmentId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Invalid Appointment ID')));
                      return;
                    }
                    await context.read<AppointmentProvider>().updateStatus(appointment.appointmentId!, 'Approved');
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Approve Request'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.success,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    elevation: 0,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
