// Removed dart:io
import 'package:aarogyam/app.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/providers/notification_provider.dart';
import 'package:aarogyam/widgets/glass_sidebar.dart';
import 'package:aarogyam/screens/dashboard/hospital_management_screen.dart';
import 'package:aarogyam/screens/dashboard/completed_appointments_screen.dart';
import 'package:aarogyam/screens/dashboard/patient_medical_record_screen.dart';
import 'package:aarogyam/screens/dashboard/consultation_screen.dart';
import 'package:aarogyam/screens/dashboard/consultation_center_view.dart';
import 'package:aarogyam/screens/dashboard/analytics_dashboard_view.dart';
import 'package:aarogyam/screens/dashboard/senior_doctor_profile_view.dart';
import 'package:aarogyam/screens/dashboard/admin_patient_records_screen.dart';
import 'package:aarogyam/screens/dashboard/notification_screen.dart';
import 'package:aarogyam/widgets/notification_widget.dart';
import 'package:aarogyam/widgets/skeleton.dart';
import 'package:aarogyam/models/health_timeline_event.dart';
import '../../services/health_timeline_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

/// Executive colors for Senior Doctor Role
class SeniorColors {
  static const primary = Color(0xFF6366F1); // Indigo
  static const secondary = Color(0xFFA855F7); // Purple
  static const accent = Color(0xFFEC4899); // Pink
  static const bgSoft = Color(0xFFF4F8FF); // Soft light blue

  // New requested colors
  static const cardBg = Color(0xFFFFFFFF);
  static const borderLight = Color(0xFFDCE9FF);
  static const textDark = Color(0xFF1F2937);
  static const textSecondary = Color(0xFF64748B);
  static const hoverBg = Color(0xFFEDF4FF);
  
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);

  static const gradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const headerGradient = LinearGradient(
    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  int _tab = 0;

  static const _sidebarItems = [
    SidebarItem(label: 'Dashboard', icon: Icons.analytics_rounded),
    SidebarItem(label: 'Hospital Staff', icon: Icons.local_hospital_rounded),
    SidebarItem(label: 'Appointment Queue', icon: Icons.medical_services_rounded),
    SidebarItem(label: 'Completed Appointments', icon: Icons.task_alt_rounded),
    SidebarItem(label: 'Analytics', icon: Icons.insights_rounded),
    SidebarItem(label: 'Profile', icon: Icons.account_circle_rounded),
    SidebarItem(label: 'Logout', icon: Icons.logout_rounded),
  ];

  List<_TabItem> get _mobileTabs {
    final user = context.watch<AppAuthProvider>().appUser;
    final isSeniorDoctor = user?.subRole == 'Senior Doctor';
    return [
      const _TabItem('Home', Icons.grid_view_rounded),
      if (isSeniorDoctor) const _TabItem('Hospital', Icons.local_hospital_rounded),
      const _TabItem('Queue', Icons.medical_services_rounded),
      const _TabItem('Analytics', Icons.insights_rounded),
      const _TabItem('Menu', Icons.menu_rounded),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    final isSeniorDoctor = user?.subRole == 'Senior Doctor';
    
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1100;
    final isTablet = width >= 600 && width < 1100;
    final isMobile = width < 600;

    final visibleSidebarItems = _sidebarItems.map((item) {
      if (!isSeniorDoctor && item.label == 'Hospital Staff') {
        return SidebarItem(label: item.label, icon: item.icon, isHidden: true);
      }
      return item;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFF),
      drawer: isMobile ? _buildDrawer(context, visibleSidebarItems) : null,
      body: Row(
        children: [
          if (!isMobile)
            PremiumAdminSidebar(
              items: visibleSidebarItems,
              selectedIndex: _tab,
              isCollapsed: isTablet,
              onSelect: (i) => _handleNavigation(i),
            ),
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFF8FBFF), Color(0xFFEAF3FF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _buildContent(
                  context,
                  isDesktop: isDesktop,
                  onNavigate: (index) => setState(() => _tab = index),
                  key: ValueKey(_tab),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: !isMobile
          ? null
          : NavigationBar(
              selectedIndex: _getMobileBottomNavIndex(),
              onDestinationSelected: (i) => _handleMobileNav(i),
              destinations: _mobileTabs
                  .map(
                    (t) => NavigationDestination(
                      icon: Icon(t.icon),
                      label: t.label,
                      selectedIcon: _SelectedIcon(icon: t.icon),
                    ),
                  )
                  .toList(),
            ),
    );
  }

  void _handleMobileNav(int index) {
    if (index == _mobileTabs.length - 1) {
      Scaffold.of(context).openDrawer();
      return;
    }
    final label = _mobileTabs[index].label;
    if (label == 'Home') {
      setState(() => _tab = _sidebarItems.indexWhere((i) => i.label == 'Dashboard'));
    } else if (label == 'Hospital') {
      setState(() => _tab = _sidebarItems.indexWhere((i) => i.label == 'Hospital Staff'));
    } else if (label == 'Queue') {
      setState(() => _tab = _sidebarItems.indexWhere((i) => i.label == 'Appointment Queue'));
    } else if (label == 'Analytics') {
      setState(() => _tab = _sidebarItems.indexWhere((i) => i.label == 'Analytics'));
    }
  }

  int _getMobileBottomNavIndex() {
    if (_tab < 0 || _tab >= _sidebarItems.length) return _mobileTabs.length - 1;
    final label = _sidebarItems[_tab].label;
    final mobileLabels = _mobileTabs.map((t) => t.label).toList();
    if (label == 'Dashboard') return mobileLabels.indexOf('Home');
    if (label == 'Hospital Staff') return mobileLabels.indexOf('Hospital');
    if (label == 'Appointment Queue') return mobileLabels.indexOf('Queue');
    if (label == 'Analytics') return mobileLabels.indexOf('Analytics');
    return _mobileTabs.length - 1;
  }

  void _handleNavigation(int index) {
    if (_sidebarItems[index].label == 'Logout') {
      _showLogoutDialog();
      return;
    }
    setState(() => _tab = index);
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(Icons.logout_rounded, color: SeniorColors.primary),
            const SizedBox(width: 12),
            const Text('Logout', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text('Are you sure you want to logout from Aarogyam?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AppAuthProvider>().signOut();

              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AppEntryScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required bool isDesktop,
    required Function(int) onNavigate,
    Key? key,
  }) {
    if (_tab < 0 || _tab >= _sidebarItems.length) return const SizedBox.shrink();
    
    final label = _sidebarItems[_tab].label;

    if (label == 'Profile') {
      return SeniorDoctorProfileView(onLogout: _showLogoutDialog, isWebLayout: isDesktop);
    }
    if (label == 'Hospital Staff') {
      return const HospitalManagementScreen();
    }
    if (label == 'Appointment Queue') {
      return const ConsultationCenterView();
    }
    if (label == 'Completed Appointments') {
      return const CompletedAppointmentsScreen();
    }
    if (label == 'Analytics') {
      return const AnalyticsDashboardView();
    }

    if (label != 'Dashboard') {
      return Center(key: key, child: Text('Module $label under development'));
    }

    final name =
        context.watch<AppAuthProvider>().appUser?.fullName ?? 'Senior Doctor';

    return Builder(
      builder: (context) {
        final width = MediaQuery.sizeOf(context).width;
        final isTablet = width >= 600 && width < 1100;
        
        return _DashboardTabContent(
          key: key,
          name: name,
          isDesktop: isDesktop,
          isTablet: isTablet,
          onNavigateLabel: (l) {
            final idx = _sidebarItems.indexWhere((i) => i.label == l);
            if (idx != -1) onNavigate(idx);
          },
          onProfile: () {
            final idx = _sidebarItems.indexWhere((i) => i.label == 'Profile');
            if (idx != -1) onNavigate(idx);
          },
        );
      },
    );
  }

  Drawer _buildDrawer(BuildContext context, List<SidebarItem> visibleSidebarItems) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(right: 18),
          child: PremiumAdminSidebar(
            items: visibleSidebarItems,
            selectedIndex: _tab.clamp(0, visibleSidebarItems.length - 1),
            onSelect: (i) {
              Navigator.pop(context);
              _handleNavigation(i);
            },
          ),
        ),
      ),
    );
  }
}

class _DashboardTabContent extends StatefulWidget {
  const _DashboardTabContent({
    super.key,
    required this.name,
    required this.isDesktop,
    required this.isTablet,
    required this.onNavigateLabel,
    this.onProfile,
  });

  final String name;
  final bool isDesktop;
  final bool isTablet;
  final Function(String) onNavigateLabel;
  final VoidCallback? onProfile;

  @override
  State<_DashboardTabContent> createState() => _DashboardTabContentState();
}

class _DashboardTabContentState extends State<_DashboardTabContent> {
  Stream<List<AppointmentModel>>? _todayStream;
  Stream<List<AppointmentModel>>? _upcomingStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_todayStream == null || _upcomingStream == null) {
      final doctorId = context.read<AppAuthProvider>().firebaseUser?.uid;
      if (doctorId != null && doctorId.isNotEmpty) {
        final provider = context.read<AppointmentProvider>();
        // Using optimized streams that filter server-side
        _todayStream = provider.getTodayDoctorAppointmentsStream(doctorId);
        _upcomingStream = provider.getApprovedDoctorAppointmentsStream(doctorId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_todayStream == null || _upcomingStream == null) {
      return const Padding(
        padding: EdgeInsets.all(24.0),
        child: SkeletonListTile(),
      );
    }

    return StreamBuilder<List<AppointmentModel>>(
      stream: _todayStream,
      builder: (context, todaySnapshot) {
        return StreamBuilder<List<AppointmentModel>>(
          stream: _upcomingStream,
          builder: (context, upcomingSnapshot) {
            
            // Extract data
            final todayAppointments = todaySnapshot.data ?? [];
            final upcomingAppointmentsRaw = upcomingSnapshot.data ?? [];
            
            // Calculate stats
            final todayTotal = todayAppointments.length;
            int pending = 0;
            int completed = 0;
            
            for (final a in todayAppointments) {
              if (a.status.toLowerCase() == 'pending') pending++;
              if (a.status.toLowerCase() == 'completed') completed++;
            }

            final todayStr = DateTime.now().toString().split(' ')[0];
            final upcomingAppointments = upcomingAppointmentsRaw
                .where((a) => a.appointmentDate.compareTo(todayStr) > 0)
                .toList();

            final isDataReady = todaySnapshot.connectionState == ConnectionState.active &&
                                upcomingSnapshot.connectionState == ConnectionState.active;

            return SingleChildScrollView(
              child: Column(
                children: [
                  _SeniorHeaderSection(
                    doctorName: widget.name,
                    todayCount: todayTotal,
                    onMenu: widget.isDesktop
                        ? null
                        : () => Scaffold.of(context).openDrawer(),
                    onProfile: widget.onProfile,
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.isDesktop ? 32 : (widget.isTablet ? 24 : 16),
                      vertical: 32,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle(context, 'Hospital Overview'),
                        const SizedBox(height: 24),
                        if (!isDataReady)
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: widget.isDesktop ? 4 : (widget.isTablet ? 2 : 1),
                            crossAxisSpacing: 24,
                            mainAxisSpacing: 24,
                            childAspectRatio: widget.isDesktop ? 2.2 : (widget.isTablet ? 2.5 : 3.0),
                            children: List.generate(4, (index) => const SkeletonCard(height: 120)),
                          )
                        else
                          _StatGrid(
                            todayTotal: todayTotal,
                            pending: pending,
                            completed: completed,
                            upcoming: upcomingAppointments.length,
                          ),
                        
                        const SizedBox(height: 32),
                        
                        _buildSectionTitle(context, 'Quick Actions'),
                        const SizedBox(height: 24),
                        _QuickActionsGrid(onNavigateLabel: widget.onNavigateLabel),

                        const SizedBox(height: 32),
                        
                        _buildSectionTitle(context, 'Today\'s Schedule'),
                        const SizedBox(height: 24),
                        if (!isDataReady)
                          Column(
                            children: const [
                              SkeletonListTile(),
                              SkeletonListTile(),
                              SkeletonListTile(),
                            ],
                          )
                        else
                          _CurrentAppointmentsSection(
                            todayAppointments: todayAppointments.where((a) => a.status.toLowerCase() == 'approved').toList(),
                            upcomingAppointments: upcomingAppointments,
                          ),
                        
                        const SizedBox(height: 32),
                        
                        _buildSectionTitle(context, 'Recent Notifications'),
                        const SizedBox(height: 24),
                        const _RecentNotificationsSection(),
                        
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
        );
      }
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w900,
        color: SeniorColors.textDark,
        letterSpacing: -0.5,
      ),
    );
  }
}

class _SeniorHeaderSection extends StatelessWidget {
  const _SeniorHeaderSection({required this.doctorName, this.todayCount, this.onMenu, this.onProfile});
  final String doctorName;
  final int? todayCount;
  final VoidCallback? onMenu;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return PhysicalShape(
      clipper: _CurvedHeaderClipper(),
      color: Colors.transparent,
      elevation: 10,
      shadowColor: SeniorColors.primary.withValues(alpha: 0.3),
      child: Container(
        padding: EdgeInsets.fromLTRB(32, topPad + 32, 32, 48),
        decoration: const BoxDecoration(gradient: SeniorColors.headerGradient),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (onMenu != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: IconButton(
                      onPressed: onMenu,
                      icon: const Icon(
                        Icons.menu_open_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                const CircleAvatar(
                  radius: 24,
                  backgroundColor: Colors.white24,
                  child: Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Welcome Back,',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dr. $doctorName',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Availability Status & Appointments
                      Consumer<AppAuthProvider>(
                        builder: (context, auth, _) {
                          final user = auth.appUser;
                          final status = user?.dynamicAvailabilityStatus ?? 'Offline';
                          Color statusColor = Colors.red;
                          if (status == 'Available') statusColor = Colors.green;
                          if (status == 'Booking Closed') statusColor = Colors.orange;

                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: statusColor,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Status: $status',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (todayCount != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Today\'s Appointments: $todayCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                StreamBuilder<int>(
                  stream: context.watch<NotificationProvider>().getUnreadCountStream(),
                  builder: (context, snapshot) {
                    final count = snapshot.data ?? 0;
                    return _HeaderActionIcon(
                      icon: Icons.notifications_active_outlined,
                      count: count > 0 ? count.toString() : '',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const NotificationScreen()),
                        );
                      },
                    );
                  },
                ),
                const SizedBox(width: 12),
                Consumer<AppAuthProvider>(
                  builder: (context, auth, _) {
                    final imageUrl = auth.appUser?.profileImage;
                    return GestureDetector(
                      onTap: onProfile,
                      child: Hero(
                        tag: 'seniorProfile',
                        child: CircleAvatar(
                          radius: 22,
                          backgroundColor: Colors.white24,
                          backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
                              ? NetworkImage(imageUrl)
                              : null,
                          child: (imageUrl == null || imageUrl.isEmpty)
                              ? const Icon(Icons.person_rounded, color: Colors.white, size: 20)
                              : null,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CurvedHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 40);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height,
      size.width * 0.5,
      size.height - 20,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 10,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> _) => false;
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({
    required this.todayTotal,
    required this.pending,
    required this.completed,
    required this.upcoming,
  });

  final int todayTotal;
  final int pending;
  final int completed;
  final int upcoming;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    int crossAxisCount = width >= 1200 ? 4 : (width >= 700 ? 2 : 1);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 32,
      mainAxisSpacing: 32,
      childAspectRatio: 2.2,
      children: [
        _StatCard(
          label: 'Today\'s Total Appointments',
          value: todayTotal.toString(),
          icon: Icons.people_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF4F46E5), Color(0xFF6366F1)]),
        ),
        _StatCard(
          label: 'Pending Consultations',
          value: pending.toString(),
          icon: Icons.pending_actions_rounded,
          gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)]),
        ),
        _StatCard(
          label: 'Completed Consultations',
          value: completed.toString(),
          icon: Icons.check_circle_outline_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF34D399)]),
        ),
        _StatCard(
          label: 'Upcoming Appointments',
          value: upcoming.toString(),
          icon: Icons.event_available_rounded,
          gradient: const LinearGradient(colors: [Color(0xFFEC4899), Color(0xFFF472B6)]),
        ),
      ],
    );
  }
}

class _StatCard extends StatefulWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.gradient,
  });
  final String label, value;
  final IconData icon;
  final Gradient gradient;

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width >= 1100;

    return MouseRegion(
      onEnter: (_) => isDesktop ? setState(() => _isHovered = true) : null,
      onExit: (_) => isDesktop ? setState(() => _isHovered = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0.0, _isHovered ? -6.0 : 0.0, 0.0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: widget.gradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: widget.gradient.colors.last.withValues(alpha: _isHovered ? 0.3 : 0.15),
              blurRadius: _isHovered ? 25 : 15,
              offset: Offset(0, _isHovered ? 12 : 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(widget.icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.label,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.visible,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({required this.onNavigateLabel});
  final Function(String) onNavigateLabel;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final user = context.watch<AppAuthProvider>().appUser;
    final isSeniorDoctor = user?.subRole == 'Senior Doctor';
    
    return LayoutBuilder(
      builder: (context, constraints) {
        int crossAxisCount;
        if (screenWidth >= 1100) {
          crossAxisCount = 4;
        } else if (screenWidth >= 700) {
          crossAxisCount = 2;
        } else {
          crossAxisCount = 1;
        }

        double aspectRatio = 1.2;
        if (crossAxisCount == 1) {
          aspectRatio = 2.5;
        } else if (crossAxisCount == 4 && screenWidth < 1400) {
          // Adjust aspect ratio slightly for laptops so cards don't feel too squeezed vertically
          aspectRatio = 1.05; 
        }

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 24,
          mainAxisSpacing: 24,
          childAspectRatio: aspectRatio,
          children: [
            if (isSeniorDoctor)
              _ActionCard(
                title: 'Hospital Staff',
                subtitle: 'View hospital staff and doctors',
                icon: Icons.groups_rounded,
                gradient: const LinearGradient(
                  colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                onTap: () => onNavigateLabel('Hospital Staff'),
              ),
            _ActionCard(
              title: 'Appointment Queue',
              subtitle: 'Manage live queue & video calls',
              icon: Icons.medical_services_rounded,
              gradient: const LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              onTap: () => onNavigateLabel('Appointment Queue'),
            ),
            _ActionCard(
              title: 'Patient Records',
              subtitle: 'Access full medical histories',
              icon: Icons.folder_shared_rounded,
              gradient: const LinearGradient(
                colors: [Color(0xFF059669), Color(0xFF10B981)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const AdminPatientRecordsScreen(),
                ));
              },
            ),
            _ActionCard(
              title: 'Completed Appointments',
              subtitle: 'Review past consultations',
              icon: Icons.task_alt_rounded,
              gradient: const LinearGradient(
                colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              onTap: () => onNavigateLabel('Completed Appointments'),
            ),
          ],
        );
      },
    );
  }
}

class _ActionCard extends StatefulWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    this.onTap,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final Gradient gradient;
  final VoidCallback? onTap;

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0.0, _isHovered ? -6.0 : 0.0, 0.0),
        decoration: BoxDecoration(
          gradient: widget.gradient,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: widget.gradient.colors.last.withValues(alpha: _isHovered ? 0.3 : 0.15),
              blurRadius: _isHovered ? 25 : 15,
              offset: Offset(0, _isHovered ? 12 : 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(22),
            splashColor: Colors.white24,
            highlightColor: Colors.white10,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(widget.icon, color: Colors.white, size: 28),
                  ),
                  const Spacer(),
                  Text(
                    widget.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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



class _CurrentAppointmentsSection extends StatelessWidget {
  const _CurrentAppointmentsSection({
    required this.todayAppointments,
    required this.upcomingAppointments,
  });

  final List<AppointmentModel> todayAppointments;
  final List<AppointmentModel> upcomingAppointments;

  @override
  Widget build(BuildContext context) {
    // Sort today by time
    final sortedToday = List<AppointmentModel>.from(todayAppointments)
      ..sort((a, b) => a.appointmentTime.compareTo(b.appointmentTime));

    // Sort upcoming by Date then Time
    final sortedUpcoming = List<AppointmentModel>.from(upcomingAppointments)
      ..sort((a, b) {
        int dateCmp = a.appointmentDate.compareTo(b.appointmentDate);
        if (dateCmp != 0) return dateCmp;
        return a.appointmentTime.compareTo(b.appointmentTime);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
            if (sortedToday.isEmpty)
              _buildEmptyState('No Appointments Scheduled for Today')
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sortedToday.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) => _AppointmentCard(appt: sortedToday[index]),
              ),
              
            const SizedBox(height: 32),
            Text(
              'Upcoming Appointments',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: SeniorColors.textDark,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),
            
            if (sortedUpcoming.isEmpty)
              _buildEmptyState('No Upcoming Appointments')
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: sortedUpcoming.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) => _AppointmentCard(appt: sortedUpcoming[index]),
              ),
          ],
        );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SeniorColors.primary.withValues(alpha: 0.1)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.event_available_rounded, size: 64, color: SeniorColors.primary.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blueGrey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Appointments approved by admin will appear here.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentModel appt;
  const _AppointmentCard({required this.appt});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(appt.patientId).get(),
      builder: (context, userSnap) {
        String profileUrl = '';
        String ageStr = appt.patientAge ?? '-';
        String genderStr = appt.patientGender ?? '-';
        
        if (userSnap.hasData && userSnap.data!.exists) {
           final userData = userSnap.data!.data() as Map<String, dynamic>;
           profileUrl = userData['profileImageUrl'] ?? userData['profileImage'] ?? '';
           ageStr = userData['age']?.toString() ?? ageStr;
           genderStr = userData['gender'] ?? genderStr;
        }
        
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SeniorColors.primary.withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: SeniorColors.primary.withValues(alpha: 0.1),
                    backgroundImage: profileUrl.isNotEmpty ? NetworkImage(profileUrl) : null,
                    child: profileUrl.isEmpty
                        ? Text(appt.patientName.isNotEmpty ? appt.patientName[0].toUpperCase() : '?', style: const TextStyle(color: SeniorColors.primary, fontWeight: FontWeight.bold))
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              appt.patientName,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('APPROVED', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.w900)),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('PENDING CONSULTATION', style: TextStyle(color: Colors.orange, fontSize: 10, fontWeight: FontWeight.w900)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'ID: ${appt.patientId} • Date: ${appt.appointmentDate} • Time: ${appt.appointmentTime}',
                          style: const TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SeniorColors.bgSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _InfoColumn(label: 'Age', value: ageStr),
                    _InfoColumn(label: 'Gender', value: genderStr),
                    Expanded(child: _InfoColumn(label: 'Reason for Visit', value: appt.symptoms.isNotEmpty ? appt.symptoms : 'Not specified')),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF1565C0)]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () async {
                            if (userSnap.hasData && userSnap.data!.exists) {
                              if (context.mounted) {
                                Navigator.push(context, MaterialPageRoute(
                                  builder: (_) => ConsultationScreen(appointment: appt),
                                ));
                              }
                            }
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.medical_information_rounded, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text('Start Consultation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF43A047)]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.green.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Row(
                                  children: [
                                    Icon(Icons.check_circle_rounded, color: Colors.green),
                                    SizedBox(width: 8),
                                    Text('Complete Consultation', style: TextStyle(fontSize: 18)),
                                  ],
                                ),
                                content: const Text(
                                  'Are you sure you want to complete this appointment?\n\n'
                                  'The following data will be saved:\n'
                                  '• Prescription\n'
                                  '• Medical Notes\n'
                                  '• Uploaded Reports\n'
                                  '• Diet Plan\n'
                                  '• Health Analytics\n'
                                  '• Consultation History'
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                    onPressed: () async {
                                      Navigator.pop(context);
                                      if (appt.appointmentId != null) {
                                        await context.read<AppointmentProvider>().updateStatus(appt.appointmentId!, 'completed');
                                      }
                                      await HealthTimelineService().logEvent(
                                        patientId: appt.patientId,
                                        eventType: TimelineEventType.consultationCompleted,
                                        title: "Visit Completed",
                                        description: "Consultation completed by Dr. ${appt.doctorName}.",
                                        doctorId: appt.doctorId,
                                        doctorName: appt.doctorName,
                                        sourceDocId: appt.appointmentId,
                                      );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Visit marked as completed!')));
                                      }
                                    },
                                    child: const Text('Complete Consultation'),
                                  ),
                                ],
                              ),
                            );
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text('Complete Consultation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Colors.redAccent, Colors.red]),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.red.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            final reasonController = TextEditingController();
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Reject Appointment'),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text('Are you sure you want to reject this consultation?'),
                                    const SizedBox(height: 16),
                                    TextField(
                                      controller: reasonController,
                                      decoration: const InputDecoration(
                                        labelText: 'Reason (Optional)',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                    onPressed: () async {
                                      Navigator.pop(context);
                                      if (appt.appointmentId != null) {
                                        final docName = context.read<AppAuthProvider>().appUser?.fullName ?? appt.doctorName;
                                        await context.read<AppointmentProvider>().rejectAppointment(appt, reasonController.text.trim(), docName);
                                      }
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Consultation Rejected!'), backgroundColor: Colors.red));
                                      }
                                    },
                                    child: const Text('Reject'),
                                  ),
                                ],
                              ),
                            );
                          },
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.cancel_outlined, color: Colors.white, size: 18),
                              SizedBox(width: 4),
                              Text('Reject', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF8E24AA), Color(0xFF6A1B9A)]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.purple.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PatientMedicalRecordScreen(
                              patientId: appt.patientId,
                              patientName: appt.patientName,
                            ),
                          ),
                        );
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_edu_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text('View Patient History', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }
    );
  }
}

class _InfoColumn extends StatelessWidget {
  final String label;
  final String value;
  const _InfoColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}

class _SeniorProfileView extends StatefulWidget {
  const _SeniorProfileView({required this.onLogout});
  final VoidCallback onLogout;

  @override
  State<_SeniorProfileView> createState() => _SeniorProfileViewState();
}

class _SeniorProfileViewState extends State<_SeniorProfileView> {
  bool _isUploading = false;

  Future<void> _updateProfileImage() async {
    final auth = context.read<AppAuthProvider>();
    final userId = auth.firebaseUser?.uid;
    if (userId == null) return;

    try {
      Uint8List? fileBytes;

      if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.linux || defaultTargetPlatform == TargetPlatform.macOS)) {
        final result = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
        if (result == null) return;
        fileBytes = result.files.single.bytes;
      } else {
        final picker = ImagePicker();
        final XFile? image = await picker.pickImage(source: ImageSource.gallery);
        if (image == null) return;
        fileBytes = await image.readAsBytes();
      }

      setState(() => _isUploading = true);

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('senior_doctors/$userId/profile.jpg');

      if (fileBytes != null) {
        await storageRef.putData(fileBytes);
      } else {
        throw Exception("No file bytes available");
      }

      final downloadUrl = await storageRef.getDownloadURL();

      // Update Firestore in senior_doctors collection as required
      await FirebaseFirestore.instance
          .collection('senior_doctors')
          .doc(userId)
          .set({
            'profileImageUrl': downloadUrl,
            'lastUpdated': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
          
      // Also sync with main AppUser profileImage for UI consistency
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'profileImage': downloadUrl});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile image updated successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final user = auth.appUser;
    final imageUrl = user?.profileImage;

    return Stack(
      children: [
        SingleChildScrollView(
          child: Column(
            children: [
              _SeniorHeaderSection(doctorName: user?.fullName ?? 'Authority'),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SeniorColors.gradient,
                          ),
                          child: CircleAvatar(
                            radius: 65,
                            backgroundColor: Colors.grey[200],
                            backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
                                ? NetworkImage(imageUrl)
                                : null,
                            child: (imageUrl == null || imageUrl.isEmpty)
                                ? const Icon(Icons.person_rounded, size: 60, color: Colors.grey)
                                : null,
                          ),
                        ),
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: Colors.white,
                          child: IconButton(
                            onPressed: _updateProfileImage,
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            color: SeniorColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'SNR-2024-0089',
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 32),
                    _buildProfessionalStatsGrid(),
                    const SizedBox(height: 24),
                    _buildInfoSection(context, 'Authority Profile', [
                      _InfoRow(
                        Icons.school_rounded,
                        'Qualification',
                        'MD, Cardiology',
                      ),
                      _InfoRow(
                        Icons.star_rounded,
                        'Specialization',
                        'Cardiovascular Surgery',
                      ),
                      _InfoRow(
                        Icons.work_history_rounded,
                        'Experience',
                        '15+ Years',
                      ),
                      _InfoRow(
                        Icons.domain_rounded,
                        'Hospital',
                        'Aarogyam City Hospital',
                      ),
                      _InfoRow(
                        Icons.business_rounded,
                        'Department',
                        'Surgery Unit A',
                      ),
                      _InfoRow(
                        Icons.verified_user_rounded,
                        'License No',
                        'MC-IND-7762',
                      ),
                      _InfoRow(
                        Icons.calendar_today_rounded,
                        'Joined Date',
                        '12 Jan 2021',
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _buildInfoSection(context, 'Contact Details', [
                      _InfoRow(
                        Icons.email_rounded,
                        'Email',
                        user?.email ?? 'senior.doc@aarogyam.com',
                      ),
                      _InfoRow(
                        Icons.phone_rounded,
                        'Phone Number',
                        '+91 98765 43210',
                      ),
                    ]),
                    const SizedBox(height: 24),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Quick Actions',
                        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ActionTile(Icons.history_rounded, 'View Activity History'),
                    _ActionTile(Icons.lock_reset_rounded, 'Change Password'),
                    _ActionTile(Icons.settings_suggest_rounded, 'Account Settings'),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[600],
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: widget.onLogout,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text(
                          'Logout from Aarogyam',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_isUploading)
          Positioned.fill(
            child: const SizedBox(
              height: 200,
              child: SkeletonCard(height: 200),
            ),
          ),
      ],
    );
  }

  Widget _buildProfessionalStatsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.8,
      children: [
        const _StatCard(
          label: 'Total Patients',
          value: '1.2k+',
          icon: Icons.people_rounded,
          gradient: LinearGradient(
            colors: [SeniorColors.primary, Color(0xFF818CF8)],
          ),
        ),
        const _StatCard(
          label: 'Prescriptions',
          value: '840',
          icon: Icons.description_rounded,
          gradient: LinearGradient(
            colors: [Colors.teal, Color(0xFF2DD4BF)],
          ),
        ),
        const _StatCard(
          label: 'Jr Doctors',
          value: '12',
          icon: Icons.medical_services_rounded,
          gradient: LinearGradient(
            colors: [SeniorColors.secondary, Color(0xFFC084FC)],
          ),
        ),
        const _StatCard(
          label: 'Reports',
          value: '256',
          icon: Icons.fact_check_rounded,
          gradient: LinearGradient(
            colors: [Colors.orange, Color(0xFFFB923C)],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoSection(
    BuildContext context,
    String title,
    List<Widget> children,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: Colors.indigo,
            ),
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.label, this.val);
  final IconData icon;
  final String label, val;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            val,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () {},
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: SeniorColors.bgSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: SeniorColors.primary, size: 20),
        ),
        title: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: Colors.grey,
        ),
      ),
    );
  }
}

class _HeaderActionIcon extends StatelessWidget {
  const _HeaderActionIcon({required this.icon, required this.count, this.onTap});
  final IconData icon;
  final String count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        IconButton(
          onPressed: onTap ?? () {},
          icon: Icon(icon, color: Colors.white, size: 28),
        ),
        if (count.isNotEmpty && count != '0')
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              child: Text(
                count,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RecentNotificationsSection extends StatelessWidget {
  const _RecentNotificationsSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StreamBuilder(
            stream: context.watch<NotificationProvider>().getRecentNotificationsStream(limit: 4),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Column(
                  children: const [
                    SkeletonListTile(),
                    SkeletonListTile(),
                  ],
                );
              }
              final notifications = snapshot.data ?? [];
              
              if (notifications.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('No new notifications', style: TextStyle(color: Colors.grey)),
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: notifications.length,
                separatorBuilder: (_, __) => const Divider(height: 24),
                itemBuilder: (context, index) {
                  return NotificationWidget(notification: notifications[index]);
                },
              );
            },
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationScreen()),
                );
              },
              child: const Text('View All Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabItem {
  const _TabItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _SelectedIcon extends StatelessWidget {
  const _SelectedIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: SeniorColors.gradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(icon, color: Colors.white),
    );
  }
}
