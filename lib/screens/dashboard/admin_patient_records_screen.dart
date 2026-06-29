import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/utils/admin_theme.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/widgets/skeleton.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Admin Patient Records Screen - Simple Appointment Records Display
class AdminPatientRecordsScreen extends StatefulWidget {
  const AdminPatientRecordsScreen({super.key});

  @override
  State<AdminPatientRecordsScreen> createState() => _AdminPatientRecordsScreenState();
}

class _AdminPatientRecordsScreenState extends State<AdminPatientRecordsScreen> {
  String _searchQuery = '';
  Stream<List<AppointmentModel>>? _appointmentsStream;
  Stream<QuerySnapshot>? _usersStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appointmentsStream == null) {
      final auth = context.read<AppAuthProvider>();
      final user = auth.appUser;
      
      if (user != null && (user.subRole == 'Junior Doctor' || user.subRole == 'Senior Doctor')) {
        _appointmentsStream = context.read<AppointmentProvider>().getDoctorPatientRequestsStream(user.uid);
      } else {
        _appointmentsStream = context.read<AppointmentProvider>().allAppointmentsStream;
      }
      _usersStream = FirebaseFirestore.instance.collection('users').snapshots();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.bgStart,
      body: Column(
        children: [
          _buildHeader(context),
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by Patient Name, ID, or Phone',
                hintStyle: const TextStyle(color: AdminTheme.textSecondary, fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: AdminTheme.primary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, color: AdminTheme.textSecondary),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AdminTheme.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AdminTheme.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(color: AdminTheme.primary),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          
          Expanded(
            child: StreamBuilder<List<AppointmentModel>>(
              stream: _appointmentsStream,
              builder: (context, apptSnap) {
                if (apptSnap.connectionState == ConnectionState.waiting) {
                  return _buildLoadingState();
                }
                if (apptSnap.hasError) {
                  return _buildErrorState('Error Loading Appointments', apptSnap.error.toString());
                }

                final appointments = apptSnap.data ?? [];

                return StreamBuilder<QuerySnapshot>(
                  stream: _usersStream,
                  builder: (context, userSnap) {
                    if (userSnap.connectionState == ConnectionState.waiting) {
                      return _buildLoadingState();
                    }
                    if (userSnap.hasError) {
                      return _buildErrorState('Error Loading Users', userSnap.error.toString());
                    }

                    final allUsers = userSnap.data?.docs.map((d) {
                          final data = d.data() as Map<String, dynamic>;
                          data['uid'] = d.id;
                          return AppUser.fromMap(data);
                        }).toList() ??
                        [];

                    // Map for fast user lookup
                    final userMap = {for (var u in allUsers) u.uid: u};

                    // Filter Logic
                    final query = _searchQuery.toLowerCase().trim();
                    final filteredAppts = appointments.where((a) {
                      final user = userMap[a.patientId];
                      final nameMatch = (a.patientName).toLowerCase().contains(query);
                      final idMatch = (user?.patientId ?? '').toLowerCase().contains(query);
                      final phoneMatch = user != null && (user.mobileNumber ?? '').toLowerCase().contains(query);
                      return nameMatch || idMatch || phoneMatch;
                    }).toList();

                    if (filteredAppts.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredAppts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final appointment = filteredAppts[index];
                        final user = userMap[appointment.patientId];
                        return _AppointmentRecordCard(
                          appointment: appointment,
                          user: user,
                          onTap: () => _showDetailModal(context, appointment, user),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 24, 24, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AdminTheme.border)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AdminTheme.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.folder_shared_rounded,
              color: AdminTheme.secondary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Patient Records',
                  style: AdminTheme.heading.copyWith(fontSize: 24),
                ),
                const SizedBox(height: 4),
                Text(
                  'Search and manage patient medical history',
                  style: AdminTheme.body.copyWith(color: AdminTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (_, __) => const SkeletonListTile(),
    );
  }

  Widget _buildErrorState(String title, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(error, style: const TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_off_outlined, size: 80, color: Colors.grey.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          const Text(
            'No Appointment Records Found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey),
          ),
        ],
      ),
    );
  }

  void _showDetailModal(BuildContext context, AppointmentModel appointment, AppUser? user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 20,
            top: 24,
            left: 24,
            right: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Appointment Detail',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.grey),
                  ),
                ],
              ),
              const Divider(height: 32),
              _DetailRow(icon: Icons.person, label: 'Patient Name', value: appointment.patientName),
              _DetailRow(icon: Icons.badge, label: 'Patient ID', value: user?.patientId ?? 'Not Assigned'),
              _DetailRow(icon: Icons.phone, label: 'Phone Number', value: user?.mobileNumber ?? 'N/A'),
              _DetailRow(icon: Icons.cake, label: 'Age', value: user?.age.toString() ?? 'N/A'),
              _DetailRow(icon: Icons.transgender, label: 'Gender', value: user?.gender ?? 'N/A'),
              const Divider(height: 32),
              _DetailRow(icon: Icons.medical_services, label: 'Doctor Name', value: 'Dr. ${appointment.doctorName}'),
              _DetailRow(icon: Icons.calendar_today, label: 'Appointment Date', value: appointment.appointmentDate),
              _DetailRow(icon: Icons.access_time, label: 'Appointment Time', value: appointment.appointmentTime),
            ],
          ),
        );
      },
    );
  }
}

class _AppointmentRecordCard extends StatelessWidget {
  final AppointmentModel appointment;
  final AppUser? user;
  final VoidCallback onTap;

  const _AppointmentRecordCard({
    required this.appointment,
    required this.user,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = appointment.getStatusColor();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: AdminTheme.cardDecoration,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.person, color: statusColor, size: 24),
            ),
            const SizedBox(width: 16),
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
                    'ID: ${user?.patientId ?? "N/A"}',
                    style: AdminTheme.caption.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.medical_services_rounded, size: 14, color: AdminTheme.primary),
                      const SizedBox(width: 4),
                      Text('Dr. ${appointment.doctorName}', style: AdminTheme.body.copyWith(fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),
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
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AdminTheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: AdminTheme.textSecondary, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 15, color: AdminTheme.textPrimary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}