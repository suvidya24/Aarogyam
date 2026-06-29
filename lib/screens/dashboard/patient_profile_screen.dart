
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aarogyam/services/cloudinary_service.dart';
import 'package:aarogyam/app.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/screens/dashboard/personal_details_screen.dart';
import 'package:aarogyam/screens/dashboard/medical_history_screen.dart';
import 'package:aarogyam/screens/dashboard/health_profile_screen.dart';


class PatientProfileScreen extends StatefulWidget {
  final String? patientId;
  const PatientProfileScreen({super.key, this.patientId});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  bool _isUploadingProfileImage = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF5F8FC),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 600;
          final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1024;
          final isDesktop = constraints.maxWidth >= 1024;
          
          double contentWidth = constraints.maxWidth;
          if (isTablet) contentWidth = 750;
          if (isDesktop) contentWidth = 900;

          return Center(
            child: SizedBox(
              width: contentWidth,
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  left: isMobile ? 16 : 24,
                  right: isMobile ? 16 : 24,
                  top: isMobile ? MediaQuery.paddingOf(context).top + 16 : 32,
                  bottom: 80,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeaderCard(isMobile),
                    const SizedBox(height: 32),
                    _buildQuickStats(isMobile, isTablet, isDesktop),
                    const SizedBox(height: 32),
                    _buildSectionHeader('Account Settings', Icons.settings_rounded, const Color(0xFF2563EB)),
                    const SizedBox(height: 16),
                    _buildActionCard(
                      context: context,
                      icon: Icons.person_outline_rounded,
                      title: 'Personal Details',
                      subtitle: 'Update your basic information',
                      iconColor: const Color(0xFF2563EB),
                      iconBgColor: const Color(0xFFDBEAFE),
                      cardBgColor: const Color(0xFFEFF6FF),
                      borderColor: const Color(0xFFBFDBFE),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalDetailsScreen())),
                    ),
                    const SizedBox(height: 24),
                    _buildSectionHeader('Health Information', Icons.medical_information_rounded, const Color(0xFF16A34A)),
                    const SizedBox(height: 16),
                    _buildActionCard(
                      context: context,
                      icon: Icons.history_rounded,
                      title: 'Medical History',
                      subtitle: 'View your past medical records',
                      iconColor: const Color(0xFF16A34A),
                      iconBgColor: const Color(0xFFDCFCE7),
                      cardBgColor: const Color(0xFFECFDF5),
                      borderColor: const Color(0xFFBBF7D0),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MedicalHistoryScreen())),
                    ),

                    _buildActionCard(
                      context: context,
                      icon: Icons.health_and_safety_outlined,
                      title: 'Emergency Information',
                      subtitle: 'Manage critical emergency contacts',
                      iconColor: const Color(0xFFEF4444),
                      iconBgColor: const Color(0xFFFEE2E2),
                      cardBgColor: const Color(0xFFFEF2F2),
                      borderColor: const Color(0xFFFECACA),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HealthProfileScreen())),
                    ),
                    const SizedBox(height: 32),
                    _buildLogoutButton(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, [Color iconColor = const Color(0xFF0D9488)]) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(child: Divider(color: Color(0xFFE2E8F0), thickness: 0.5)),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(bool isMobile) {
    final auth = context.watch<AppAuthProvider>();
    final user = auth.appUser;
    final name = user?.fullName ?? 'Patient Name';
    final patientId = user?.patientId ?? 'Not Assigned';
    final email = user?.email ?? 'No email provided';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                height: 80,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFF2FAFF), Color(0xFFE8F6FD)],
                  ),
                ),
              ),
              Positioned(
                top: -20,
                right: -20,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF2563EB).withValues(alpha: 0.05),
                  ),
                ),
              ),
            ],
          ),
          Transform.translate(
            offset: const Offset(0, -50),
            child: Column(
              children: [
                _buildAvatar(100, user?.profileImage),
                const SizedBox(height: 12),
                _buildStatusBadge(),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'ID: $patientId',
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF0D9488),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(double size, String? imageUrl) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFDBEAFE), width: 4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
        ),
        child: Stack(
          children: [
            ClipOval(
              child: _isUploadingProfileImage
                  ? Container(
                      width: size,
                      height: size,
                      color: const Color(0xFFF4F6F8),
                      child: const Center(child: CircularProgressIndicator(color: Color(0xFF0D9488))),
                    )
                  : (imageUrl != null && imageUrl.isNotEmpty)
                      ? Image.network(
                          imageUrl,
                          width: size,
                          height: size,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => _buildPlaceholderAvatar(size),
                        )
                      : _buildPlaceholderAvatar(size),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _isUploadingProfileImage ? null : _pickAndUploadProfileImage,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF2563EB), size: 16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholderAvatar(double size) {
    return Container(
      width: size,
      height: size,
      color: const Color(0xFFF4F7FA),
      child: Center(
        child: Icon(Icons.person_rounded, color: const Color(0xFF94A3B8), size: size * 0.4),
      ),
    );
  }

  Future<void> _pickAndUploadProfileImage() async {
    await CloudinaryService().pickAndUploadProfileImage(
      context: context,
      onLoading: (isLoading) {
        if (mounted) {
          setState(() => _isUploadingProfileImage = isLoading);
        }
      },
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 16),
          SizedBox(width: 6),
          Text('Active Patient', style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildQuickStats(bool isMobile, bool isTablet, bool isDesktop) {
    final auth = context.watch<AppAuthProvider>();
    final patientUid = widget.patientId ?? auth.firebaseUser?.uid;

    if (patientUid == null) {
      return const SizedBox.shrink();
    }

    final stats = [
      _AppointmentStatCard(patientId: patientUid),
      _ReportStatCard(patientId: patientUid),
      _PrescriptionStatCard(patientId: patientUid),
    ];

    if (isMobile) {
      return Column(
        children: [
          stats[0],
          const SizedBox(height: 16),
          stats[1],
          const SizedBox(height: 16),
          stats[2],
        ],
      );
    } else {
      return Row(
        children: stats.map((e) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: e))).toList(),
      );
    }
  }

  Widget _buildActionCard({required BuildContext context, required IconData icon, required String title, required String subtitle, required VoidCallback onTap, Color? iconColor, Color? iconBgColor, Color? cardBgColor, Color? borderColor}) {
    return _ActionTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      iconColor: iconColor,
      iconBgColor: iconBgColor,
      cardBgColor: cardBgColor,
      borderColor: borderColor,
    );
  }

  Widget _buildLogoutButton() {
    return _ActionTile(
      icon: Icons.logout_rounded,
      title: 'Secure Logout',
      subtitle: 'Disconnect from your account',
      iconColor: const Color(0xFFEF4444),
      iconBgColor: const Color(0xFFFEF2F2),
      onTap: _showLogoutDialog,
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Color(0xFFEF4444), size: 28),
            SizedBox(width: 12),
            Text('Logout', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          ],
        ),
        content: const Text('Are you sure you want to securely log out of Aarogyam?', style: TextStyle(color: Color(0xFF64748B), fontSize: 16)),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600, fontSize: 16)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              final auth = context.read<AppAuthProvider>();
              await auth.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const AppEntryScreen()), (route) => false);
              }
            },
            child: const Text('Logout', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}

class _AppointmentStatCard extends StatelessWidget {
  final String patientId;
  const _AppointmentStatCard({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('appointments').where('patientId', isEqualTo: patientId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const _StatCard(title: 'Appointments', count: '0', subtitle: 'Loading...', icon: Icons.event_available_rounded, accentColor: Color(0xFF0D9488), iconBgColor: Colors.white, statusText: 'Loading', statusColor: Color(0xFF0D9488), cardBgColor: Color(0xFFECFDF8));
        }
        
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const _StatCard(title: 'Appointments', count: '0', subtitle: 'No records available', icon: Icons.event_available_rounded, accentColor: Color(0xFF0D9488), iconBgColor: Colors.white, statusText: 'None', statusColor: Color(0xFF0D9488), cardBgColor: Color(0xFFECFDF8));
        }

        int upcoming = 0;
        int completed = 0;
        for (var doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final status = data['status']?.toString().toLowerCase() ?? '';
          if (status == 'pending' || status == 'approved' || status == 'in_consultation') {
            upcoming++;
          } else if (status == 'completed') {
            completed++;
          }
        }
        
        String subtitle = upcoming > 0 ? 'Upcoming Appointments' : (completed > 0 ? 'Completed Appointments' : 'Scheduled');
        String statusText = upcoming > 0 ? 'Upcoming' : (completed > 0 ? 'Completed' : 'Updated');

        return _StatCard(
          title: 'Appointments', 
          count: docs.length.toString(), 
          subtitle: subtitle, 
          icon: Icons.event_available_rounded, 
          accentColor: const Color(0xFF0D9488), 
          iconBgColor: Colors.white, 
          statusText: statusText, 
          statusColor: const Color(0xFF0D9488), 
          cardBgColor: const Color(0xFFECFDF8)
        );
      }
    );
  }
}

class _ReportStatCard extends StatelessWidget {
  final String patientId;
  const _ReportStatCard({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(patientId).collection('reports').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const _StatCard(title: 'Reports', count: '0', subtitle: 'Loading...', icon: Icons.folder_shared_rounded, accentColor: Color(0xFF2563EB), iconBgColor: Colors.white, statusText: 'Loading', statusColor: Color(0xFF2563EB), cardBgColor: Color(0xFFEFF6FF));
        }
        
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const _StatCard(title: 'Reports', count: '0', subtitle: 'No records available', icon: Icons.folder_shared_rounded, accentColor: Color(0xFF2563EB), iconBgColor: Colors.white, statusText: 'None', statusColor: Color(0xFF2563EB), cardBgColor: Color(0xFFEFF6FF));
        }

        return _StatCard(
          title: 'Reports', 
          count: docs.length.toString(), 
          subtitle: 'Latest Report Available', 
          icon: Icons.folder_shared_rounded, 
          accentColor: const Color(0xFF2563EB), 
          iconBgColor: Colors.white, 
          statusText: 'Updated', 
          statusColor: const Color(0xFF2563EB), 
          cardBgColor: const Color(0xFFEFF6FF)
        );
      }
    );
  }
}

class _PrescriptionStatCard extends StatelessWidget {
  final String patientId;
  const _PrescriptionStatCard({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('prescriptions').where('patientId', isEqualTo: patientId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const _StatCard(title: 'Prescriptions', count: '0', subtitle: 'Loading...', icon: Icons.medical_services_rounded, accentColor: Color(0xFFF59E0B), iconBgColor: Colors.white, statusText: 'Loading', statusColor: Color(0xFFF59E0B), cardBgColor: Color(0xFFFFF7E6));
        }
        
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const _StatCard(title: 'Prescriptions', count: '0', subtitle: 'No records available', icon: Icons.medical_services_rounded, accentColor: Color(0xFFF59E0B), iconBgColor: Colors.white, statusText: 'None', statusColor: Color(0xFFF59E0B), cardBgColor: Color(0xFFFFF7E6));
        }

        return _StatCard(
          title: 'Prescriptions', 
          count: docs.length.toString(), 
          subtitle: 'Active Medications', 
          icon: Icons.medical_services_rounded, 
          accentColor: const Color(0xFFF59E0B), 
          iconBgColor: Colors.white, 
          statusText: 'Safe', 
          statusColor: const Color(0xFFF59E0B), 
          cardBgColor: const Color(0xFFFFF7E6)
        );
      }
    );
  }
}


class _StatCard extends StatefulWidget {
  final String title;
  final String count;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final Color iconBgColor;
  final String statusText;
  final Color statusColor;

  final Color? cardBgColor;

  const _StatCard({
    required this.title,
    required this.count,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.iconBgColor,
    required this.statusText,
    required this.statusColor,
    this.cardBgColor,
  });

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: widget.cardBgColor ?? Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: widget.iconBgColor, shape: BoxShape.circle),
                  child: Icon(widget.icon, color: widget.accentColor, size: 24),
                ),
                Text(widget.statusText, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: widget.statusColor)),
              ],
            ),
            const SizedBox(height: 20),
            Text(widget.count, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
            const SizedBox(height: 4),
            Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
            const SizedBox(height: 2),
            Text(widget.subtitle, style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
          ],
        ),
      );
  }
}

class _ActionTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? iconBgColor;

  final Color? cardBgColor;
  final Color? borderColor;

  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.iconColor,
    this.iconBgColor,
    this.cardBgColor,
    this.borderColor,
  });

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: widget.cardBgColor ?? Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: widget.borderColor ?? const Color(0xFFE5E7EB), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: widget.iconBgColor ?? const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: widget.iconBgColor != null ? Colors.transparent : const Color(0xFFE2E8F0)),
                      ),
                      child: Icon(widget.icon, color: widget.iconColor ?? const Color(0xFF0D9488), size: 24),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
                          const SizedBox(height: 2),
                          Text(widget.subtitle, style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: widget.iconColor ?? const Color(0xFF94A3B8),
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
  }
}
