import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/utils/admin_theme.dart';
import 'package:aarogyam/widgets/queue_token_widget.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/widgets/shimmer.dart';
import 'package:aarogyam/services/health_timeline_service.dart';
import 'package:aarogyam/models/health_timeline_event.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Admin Appointment Approval Center
/// Dashboard for monitoring appointment statuses
class AdminApprovalScreen extends StatefulWidget {
  const AdminApprovalScreen({super.key});

  @override
  State<AdminApprovalScreen> createState() => _AdminApprovalScreenState();
}

class _TabBadge extends StatelessWidget {
  const _TabBadge(this.label, this.count, this.color);
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count.toString(),
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ],
    );
  }
}

class _AdminApprovalScreenState extends State<AdminApprovalScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final adminId = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AdminTheme.bgStart,
        body: Column(
          children: [
            _buildHeader(context),
            // SEARCH BAR
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search by Patient, Doctor, or Queue',
                  prefixIcon: const Icon(Icons.search, color: Colors.grey),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
                onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              ),
            ),
            
            // TAB BAR
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('appointments').snapshots(),
              builder: (context, snapshot) {
                int pending = 0;
                int approved = 0;
                int active = 0;
                if (snapshot.hasData) {
                  for (var doc in snapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>?;
                    if (data != null) {
                      final status = (data['status'] ?? '').toString().toLowerCase();
                      if (status == 'pending') pending++;
                      if (status == 'approved') approved++;
                      active++;
                    }
                  }
                }
                return Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: AdminTheme.border)),
                  ),
                  child: TabBar(
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: AdminTheme.primary,
                    unselectedLabelColor: AdminTheme.textSecondary,
                    indicatorColor: AdminTheme.primary,
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                    tabs: [
                      Tab(child: _TabBadge('Pending', pending, AdminTheme.warning)),
                      Tab(child: _TabBadge('Approved', approved, AdminTheme.success)),
                      Tab(child: _TabBadge('Active', active, AdminTheme.primary)),
                    ],
                  ),
                );
              }
            ),
            
            // TAB VIEWS
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('users').snapshots(),
                builder: (context, userSnap) {
                  if (userSnap.connectionState == ConnectionState.waiting) {
                    return _buildLoadingState();
                  }
                  final allUsers = userSnap.data?.docs.map((d) {
                    final data = d.data() as Map<String, dynamic>;
                    data['uid'] = d.id;
                    return AppUser.fromMap(data);
                  }).toList() ?? [];
                  final userMap = {for (var u in allUsers) u.uid: u};

                  return TabBarView(
                    children: [
                      _buildPendingTab(adminId, userMap),
                      _buildApprovedTab(userMap),
                      _buildActiveRecordsTab(userMap),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingTab(String adminId, Map<String, AppUser> userMap) {
    return StreamBuilder<QuerySnapshot>(
      // Fetches all appointments and filters locally to avoid missing case-mismatched or missing status fields
      stream: FirebaseFirestore.instance.collection('appointments').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        if (snapshot.hasError) {
          return _buildErrorState('⚠ Unable to Load Requests', 'Please try again later.', snapshot.error.toString());
        }

        var allAppointments = snapshot.data?.docs.map((doc) => AppointmentModel.fromFirestore(doc)).toList() ?? [];
        
        // FIX: Fix Pending Requests tab using: status == "pending"
        var appointments = allAppointments.where((a) => a.status.toLowerCase() == "pending").toList();

        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.toLowerCase().trim();
          appointments = appointments.where((a) {
            final user = userMap[a.patientId];
            return a.patientName.toLowerCase().contains(query) ||
                   (user?.patientId ?? '').toLowerCase().contains(query) ||
                   a.doctorName.toLowerCase().contains(query) ||
                   (a.queueNumber ?? '').toLowerCase().contains(query);
          }).toList();
        }

        if (appointments.isEmpty) {
          return _buildEmptyState('📋 No Pending Requests', 'All appointment requests have been processed.');
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: appointments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return _PendingAppointmentCard(
              appointment: appointments[index],
              user: userMap[appointments[index].patientId],
              onApprove: () => _approveAppointment(context, appointments[index], adminId),
              onReject: () => _rejectAppointment(context, appointments[index]),
            );
          },
        );
      },
    );
  }

  Widget _buildApprovedTab(Map<String, AppUser> userMap) {
    return StreamBuilder<QuerySnapshot>(
      // Removed orderBy to prevent Firestore from silently dropping documents missing the createdAt field
      stream: FirebaseFirestore.instance.collection('appointments').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        if (snapshot.hasError) {
          return _buildErrorState('Unable to Load Patients', 'Please try again later.', snapshot.error.toString());
        }

        // Parse all appointments first
        var allAppointments = snapshot.data?.docs.map((doc) => AppointmentModel.fromFirestore(doc)).toList() ?? [];
        
        // Sort locally to maintain order without losing data
        allAppointments.sort((a, b) {
          final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bDate.compareTo(aDate);
        });

        // Apply robust local filter
        var appointments = allAppointments.where((a) => a.status.toLowerCase().trim() == 'approved').toList();
        
        // Debug prints
        debugPrint("Current Tab: Approved Patients");
        debugPrint("List Length: ${allAppointments.length}");
        debugPrint("Filtered Length: ${appointments.length}");
        debugPrint("Approved Count: ${appointments.length}");

        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.toLowerCase().trim();
          appointments = appointments.where((a) {
            final user = userMap[a.patientId];
            return a.patientName.toLowerCase().contains(query) ||
                   (user?.patientId ?? '').toLowerCase().contains(query) ||
                   a.doctorName.toLowerCase().contains(query) ||
                   (a.queueNumber ?? '').toLowerCase().contains(query);
          }).toList();
        }

        if (appointments.isEmpty) {
          return _buildEmptyState('No Approved Patients', 'There are no approved patients currently.');
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: appointments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return _ApprovedAppointmentCard(
              appointment: appointments[index],
              user: userMap[appointments[index].patientId],
            );
          },
        );
      },
    );
  }

  Widget _buildActiveRecordsTab(Map<String, AppUser> userMap) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('appointments').orderBy('createdAt', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildLoadingState();
        }

        if (snapshot.hasError) {
          return _buildErrorState('Unable to Load Records', 'Please try again later.', snapshot.error.toString());
        }

        var appointments = snapshot.data?.docs.map((doc) => AppointmentModel.fromFirestore(doc)).toList() ?? [];
        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.toLowerCase().trim();
          appointments = appointments.where((a) {
            final user = userMap[a.patientId];
            return a.patientName.toLowerCase().contains(query) ||
                   (user?.patientId ?? '').toLowerCase().contains(query) ||
                   a.doctorName.toLowerCase().contains(query) ||
                   (a.queueNumber ?? '').toLowerCase().contains(query);
          }).toList();
        }

        if (appointments.isEmpty) {
          return _buildEmptyState('No Active Records', 'There are no active records in the system.');
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: appointments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            return _ActiveRecordCard(
              appointment: appointments[index],
              user: userMap[appointments[index].patientId],
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 24, 24, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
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
              Icons.how_to_reg_rounded,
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
                  'Approval Center',
                  style: AdminTheme.heading.copyWith(fontSize: 24),
                ),
                const SizedBox(height: 4),
                Text(
                  'Review requests and view appointment history',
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
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Shimmer(
          child: Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String title, String subtitle, String debugError) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              debugError,
              style: TextStyle(color: Colors.grey[400], fontSize: 10),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 80,
            color: Colors.green.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _approveAppointment(
    BuildContext context,
    AppointmentModel appointment,
    String adminId,
  ) async {
    if (appointment.appointmentId == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Invalid Appointment ID'), backgroundColor: Colors.red),
        );
      }
      return;
    }
    
    try {
      await FirebaseFirestore.instance.collection('appointments').doc(appointment.appointmentId).update({
        'status': 'approved',
        'approvedBy': adminId,
        'approvedAt': FieldValue.serverTimestamp(),
      });
      
      await HealthTimelineService().logEvent(
        patientId: appointment.patientId,
        eventType: TimelineEventType.appointmentApproved,
        title: 'Appointment Approved',
        description: 'Your appointment request has been approved by administration.',
        doctorId: appointment.doctorId,
        doctorName: appointment.doctorName,
        sourceDocId: appointment.appointmentId,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Appointment for ${appointment.patientName} approved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to approve appointment'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _rejectAppointment(
    BuildContext context,
    AppointmentModel appointment,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Reject Appointment'),
        content: Text('Are you sure you want to reject the appointment request for ${appointment.patientName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      if (appointment.appointmentId == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Invalid Appointment ID'), backgroundColor: Colors.red));
        }
        return;
      }
      
      try {
        await FirebaseFirestore.instance.collection('appointments').doc(appointment.appointmentId).update({
          'status': 'rejected',
          'rejectedAt': FieldValue.serverTimestamp(),
        });
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Appointment for ${appointment.patientName} rejected'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to reject appointment'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }
}

class _PendingAppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final AppUser? user;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _PendingAppointmentCard({
    required this.appointment,
    required this.user,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AdminTheme.cardDecoration,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Queue Token ──────────────────────────────────────────────
              QueueTokenWidget.responsive(
                context: context,
                queueNumber: appointment.queueNumber,
                accentColor: AdminTheme.warning,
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
                      Text(appointment.doctorRole!, style: AdminTheme.caption.copyWith(color: AdminTheme.primary)),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: AdminTheme.warning.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.circle, size: 8, color: AdminTheme.warning),
                        const SizedBox(width: 6),
                        const Text('PENDING', style: TextStyle(color: AdminTheme.warning, fontSize: 11, fontWeight: FontWeight.bold)),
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
          const SizedBox(height: 20),
          const Divider(height: 1, color: AdminTheme.border),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onReject,
                icon: const Icon(Icons.close_rounded, size: 18, color: AdminTheme.danger),
                label: const Text('Reject', style: TextStyle(color: AdminTheme.danger, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                onPressed: onApprove,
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
      ),
    );
  }
}

class _ApprovedAppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final AppUser? user;

  const _ApprovedAppointmentCard({
    required this.appointment,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AdminTheme.cardDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Queue Token ──────────────────────────────────────────────
          QueueTokenWidget.responsive(
            context: context,
            queueNumber: appointment.queueNumber,
            accentColor: AdminTheme.success,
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
                  Text(appointment.doctorRole!, style: AdminTheme.caption.copyWith(color: AdminTheme.primary)),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: AdminTheme.success.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.circle, size: 8, color: AdminTheme.success),
                    const SizedBox(width: 6),
                    const Text('APPROVED', style: TextStyle(color: AdminTheme.success, fontSize: 11, fontWeight: FontWeight.bold)),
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
    );
  }
}

class _ActiveRecordCard extends StatelessWidget {
  final AppointmentModel appointment;
  final AppUser? user;

  const _ActiveRecordCard({
    required this.appointment,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = appointment.getStatusColor();
    final String statusDisplay = appointment.status.replaceAll('_', ' ').toUpperCase();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AdminTheme.cardDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Queue Token ──────────────────────────────────────────────
          QueueTokenWidget.responsive(
            context: context,
            queueNumber: appointment.queueNumber,
            accentColor: statusColor,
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
                  Text(appointment.doctorRole!, style: AdminTheme.caption.copyWith(color: AdminTheme.primary)),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: statusColor),
                    const SizedBox(width: 6),
                    Text(statusDisplay, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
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
    );
  }
}