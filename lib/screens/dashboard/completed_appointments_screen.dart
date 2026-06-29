import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/screens/dashboard/patient_medical_record_screen.dart';
import 'package:aarogyam/widgets/skeleton.dart';

class CompletedAppointmentsScreen extends StatefulWidget {
  const CompletedAppointmentsScreen({super.key});

  @override
  State<CompletedAppointmentsScreen> createState() => _CompletedAppointmentsScreenState();
}

class _CompletedAppointmentsScreenState extends State<CompletedAppointmentsScreen> {
  Stream<List<AppointmentModel>>? _appointmentsStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appointmentsStream == null) {
      final doctorId = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';
      _appointmentsStream = context.read<AppointmentProvider>().getCompletedDoctorAppointmentsStream(doctorId);
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Completed Appointments', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        centerTitle: false,
      ),
      body: StreamBuilder<List<AppointmentModel>>(
        stream: _appointmentsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: 4,
              itemBuilder: (context, index) => const SkeletonListTile(),
            );
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          }

          final appointments = snapshot.data ?? [];
          // Sort so most recently completed are first
          appointments.sort((a, b) {
            final aTime = a.completedAt ?? DateTime(1970);
            final bTime = b.completedAt ?? DateTime(1970);
            return bTime.compareTo(aTime);
          });

          if (appointments.isEmpty) {
            return const _EmptyCompletedState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: appointments.length,
            itemBuilder: (context, index) {
              return _CompletedAppointmentCard(appointment: appointments[index]);
            },
          );
        },
      ),
    );
  }
}

class _CompletedAppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;

  const _CompletedAppointmentCard({required this.appointment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF1565C0).withValues(alpha: 0.1),
                    child: const Icon(Icons.person, color: Color(0xFF1565C0)),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appointment.patientName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${appointment.patientId}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.green, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'COMPLETED',
                      style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _InfoColumn(
                label: 'Completion Date',
                value: appointment.completedAt != null 
                    ? '${appointment.completedAt!.day}/${appointment.completedAt!.month}/${appointment.completedAt!.year}'
                    : appointment.appointmentDate,
                icon: Icons.calendar_today_rounded,
              ),
              _InfoColumn(
                label: 'Diagnosis',
                value: appointment.symptoms.isNotEmpty ? appointment.symptoms : 'General Consultation',
                icon: Icons.medical_information_rounded,
              ),
              _InfoColumn(
                label: 'Doctor',
                value: 'Dr. ${appointment.doctorName}',
                icon: Icons.local_hospital_rounded,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PatientMedicalRecordScreen(
                        patientId: appointment.patientId,
                        patientName: appointment.patientName,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.visibility_rounded, size: 18),
                label: const Text('View'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _InfoColumn({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: const Color(0xFF64748B)),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ],
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
      ],
    );
  }
}

class _EmptyCompletedState extends StatelessWidget {
  const _EmptyCompletedState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.task_alt_rounded, size: 64, color: Colors.green),
          ),
          const SizedBox(height: 24),
          const Text(
            'No Completed Appointments',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Once you complete a consultation, the records will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}
