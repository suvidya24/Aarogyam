import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/services/admin_service.dart';
import 'package:aarogyam/utils/admin_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/screens/dashboard/admin_doctor_queue_screen.dart';

class AdminQueueScreen extends StatefulWidget {
  const AdminQueueScreen({super.key});

  @override
  State<AdminQueueScreen> createState() => _AdminQueueScreenState();
}

class _AdminQueueScreenState extends State<AdminQueueScreen> {
  String _searchQuery = '';
  String _doctorFilter = 'All Doctors'; // All Doctors, Senior Doctors, Junior Doctors
  String _sortOption = 'Doctor Name'; // Doctor Name, Department, Most Appointments, Least Appointments
  String _statusFilter = 'All Appointments'; // All Appointments, Today's Queue, Pending, Approved, Completed, Cancelled, Rejected
  
  late final AdminService _adminService;

  @override
  void initState() {
    super.initState();
    _adminService = AdminService();
  }

  String _getTodayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.bgStart,
      body: Column(
        children: [
          _buildHeader(context),
          _buildFilters(),
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: _adminService.getAllDoctorsStream(),
              builder: (context, doctorSnap) {
                if (doctorSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: AdminTheme.primary));
                }
                if (doctorSnap.hasError) {
                  return Center(child: Text('Error loading doctors', style: const TextStyle(color: AdminTheme.danger)));
                }

                final allDoctors = doctorSnap.data ?? [];
                
                var filteredDoctors = allDoctors.where((d) {
                  if (_doctorFilter == 'Senior Doctors') return d.subRole == 'Senior Doctor';
                  if (_doctorFilter == 'Junior Doctors') return d.subRole == 'Junior Doctor';
                  return true;
                }).toList();

                return StreamBuilder<List<AppointmentModel>>(
                  stream: context.read<AppointmentProvider>().allAppointmentsStream,
                  builder: (context, apptSnap) {
                    if (apptSnap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AdminTheme.primary));
                    }
                    if (apptSnap.hasError) {
                      return Center(child: Text('Error loading appointments', style: const TextStyle(color: AdminTheme.danger)));
                    }

                    final allAppointments = apptSnap.data ?? [];
                    
                    final todayStr = _getTodayDateString();
                    final statusFilteredAppointments = allAppointments.where((a) {
                      if (_statusFilter == "Today's Queue") {
                        return a.appointmentDate == todayStr;
                      } else if (_statusFilter != 'All Appointments') {
                        return a.status.toLowerCase() == _statusFilter.toLowerCase();
                      }
                      return true;
                    }).toList();
                    
                    final q = _searchQuery.toLowerCase().trim();
                    var searchFilteredAppointments = statusFilteredAppointments.where((a) {
                      if (q.isEmpty) return true;
                      return a.patientName.toLowerCase().contains(q) ||
                             a.doctorName.toLowerCase().contains(q) ||
                             (a.appointmentId ?? '').toLowerCase().contains(q);
                    }).toList();

                    if (q.isNotEmpty) {
                      filteredDoctors = filteredDoctors.where((d) {
                        final matchesName = d.fullName.toLowerCase().contains(q);
                        final hasMatchingAppt = searchFilteredAppointments.any((a) => a.doctorId == d.uid);
                        return matchesName || hasMatchingAppt;
                      }).toList();
                    }

                    final appointmentsByDoctor = <String, List<AppointmentModel>>{};
                    for (var appt in searchFilteredAppointments) {
                      appointmentsByDoctor.putIfAbsent(appt.doctorId, () => []).add(appt);
                    }

                    filteredDoctors.sort((a, b) {
                      if (_sortOption == 'Department') {
                        return (a.department ?? '').compareTo(b.department ?? '');
                      } else if (_sortOption == 'Most Appointments') {
                        final aCount = appointmentsByDoctor[a.uid]?.length ?? 0;
                        final bCount = appointmentsByDoctor[b.uid]?.length ?? 0;
                        return bCount.compareTo(aCount);
                      } else if (_sortOption == 'Least Appointments') {
                        final aCount = appointmentsByDoctor[a.uid]?.length ?? 0;
                        final bCount = appointmentsByDoctor[b.uid]?.length ?? 0;
                        return aCount.compareTo(bCount);
                      }
                      return a.fullName.compareTo(b.fullName);
                    });

                    return CustomScrollView(
                      slivers: [
                        if (q.isEmpty && _doctorFilter == 'All Doctors') // Only show top horizontal list when not strictly filtering
                          SliverToBoxAdapter(
                            child: _buildAvailableDoctors(filteredDoctors, allAppointments),
                          ),
                        SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final doctor = filteredDoctors[index];
                              final doctorAppointments = appointmentsByDoctor[doctor.uid] ?? [];
                              return _buildDoctorQueueSection(doctor, doctorAppointments);
                            },
                            childCount: filteredDoctors.length,
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 40)),
                      ],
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
              color: AdminTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.reorder_rounded,
              color: AdminTheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Queue Management',
                  style: AdminTheme.heading.copyWith(fontSize: 24),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage all patient appointments grouped by doctor',
                  style: AdminTheme.body.copyWith(color: AdminTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search Patient, Doctor or ID',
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
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _doctorFilter,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              items: ['All Doctors', 'Senior Doctors', 'Junior Doctors']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14))))
                  .toList(),
              onChanged: (val) => setState(() => _doctorFilter = val!),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _sortOption,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              items: ['Doctor Name', 'Department', 'Most Appointments', 'Least Appointments']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14))))
                  .toList(),
              onChanged: (val) => setState(() => _sortOption = val!),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: _statusFilter,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              items: ['All Appointments', "Today's Queue", 'Pending', 'Approved', 'Completed', 'Cancelled', 'Rejected']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 14))))
                  .toList(),
              onChanged: (val) => setState(() => _statusFilter = val!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableDoctors(List<AppUser> doctors, List<AppointmentModel> allAppts) {
    if (doctors.isEmpty) return const SizedBox();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Text(
            'Available Doctors',
            style: AdminTheme.title.copyWith(fontSize: 18),
          ),
        ),
        SizedBox(
          height: 190,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemCount: doctors.length,
            separatorBuilder: (context, index) => const SizedBox(width: 16),
            itemBuilder: (context, index) {
              final doctor = doctors[index];
              final doctorAppts = allAppts.where((a) => a.doctorId == doctor.uid).toList();
              
              final todayStr = _getTodayDateString();
              final todayCount = doctorAppts.where((a) => a.appointmentDate == todayStr).length;
              final pendingCount = doctorAppts.where((a) => a.status.toLowerCase() == 'pending').length;
              final completedCount = doctorAppts.where((a) => a.status.toLowerCase() == 'completed').length;
              
              final status = doctor.dynamicAvailabilityStatus;
              Color statusColor = Colors.red;
              if (status == 'Available') statusColor = Colors.green;
              if (status == 'Booking Closed') statusColor = Colors.orange;

              return Container(
                width: 280,
                padding: const EdgeInsets.all(16),
                decoration: AdminTheme.cardDecoration,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AdminTheme.primary.withValues(alpha: 0.1),
                          backgroundImage: doctor.profileImage != null ? NetworkImage(doctor.profileImage!) : null,
                          child: doctor.profileImage == null ? const Icon(Icons.person, color: AdminTheme.primary) : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Dr. ${doctor.fullName}', style: AdminTheme.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text('${doctor.subRole ?? 'Doctor'} • ${doctor.department ?? 'General'}', style: AdminTheme.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.circle, size: 8, color: statusColor),
                        const SizedBox(width: 4),
                        Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStat('Today', todayCount.toString()),
                        _buildStat('Pending', pendingCount.toString()),
                        _buildStat('Completed', completedCount.toString()),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text(label, style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 11)),
      ],
    );
  }

  Widget _buildDoctorQueueSection(AppUser doctor, List<AppointmentModel> appointments) {
    final pending = appointments.where((a) => a.status.toLowerCase() == 'pending').length;
    final approved = appointments.where((a) => a.status.toLowerCase() == 'approved').length;
    final completed = appointments.where((a) => a.status.toLowerCase() == 'completed').length;
    final cancelled = appointments.where((a) => a.status.toLowerCase() == 'cancelled').length;
    final rejected = appointments.where((a) => a.status.toLowerCase() == 'rejected').length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Container(
        decoration: AdminTheme.cardDecoration,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: true,
            title: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Dr. ${doctor.fullName}', style: AdminTheme.title),
                      const SizedBox(height: 4),
                      Text(
                        'Queue: ${appointments.length} | Pending: $pending | Approved: $approved | Completed: $completed',
                        style: AdminTheme.caption,
                      ),
                      Text(
                        'Cancelled: $cancelled | Rejected: $rejected',
                        style: AdminTheme.caption,
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminDoctorQueueScreen(
                          doctor: doctor,
                          appointments: appointments,
                        ),
                      ),
                    );
                  },
                  child: const Text('View All'),
                ),
              ],
            ),
            children: [
              if (appointments.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(child: Text('No appointments in queue.', style: TextStyle(color: Colors.grey))),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: appointments.length,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemBuilder: (context, index) {
                    return AppointmentQueueCard(appointment: appointments[index]);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}