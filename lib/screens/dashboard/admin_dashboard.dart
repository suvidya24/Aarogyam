// Removed dart:io import
import 'package:aarogyam/app.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/providers/admin_provider.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/services/admin_service.dart';
import 'package:aarogyam/widgets/queue_token_widget.dart';

import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/screens/dashboard/admin_analytics_screen.dart';
import 'package:aarogyam/screens/dashboard/admin_approval_screen.dart';
import 'package:aarogyam/screens/dashboard/admin_patient_records_screen.dart';
import 'package:aarogyam/screens/dashboard/admin_queue_screen.dart';
import 'package:aarogyam/screens/dashboard/doctor_availability_management_screen.dart';
import 'package:aarogyam/widgets/glass_sidebar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aarogyam/services/cloudinary_service.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:aarogyam/utils/admin_theme.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:aarogyam/widgets/admin_stat_card.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _tab = 0;

  static const _sidebarItems = [
    SidebarItem(label: 'Dashboard', icon: Icons.grid_view_rounded),
    SidebarItem(label: 'Approve Requests', icon: Icons.how_to_reg_rounded),
    SidebarItem(label: 'Queue Management', icon: Icons.reorder_rounded),
    SidebarItem(label: 'Patient Records', icon: Icons.folder_shared_rounded),
    SidebarItem(label: 'Doctor Management', icon: Icons.medical_services_rounded),
    SidebarItem(label: 'Analytics', icon: Icons.analytics_rounded),
    SidebarItem(label: 'Profile', icon: Icons.manage_accounts_rounded),
    SidebarItem(label: 'Logout', icon: Icons.logout_rounded),
  ];

  // Mobile Navigation Tabs
  static const _mobileTabs = [
    _TabItem('Home', Icons.home_filled),
    _TabItem('Approve', Icons.how_to_reg_rounded),
    _TabItem('Queue', Icons.people_outline_rounded),
    _TabItem('Records', Icons.folder_shared_rounded),
    _TabItem('Profile', Icons.account_box_rounded),
  ];

  void _handleNavigation(int index) {
    if (_sidebarItems[index].label == 'Logout') {
      _showLogoutDialog();
      return;
    }

    final label = _sidebarItems[index].label;

    if (label == 'Doctor Management') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const DoctorAvailabilityManagementScreen(),
        ),
      );
      return;
    } else if (['Reports', 'Settings'].contains(label)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label feature coming soon!')),
      );
      return;
    }

    setState(() {
      // Just set the tab to the selected index from the sidebar
      _tab = index;
    });
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Logout',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text('Are you sure you want to logout from Aarogyam?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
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

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWebLayout = width >= 1100;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: Scaffold(
        backgroundColor: AdminTheme.bgSoft,
        drawer: isWebLayout ? null : _buildDrawer(context),
        body: Row(
          children: [
            if (isWebLayout)
              SizedBox(
                width: 280,
                child: Consumer<AppAuthProvider>(
                  builder: (context, auth, _) {
                    return PremiumAdminSidebar(
                      items: _sidebarItems,
                      selectedIndex: _tab,
                      onSelect: _handleNavigation,
                    );
                  },
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _buildContent(
                  context,
                  isWebLayout: isWebLayout,
                  key: ValueKey(_tab),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: isWebLayout
            ? null
            : NavigationBar(
                selectedIndex: _tab >= _mobileTabs.length ? 0 : _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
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
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(right: 18),
          child: PremiumAdminSidebar(
            items: _sidebarItems,
            selectedIndex: _tab.clamp(0, _sidebarItems.length - 1),
            onSelect: (i) {
              Navigator.pop(context);
              _handleNavigation(i);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context, {
    required bool isWebLayout,
    Key? key,
  }) {
    final auth = context.watch<AppAuthProvider>();
    final user = auth.appUser;
    final name = user?.fullName ?? 'Aarogyam Admin';

    String currentLabel = '';
    if (isWebLayout) {
      if (_tab >= 0 && _tab < _sidebarItems.length) {
        currentLabel = _sidebarItems[_tab].label;
      }
    } else {
      if (_tab >= 0 && _tab < _mobileTabs.length && _tab != 5) {
        // Only use mobileTabs if we didn't explicitly select Analytics (index 5) or Profile (index 6) from drawer
        // Actually, to make it robust:
        currentLabel = _mobileTabs[_tab].label;
      }
      
      // If currentLabel is still empty or mismatched from drawer selection, 
      // check if it was a sidebar item outside normal mobile tabs
      if (_tab >= _mobileTabs.length && _tab < _sidebarItems.length) {
        currentLabel = _sidebarItems[_tab].label;
      }
    }

    if (currentLabel == 'Profile') {
      return _AdminProfileView(
        key: const ValueKey('admin_profile_view'),
        onLogout: _showLogoutDialog,
        isWebLayout: isWebLayout,
      );
    }
    if (currentLabel == 'Approve Requests' || currentLabel == 'Approve') {
      return const AdminApprovalScreen(key: ValueKey('admin_approval_screen'));
    }
    if (currentLabel == 'Queue Management' || currentLabel == 'Queue') {
      return const AdminQueueScreen(key: ValueKey('admin_queue_screen'));
    }
    if (currentLabel == 'Patient Records' || currentLabel == 'Records') {
      return const AdminPatientRecordsScreen(key: ValueKey('admin_patient_records_screen'));
    }
    if (currentLabel == 'Doctor Management') {
      // Placeholder or actual screen
      return const Center(child: Text('Doctor Management'));
    }
    if (currentLabel == 'Analytics') {
      return const AdminAnalyticsScreen(key: ValueKey('admin_analytics_screen'));
    }

    // Default: Dashboard (Home)
    return SingleChildScrollView(
      key: key,
      child: Column(
        children: [
          _AdminHeaderSection(
            adminName: name,
            onMenu: isWebLayout ? null : () => Scaffold.of(context).openDrawer(),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isWebLayout ? 32 : 16,
              vertical: 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _AdminStatGrid(),
                const SizedBox(height: 32),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionTitle(context, 'Management Actions'),
                          const SizedBox(height: 16),
                          _QuickActionsGrid(
                            onApproveTap: () => setState(() => _tab = 1),
                            onQueueTap: () => setState(() => _tab = 2),
                            onRecordsTap: () => setState(() => _tab = 3),
                          ),
                          const SizedBox(height: 32),
                          _buildSectionTitle(context, 'Live Patient Queue'),
                          const SizedBox(height: 16),
                          _LiveQueueList(onViewAll: () {
                            setState(() => _tab = 2);
                          }),
                        ],
                      ),
                    ),
                    if (isWebLayout) ...[
                      const SizedBox(width: 24),
                      const Expanded(child: _OperationsInsights()),
                    ],
                  ],
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w900,
            color: AdminTheme.textPrimary,
            letterSpacing: -0.5,
          ),
    );
  }
}

class _AdminHeaderSection extends StatelessWidget {
  const _AdminHeaderSection({required this.adminName, this.onMenu});
  final String adminName;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    final now = DateTime.now();
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final dateStr = '${now.day} ${months[now.month - 1]}, ${now.year}';

    return Container(
      padding: EdgeInsets.fromLTRB(24, topPad + 24, 24, 32),
      decoration: const BoxDecoration(
        color: Colors.transparent,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (onMenu != null)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: IconButton(
                    onPressed: onMenu,
                    icon: const Icon(Icons.menu_rounded, color: AdminTheme.textPrimary),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Hello,',
                      style: AdminTheme.title.copyWith(color: AdminTheme.textSecondary, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      adminName,
                      style: AdminTheme.heading.copyWith(fontSize: 28, color: AdminTheme.textPrimary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: AdminTheme.bgStart,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AdminTheme.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 14, color: AdminTheme.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      dateStr,
                      style: AdminTheme.body.copyWith(fontWeight: FontWeight.w600, color: AdminTheme.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Consumer<AdminProvider>(
            builder: (context, adminProvider, _) {
              if (adminProvider.statsLoading) {
                return Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: AdminTheme.primary.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                );
              }
              final todayPatients = adminProvider.todayPatientsCount;
              final pendingRequests = adminProvider.pendingApprovalCount;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.info_outline_rounded, color: Color(0xFF10B981), size: 18),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Hospital Status: Today $todayPatients appointments are scheduled and $pendingRequests requests require approval.',
                      style: AdminTheme.body.copyWith(color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}



/// Statistics Grid with real-time Firestore data & Local Filtering
class _AdminStatGrid extends StatefulWidget {
  const _AdminStatGrid();

  @override
  State<_AdminStatGrid> createState() => _AdminStatGridState();
}

class _AdminStatGridState extends State<_AdminStatGrid> {
  String _filter = 'All'; // 'All' or 'Today'

  Widget _buildFilterBtn(String title) {
    final isActive = _filter == title;
    return GestureDetector(
      onTap: () {
        setState(() => _filter = title);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AdminTheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isActive ? Colors.white : AdminTheme.textSecondary,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    int crossAxisCount = width > 1200 ? 4 : (width > 800 ? 2 : 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Hospital Operations Overview',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: AdminTheme.textPrimary,
                    letterSpacing: -0.5,
                  ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AdminTheme.border),
              ),
              padding: const EdgeInsets.all(4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildFilterBtn('All'),
                  _buildFilterBtn('Today'),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        StreamBuilder<List<AppUser>>(
          stream: AdminService().getAllDoctorsStream(),
          builder: (context, doctorsSnapshot) {
            return StreamBuilder<List<AppointmentModel>>(
              stream: context.read<AppointmentProvider>().allAppointmentsStream,
              builder: (context, apptsSnapshot) {
                if (!apptsSnapshot.hasData || !doctorsSnapshot.hasData) {
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 180,
                    ),
                    itemCount: 6,
                    itemBuilder: (context, index) => Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                  );
                }

                // Apply Filters
                final now = DateTime.now();
                final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
                
                var allAppts = apptsSnapshot.data ?? [];
                var allDoctors = doctorsSnapshot.data ?? [];

                // Filter Active Doctors
                var activeDoctors = allDoctors.where((user) {
                  final isDoctorRole = user.subRole == 'Senior Doctor' || user.subRole == 'Junior Doctor' || user.role == 'doctor';
                  return isDoctorRole && user.isBlocked == false && user.availabilityOverride == 'Online';
                }).toList();

                if (_filter == 'Today') {
                  allAppts = allAppts.where((a) => a.appointmentDate == todayStr).toList();
                  // No need to filter active doctors by today, they are currently online.
                }

                // Computations
                final uniquePatients = allAppts.map((a) => a.patientId).toSet().length;
                final pending = allAppts.where((a) => a.status.toLowerCase() == 'pending').length;
                final rejected = allAppts.where((a) => a.status.toLowerCase() == 'rejected').length;
                final completed = allAppts.where((a) => a.status.toLowerCase() == 'completed').length;
                final totalAppts = allAppts.length;

                return GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    mainAxisExtent: 180,
                  ),
                  children: [
                    AdminStatCard(
                      label: _filter == 'All' ? 'Total Patients' : "Today's Patients",
                      value: '$uniquePatients',
                      icon: Icons.group_rounded,
                      color: const Color(0xFF8B5CF6),
                      bgColor: Colors.white,
                      borderColor: const Color(0xFFE2E8F0),
                      iconBgColor: const Color(0xFFF3E8FF),
                      delay: 0,
                    ),
                    AdminStatCard(
                      label: _filter == 'All' ? 'Pending Approvals' : "Today's Pending Approvals",
                      value: '$pending',
                      icon: Icons.pending_actions_rounded,
                      color: const Color(0xFFF59E0B),
                      bgColor: Colors.white,
                      borderColor: const Color(0xFFE2E8F0),
                      iconBgColor: const Color(0xFFFEF3C7),
                      delay: 100,
                    ),
                    AdminStatCard(
                      label: _filter == 'All' ? 'Rejected Appointments' : "Today's Rejected Appointments",
                      value: '$rejected',
                      icon: Icons.highlight_off_rounded,
                      color: const Color(0xFFEF4444),
                      bgColor: Colors.white,
                      borderColor: const Color(0xFFE2E8F0),
                      iconBgColor: const Color(0xFFFEE2E2),
                      delay: 200,
                    ),
                    AdminStatCard(
                      label: _filter == 'All' ? 'Active Doctors' : 'Active Doctors Today',
                      value: '${activeDoctors.length}',
                      icon: Icons.medical_services_rounded,
                      color: const Color(0xFF2563EB),
                      bgColor: Colors.white,
                      borderColor: const Color(0xFFE2E8F0),
                      iconBgColor: const Color(0xFFDBEAFE),
                      delay: 300,
                    ),
                    AdminStatCard(
                      label: _filter == 'All' ? 'Completed Visits' : "Today's Completed Visits",
                      value: '$completed',
                      icon: Icons.check_circle_outline_rounded,
                      color: const Color(0xFF10B981),
                      bgColor: Colors.white,
                      borderColor: const Color(0xFFE2E8F0),
                      iconBgColor: const Color(0xFFD1FAE5),
                      delay: 400,
                    ),
                    AdminStatCard(
                      label: _filter == 'All' ? 'Total Appointments' : "Today's Appointments",
                      value: '$totalAppts',
                      icon: Icons.event_available_rounded,
                      color: const Color(0xFF3B82F6),
                      bgColor: Colors.white,
                      borderColor: const Color(0xFFE2E8F0),
                      iconBgColor: const Color(0xFFDBEAFE),
                      delay: 500,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}


class _QuickActionsGrid extends StatelessWidget {
  final VoidCallback? onApproveTap;
  final VoidCallback? onQueueTap;
  final VoidCallback? onRecordsTap;

  const _QuickActionsGrid({
    this.onApproveTap,
    this.onQueueTap,
    this.onRecordsTap,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: width > 1200 ? 3 : 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _ActionCard(
          title: 'Approve Request',
          icon: Icons.how_to_reg_rounded,
          color: const Color(0xFF8B5CF6), // Purple
          onTap: onApproveTap,
        ),
        _ActionCard(
          title: 'Manage Queue',
          icon: Icons.view_quilt_rounded,
          color: const Color(0xFFF59E0B), // Amber
          onTap: onQueueTap,
        ),
        _ActionCard(
          title: 'Patient Records',
          icon: Icons.folder_shared_rounded,
          color: const Color(0xFF10B981), // Emerald
          onTap: onRecordsTap,
        ),
        _ActionCard(
          title: 'Doctor Availability',
          icon: Icons.event_available_rounded,
          color: const Color(0xFF3B82F6), // Blue
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const DoctorAvailabilityManagementScreen(),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ActionCard extends StatefulWidget {
  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    this.onTap,
  });
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  State<_ActionCard> createState() => _ActionCardState();
}

class _ActionCardState extends State<_ActionCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
          boxShadow: [
            BoxShadow(
              color: widget.color,
              blurRadius: 0,
              offset: const Offset(-4, 0),
            ),
            if (_hover)
              BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 8))
            else
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(widget.icon, color: widget.color, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, color: _hover ? widget.color : AdminTheme.textSecondary, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Live Queue List with real-time data
class _LiveQueueList extends StatelessWidget {
  final VoidCallback onViewAll;
  const _LiveQueueList({required this.onViewAll});

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminProvider>(
      builder: (context, adminProvider, _) {
        return StreamBuilder<List<AppointmentModel>>(
          stream: adminProvider.liveQueueStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _buildQueueLoading();
            }

            if (snapshot.hasError) {
              return _buildQueueError();
            }

            final queueItems = snapshot.data ?? [];

            if (queueItems.isEmpty) {
              return _buildQueueEmpty();
            }

            // Show top 3 items
            final displayItems = queueItems.take(3).toList();

            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
              ),
              child: Column(
                children: [
                  ...displayItems.map((appointment) {
                    return _QueueItem(
                      appointment: appointment,
                      color: appointment.getStatusColor(),
                    );
                  }),
                  if (queueItems.length > 3)
                    TextButton(
                      onPressed: onViewAll,
                      child: Text('View All (${queueItems.length} patients)'),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQueueLoading() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildQueueError() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.red.withValues(alpha: 0.1)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              '⚠ Unable to Load Queue',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueEmpty() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blueGrey.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.people_outline_rounded, color: Colors.blueGrey, size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              '📋 No Active Patients',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 8),
            const Text(
              'There are currently no patients waiting in the queue.\nNew appointments will appear here automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueItem extends StatelessWidget {
  const _QueueItem({
    required this.appointment,
    required this.color,
  });
  final AppointmentModel appointment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminTheme.border),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // ── Queue Token ──────────────────────────────────────────────
              QueueTokenWidget.responsive(
                context: context,
                queueNumber: appointment.queueNumber,
                accentColor: color,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patientName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AdminTheme.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dr. ${appointment.doctorName} • ${appointment.appointmentDate}',
                      style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 13),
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
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, size: 8, color: color),
                        const SizedBox(width: 6),
                        Text(
                          appointment.status.toUpperCase(),
                          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    appointment.appointmentTime,
                    style: const TextStyle(color: AdminTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
          if (appointment.status.toLowerCase() == 'pending') ...[
            const SizedBox(height: 16),
            const Divider(color: AdminTheme.border, height: 1),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    if (appointment.appointmentId == null) return;
                    await context.read<AdminProvider>().rejectAppointment(appointment.appointmentId!);
                  },
                  icon: const Icon(Icons.close_rounded, size: 16, color: AdminTheme.danger),
                  label: const Text('Reject', style: TextStyle(color: AdminTheme.danger)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AdminTheme.danger.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminTheme.success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () async {
                    if (appointment.appointmentId == null) return;
                    final adminId = context.read<AppAuthProvider>().appUser?.uid ?? '';
                    await context.read<AdminProvider>().approveAppointment(appointment.appointmentId!, adminId);
                  },
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Approve'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OperationsInsights extends StatelessWidget {
  const _OperationsInsights();

  @override
  Widget build(BuildContext context) {
    return Consumer<AdminProvider>(
      builder: (context, adminProvider, _) {
        return StreamBuilder<Map<String, int>>(
          stream: adminProvider.weeklyAppointmentStats,
          builder: (context, snapshot) {
            final stats = snapshot.data ?? {
              'completed': 0,
              'pending': 0,
              'approved': 0,
              'cancelled': 0,
              'rejected': 0,
            };

            final total = stats.values.fold<int>(0, (acc, val) => acc + val);
            final completed = stats['completed'] ?? 0;
            final active = (stats['pending'] ?? 0) + (stats['approved'] ?? 0);
            final cancelled = (stats['cancelled'] ?? 0) + (stats['rejected'] ?? 0);

            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AdminTheme.largeRadius,
                border: Border.all(color: AdminTheme.border),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 15, offset: const Offset(0, 5)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hospital Activity Analytics', style: AdminTheme.title.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 32),
                  SizedBox(
                    height: 200,
                    child: total == 0 
                        ? Center(child: Text('No data for this week', style: AdminTheme.caption))
                        : PieChart(
                            PieChartData(
                              sectionsSpace: 2,
                              centerSpaceRadius: 40,
                              sections: [
                                PieChartSectionData(
                                  color: AdminTheme.success,
                                  value: completed.toDouble(),
                                  title: '${(completed / total * 100).toInt()}%',
                                  radius: 50,
                                  titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                PieChartSectionData(
                                  color: AdminTheme.primary,
                                  value: active.toDouble(),
                                  title: '${(active / total * 100).toInt()}%',
                                  radius: 50,
                                  titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                                PieChartSectionData(
                                  color: AdminTheme.danger,
                                  value: cancelled.toDouble(),
                                  title: '${(cancelled / total * 100).toInt()}%',
                                  radius: 50,
                                  titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ],
                            ),
                          ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                  ),
                  const SizedBox(height: 32),
                  _buildLegendItem('Completed', completed, AdminTheme.success),
                  const SizedBox(height: 12),
                  _buildLegendItem('Active Queue', active, AdminTheme.primary),
                  const SizedBox(height: 12),
                  _buildLegendItem('Cancelled/Rejected', cancelled, AdminTheme.danger),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AdminTheme.bgStart,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AdminTheme.secondary.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.insights_rounded, color: AdminTheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Total of $total appointments recorded this week.',
                            style: AdminTheme.body.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLegendItem(String label, int value, Color color) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: AdminTheme.body.copyWith(fontWeight: FontWeight.w500))),
        Text(value.toString(), style: AdminTheme.heading.copyWith(fontSize: 16)),
      ],
    );
  }
}

class _AdminProfileView extends StatefulWidget {
  const _AdminProfileView({
    super.key,
    required this.onLogout,
    required this.isWebLayout,
  });

  final VoidCallback onLogout;
  final bool isWebLayout;

  @override
  State<_AdminProfileView> createState() => _AdminProfileViewState();
}

class _AdminProfileViewState extends State<_AdminProfileView> {
  bool _isUploading = false;
  bool _isEditing = false;
  
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _departmentController = TextEditingController();
  final _designationController = TextEditingController();
  final _employeeIdController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _departmentController.dispose();
    _designationController.dispose();
    _employeeIdController.dispose();
    super.dispose();
  }

  void _populateForm(AppUser user) {
    if (!_isEditing) {
      _nameController.text = user.fullName;
      _emailController.text = user.email;
      _phoneController.text = user.mobileNumber ?? '';
      _departmentController.text = user.department ?? 'Hospital Management';
      _designationController.text = user.designation ?? 'Hospital Operations Head';
      _employeeIdController.text = user.employeeId ?? 'ADM-${DateTime.now().year}-${user.uid.substring(0, 3).toUpperCase()}';
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    
    final auth = context.read<AppAuthProvider>();
    final userId = auth.firebaseUser?.uid;
    if (userId == null) return;

    try {
      setState(() => _isUploading = true);

      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'mobileNumber': _phoneController.text.trim(),
        'department': _departmentController.text.trim(),
        'designation': _designationController.text.trim(),
        'employeeId': _employeeIdController.text.trim(),
      });

      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile Updated Successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed To Update Profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _updateProfileImage() async {
    await CloudinaryService().pickAndUploadProfileImage(
      context: context,
      onLoading: (isLoading) {
        if (mounted) {
          setState(() => _isUploading = isLoading);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final userId = auth.firebaseUser?.uid;
    
    if (userId == null) return const Center(child: CircularProgressIndicator());

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('Failed to load profile.'));
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        userData['uid'] = userId; // ensure uid is passed to AppUser
        final user = AppUser.fromMap(userData);
        
        // Populate form fields initially or when not editing
        _populateForm(user);

        final width = MediaQuery.sizeOf(context).width;
        final isLargeScreen = width > 900;

        return SingleChildScrollView(
          child: Stack(
            children: [
              Column(
                children: [
                  _AdminHeaderSection(adminName: user.fullName),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.isWebLayout ? 32 : 16,
                      vertical: 24,
                    ),
                    child: isLargeScreen
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 1,
                                child: _buildLeftColumn(context, user),
                              ),
                              const SizedBox(width: 32),
                              Expanded(
                                flex: 2,
                                child: _buildRightColumn(context),
                              ),
                            ],
                          )
                        : _buildMobileLayout(context, user),
                  ),
                ],
              ),
              if (_isUploading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black26,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        );
      }
    );
  }

  Widget _buildMobileLayout(BuildContext context, AppUser user) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProfileCard(user),
        const SizedBox(height: 32),
        _buildSectionTitle(context, 'Administrative Performance'),
        const SizedBox(height: 16),
        const _AdminStatsRow(),
        const SizedBox(height: 32),
        _buildSectionTitle(context, 'Hospital Activity Analytics'),
        const SizedBox(height: 16),
        const _HospitalActivityAnalytics(),
        const SizedBox(height: 40),
        _buildLogoutSection(),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildLeftColumn(BuildContext context, AppUser user) {
    return Column(
      children: [
        _buildProfileCard(user),
        const SizedBox(height: 24),
        _buildLogoutSection(),
      ],
    );
  }

  Widget _buildRightColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(context, 'Administrative Performance'),
        const SizedBox(height: 16),
        const _AdminStatsRow(),
        const SizedBox(height: 32),
        _buildSectionTitle(context, 'Hospital Activity Analytics'),
        const SizedBox(height: 16),
        const _HospitalActivityAnalytics(),
      ],
    );
  }

  Widget _buildProfileCard(AppUser user) {
    final imageUrl = user.profileImage;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AdminTheme.largeRadius,
        border: Border.all(color: AdminTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: AdminTheme.largeRadius,
        child: Column(
          children: [
            Container(
              height: 120,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -20,
                    top: -20,
                    child: Icon(Icons.local_hospital_rounded, size: 100, color: Colors.white.withValues(alpha: 0.1)),
                  ),
                ],
              ),
            ),
            Container(
              transform: Matrix4.translationValues(0, -50, 0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 56,
                            backgroundColor: AdminTheme.bgStart,
                            backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
                                ? NetworkImage(imageUrl) as ImageProvider<Object>
                                : null,
                            child: (imageUrl == null || imageUrl.isEmpty)
                                ? const Icon(Icons.person, size: 60, color: AdminTheme.primary)
                                : null,
                          ),
                        ).animate().scale(delay: 200.ms, duration: 400.ms, curve: Curves.easeOutBack),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _updateProfileImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AdminTheme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [BoxShadow(color: AdminTheme.primary.withValues(alpha: 0.3), blurRadius: 8)],
                              ),
                              child: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
                            ),
                          ).animate().scale(delay: 400.ms),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!_isEditing) ...[
                      Text(
                        user.fullName,
                        style: AdminTheme.heading.copyWith(fontSize: 24),
                      ),
                      Text(
                        user.designation ?? 'Hospital Operations Head',
                        style: AdminTheme.body.copyWith(color: AdminTheme.primary, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!_isEditing)
                          ElevatedButton.icon(
                            onPressed: () => setState(() => _isEditing = true),
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            label: const Text('Edit Profile'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AdminTheme.btnPrimary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          )
                        else ...[
                          TextButton(
                            onPressed: () {
                              setState(() => _isEditing = false);
                              _populateForm(user);
                            },
                            style: TextButton.styleFrom(
                              backgroundColor: AdminTheme.btnSecondary,
                              foregroundColor: AdminTheme.btnPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _saveChanges,
                            icon: const Icon(Icons.save_rounded, size: 18),
                            label: const Text('Save Changes'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AdminTheme.btnPrimary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ]
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: AdminTheme.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _buildInfoCard(user),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(AppUser user) {
    if (_isEditing) {
      return Column(
        children: [
          _buildEditableField('Full Name', Icons.person_rounded, _nameController, 
              validator: (v) => v == null || v.isEmpty ? 'Name cannot be empty' : null),
          _buildEditableField('Employee ID', Icons.badge_rounded, _employeeIdController),
          _buildEditableField('Email Address', Icons.alternate_email_rounded, _emailController,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Email cannot be empty';
                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v)) return 'Enter a valid email';
                return null;
              }),
          _buildEditableField('Phone Number', Icons.phone_android_rounded, _phoneController,
              validator: (v) {
                if (v == null || v.isEmpty) return 'Phone number cannot be empty';
                if (v.length < 10) return 'Enter a valid phone number';
                return null;
              }),
          _buildEditableField('Department', Icons.domain_rounded, _departmentController),
          _buildEditableField('Designation', Icons.work_rounded, _designationController),
          _ProfileItem(
            icon: Icons.security_rounded,
            title: 'Role (Read-only)',
            val: user.role.toUpperCase(),
          ),
          _ProfileItem(
            icon: Icons.calendar_today_rounded,
            title: 'Account Created Date',
            val: '${user.createdAt.day} ${_getMonthName(user.createdAt.month)} ${user.createdAt.year}',
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ProfileItem(
            icon: Icons.badge_rounded,
            title: 'Employee ID',
            val: user.employeeId ?? 'ADM-${DateTime.now().year}-${user.uid.substring(0, 3).toUpperCase()}',
          ),
          _ProfileItem(
            icon: Icons.alternate_email_rounded,
            title: 'Email Address',
            val: user.email,
          ),
          _ProfileItem(
            icon: Icons.phone_android_rounded,
            title: 'Phone Number',
            val: user.mobileNumber ?? '+91 98765 43210',
          ),
          _ProfileItem(
            icon: Icons.domain_rounded,
            title: 'Department',
            val: user.department ?? 'Hospital Management',
          ),
          _ProfileItem(
            icon: Icons.calendar_today_rounded,
            title: 'Joining Date',
            val: '${user.createdAt.day} ${_getMonthName(user.createdAt.month)} ${user.createdAt.year}',
          ),
        ],
      ),
    );
  }

  Widget _buildEditableField(String label, IconData icon, TextEditingController controller, {String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AdminTheme.primary),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  Widget _buildLogoutSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.red.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        onTap: widget.onLogout,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.red,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.logout_rounded, color: Colors.white),
        ),
        title: const Text(
          'Logout Session',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
        ),
        subtitle: const Text('Sign out of your administrative portal'),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: Colors.red,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
    );
  }
}

class _AdminStatsRow extends StatelessWidget {
  const _AdminStatsRow();
  
  @override
  Widget build(BuildContext context) {
    debugPrint('--- REAL-TIME FIRESTORE QUERIES INIT ---');
    debugPrint('Collections: appointments, users');
    debugPrint('Fields used: role, subRole, isActive');
    
    return Row(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('appointments').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final count = snapshot.data!.docs.length;
                debugPrint('Appointments Count: $count');
                return _MiniStatCard(
                  label: 'Total Appointments',
                  val: count.toString(),
                  color: const Color(0xFF10B981),
                  bgColor: const Color(0xFFECFDF5),
                );
              }
              return const _MiniStatCard(
                label: 'Total Appointments',
                val: '...',
                color: Color(0xFF10B981),
                bgColor: Color(0xFFECFDF5),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users')
                .where('role', isEqualTo: 'patient')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final count = snapshot.data!.docs.length;
                debugPrint('Patients Count: $count');
                return _MiniStatCard(
                  label: 'Total Patients',
                  val: count.toString(),
                  color: const Color(0xFF10B981),
                  bgColor: const Color(0xFFECFDF5),
                );
              }
              return const _MiniStatCard(
                label: 'Total Patients',
                val: '...',
                color: Color(0xFF10B981),
                bgColor: Color(0xFFECFDF5),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users')
                .where('subRole', whereIn: ['Senior Doctor', 'Junior Doctor'])
                .where('isActive', isEqualTo: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final count = snapshot.data!.docs.length;
                debugPrint('Doctors Count: $count');
                return _MiniStatCard(
                  label: 'Active Doctors',
                  val: count.toString(),
                  color: const Color(0xFF10B981),
                  bgColor: const Color(0xFFECFDF5),
                );
              }
              if (snapshot.hasError) {
                debugPrint('Doctors query error: ${snapshot.error}');
              }
              return const _MiniStatCard(
                label: 'Active Doctors',
                val: '...',
                color: Color(0xFF10B981),
                bgColor: Color(0xFFECFDF5),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.val,
    required this.color,
    this.bgColor = Colors.white,
  });
  final String label, val;
  final Color color, bgColor;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            val,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              color: AdminTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HospitalActivityAnalytics extends StatelessWidget {
  const _HospitalActivityAnalytics();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('appointments').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Error loading analytics');
            }

            int today = 0;
            int pending = 0;
            int approved = 0;
            int completed = 0;
            
            final now = DateTime.now();
            final todayStart = DateTime(now.year, now.month, now.day);
            final todayEnd = todayStart.add(const Duration(days: 1));

            List<int> hourlyCounts = List.filled(24, 0);

            if (snapshot.hasData) {
              final docs = snapshot.data!.docs;
              
              for (var doc in docs) {
                final data = doc.data() as Map<String, dynamic>;
                
                final status = data['status']?.toString().toLowerCase() ?? '';
                if (status == 'pending') pending++;
                if (status == 'approved') approved++;
                if (status == 'completed') completed++;
                
                final createdAtRaw = data['createdAt'];
                if (createdAtRaw != null && createdAtRaw is Timestamp) {
                  final dt = createdAtRaw.toDate();
                  if (dt.isAfter(todayStart) && dt.isBefore(todayEnd)) {
                    today++;
                    hourlyCounts[dt.hour]++;
                  }
                }
              }
            }

            double maxY = hourlyCounts.reduce((a, b) => a > b ? a : b).toDouble();
            if (maxY < 5) maxY = 5;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _MiniStatCard(label: 'Appointments Today', val: today.toString(), color: const Color(0xFF3B82F6))),
                    const SizedBox(width: 12),
                    Expanded(child: _MiniStatCard(label: 'Pending Appointments', val: pending.toString(), color: const Color(0xFF8B5CF6))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _MiniStatCard(label: 'Approved Appointments', val: approved.toString(), color: const Color(0xFF06B6D4))),
                    const SizedBox(width: 12),
                    Expanded(child: _MiniStatCard(label: 'Completed Visits', val: completed.toString(), color: const Color(0xFF10B981))),
                  ],
                ),
                const SizedBox(height: 32),
                
                const Text('Patient Activity (Last 24 Hours)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                
                Container(
                  height: 300,
                  padding: const EdgeInsets.only(right: 16, top: 24, bottom: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: true,
                        horizontalInterval: 1,
                        verticalInterval: 4,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Colors.grey.withValues(alpha: 0.2),
                            strokeWidth: 1,
                          );
                        },
                        getDrawingVerticalLine: (value) {
                          return FlLine(
                            color: Colors.grey.withValues(alpha: 0.2),
                            strokeWidth: 1,
                          );
                        },
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            interval: 4,
                            getTitlesWidget: (value, meta) {
                              if (value % 4 != 0) return const SizedBox.shrink();
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text('${value.toInt().toString().padLeft(2, '0')}:00', style: const TextStyle(color: Colors.grey, fontSize: 10)),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: maxY > 10 ? (maxY / 5).ceilToDouble() : 1,
                            reservedSize: 42,
                            getTitlesWidget: (value, meta) {
                              if (value != value.toInt()) return const SizedBox.shrink();
                              return Text(value.toInt().toString(), style: const TextStyle(color: Colors.grey, fontSize: 12));
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: 23,
                      minY: 0,
                      maxY: maxY + 1,
                      lineBarsData: [
                        LineChartBarData(
                          spots: List.generate(24, (index) => FlSpot(index.toDouble(), hourlyCounts[index].toDouble())),
                          isCurved: true,
                          color: const Color(0xFF3B82F6),
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ProfileItem extends StatelessWidget {
  const _ProfileItem({
    required this.icon,
    required this.title,
    required this.val,
  });
  final IconData icon;
  final String title, val;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AdminTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AdminTheme.primary, size: 20),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              Text(
                val,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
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
        gradient: AdminTheme.gradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(icon, color: Colors.white),
    );
  }
}