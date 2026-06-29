import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/screens/dashboard/ai_chatbot_screen.dart';
import 'package:aarogyam/screens/dashboard/book_appointment_screen.dart';
import 'package:aarogyam/screens/dashboard/medical_reports_screen.dart';
import 'package:aarogyam/screens/dashboard/patient_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:aarogyam/screens/dashboard/patient_follow_up_history_screen.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/screens/dashboard/prescription_records_screen.dart';
import 'package:aarogyam/screens/dashboard/diet_plan_screen.dart';
import 'package:aarogyam/screens/dashboard/health_analytics_screen.dart';
import 'package:aarogyam/screens/dashboard/medical_history_screen.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/providers/appointment_provider.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aarogyam/services/user_service.dart';
import 'package:aarogyam/theme/patient_theme.dart';
import 'package:aarogyam/widgets/queue_token_widget.dart';

// Responsive Helpers
class ResponsiveLayout {
  static bool isMobile(BuildContext context) => MediaQuery.of(context).size.width < 600;
  static bool isTablet(BuildContext context) => 
      MediaQuery.of(context).size.width >= 600 && MediaQuery.of(context).size.width < 1024;
  static bool isDesktop(BuildContext context) => MediaQuery.of(context).size.width >= 1024;
}

// SaaS Colors (Moved to patient_theme.dart)

class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}

class _PatientDashboardState extends State<PatientDashboard> {
  int _tab = 0;

  bool _isSidebarExpanded = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AppAuthProvider>();
      final user = authProvider.appUser;
      if (user != null && user.role == 'patient' && user.patientId == null) {
        UserService().assignMissingPatientId(user.uid).then((_) {
          authProvider.refreshUser();
        });
      }
    });
  }

  void _onTabChanged(int index) {
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final currentPatientId = FirebaseAuth.instance.currentUser!.uid;
    final List<Widget> screens = [
      _PatientHomeView(onNavigate: _onTabChanged),
      const BookAppointmentScreen(),
      MedicalReportsScreen(patientId: currentPatientId, isDoctorView: false),
      const AIChatbotScreen(),
      PatientProfileScreen(patientId: currentPatientId),
    ];

    return Scaffold(
      backgroundColor: PatientTheme.pageBg,
      drawer: ResponsiveLayout.isMobile(context) ? Drawer(child: _buildSidebar(isDrawer: true)) : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 1024) {
            return Row(
              children: [
                _buildSidebar(),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: screens[_tab],
                  ),
                ),
              ],
            );
          } else if (constraints.maxWidth >= 600) {
            return Row(
              children: [
                _buildNavigationRail(),
                Container(width: 1, color: PatientTheme.cardBorder),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: screens[_tab],
                  ),
                ),
              ],
            );
          } else {
            return Stack(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: screens[_tab],
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 16,
                  child: Builder(
                    builder: (ctx) => Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Scaffold.of(ctx).openDrawer(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: PatientTheme.cardBg,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4),
                            ],
                          ),
                          child: const Icon(Icons.menu, color: PatientTheme.primaryTealStart),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildNavigationRail() {
    return Container(
      decoration: const BoxDecoration(gradient: PatientTheme.sidebarGradient),
      child: NavigationRail(
        selectedIndex: _tab,
        onDestinationSelected: _onTabChanged,
        labelType: NavigationRailLabelType.all,
        backgroundColor: Colors.transparent,
        unselectedIconTheme: const IconThemeData(color: Colors.white54),
        unselectedLabelTextStyle: const TextStyle(color: Colors.white54),
        selectedIconTheme: const IconThemeData(color: PatientTheme.primaryTealStart),
        selectedLabelTextStyle: const TextStyle(color: PatientTheme.primaryTealStart, fontWeight: FontWeight.bold),
        indicatorColor: Colors.white10,
        destinations: const [
          NavigationRailDestination(icon: Icon(Icons.home_filled), label: Text('Home')),
          NavigationRailDestination(icon: Icon(Icons.event_note_rounded), label: Text('Appointments')),
          NavigationRailDestination(icon: Icon(Icons.folder_shared_rounded), label: Text('Reports')),
          NavigationRailDestination(icon: Icon(Icons.smart_toy_rounded), label: Text('AI Chat')),
          NavigationRailDestination(icon: Icon(Icons.account_box_rounded), label: Text('Profile')),
        ],
      ),
    );
  }

  Widget _buildSidebar({bool isDrawer = false}) {
    final user = context.watch<AppAuthProvider>().appUser;
    final width = isDrawer ? 280.0 : (_isSidebarExpanded ? 260.0 : 90.0);
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: width,
      decoration: const BoxDecoration(
        gradient: PatientTheme.sidebarGradient,
      ),
      child: Column(
        children: [
          const SizedBox(height: 40),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: _isSidebarExpanded || isDrawer ? 24 : 12),
            child: Row(
              mainAxisAlignment: (_isSidebarExpanded || isDrawer) ? MainAxisAlignment.spaceBetween : MainAxisAlignment.center,
              children: [
                if (_isSidebarExpanded || isDrawer) ...[
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: PatientTheme.primaryTealStart,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.health_and_safety, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Aarogyam', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                          Text('Health Dashboard', style: TextStyle(fontSize: 12, color: Colors.white70)),
                        ],
                      ),
                    ],
                  ),
                ],
                if (!isDrawer)
                  IconButton(
                    icon: Icon(_isSidebarExpanded ? Icons.menu_open : Icons.menu, color: Colors.white70),
                    onPressed: () => setState(() => _isSidebarExpanded = !_isSidebarExpanded),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 40),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _sidebarItem(0, Icons.home_filled, 'Home', isDrawer),
                _sidebarItem(1, Icons.event_note_rounded, 'Appointments', isDrawer),
                _sidebarItem(2, Icons.folder_shared_rounded, 'Reports', isDrawer),
                _sidebarItem(3, Icons.smart_toy_rounded, 'AI Chat', isDrawer),
                _sidebarItem(4, Icons.account_box_rounded, 'Profile', isDrawer),
              ],
            ),
          ),
          if (_isSidebarExpanded || isDrawer) _buildSidebarProfileHelp(user, isDrawer),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _sidebarItem(int index, IconData icon, String title, bool isDrawer) {
    final isSelected = _tab == index;
    final showTitle = _isSidebarExpanded || isDrawer;
    
    bool isHovered = false;
    return StatefulBuilder(
      builder: (context, setState) {
        return MouseRegion(
          onEnter: (_) => setState(() => isHovered = true),
          onExit: (_) => setState(() => isHovered = false),
          child: InkWell(
            onTap: () {
              _onTabChanged(index);
              if (isDrawer && ResponsiveLayout.isMobile(context)) {
                Navigator.of(context).pop(); // Close drawer on selection
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(horizontal: showTitle ? 16 : 0, vertical: 14),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF14B8A6) : (isHovered ? const Color.fromRGBO(20, 184, 166, 0.12) : Colors.transparent),
                borderRadius: BorderRadius.circular(12),
                boxShadow: isHovered && !isSelected ? [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4, offset: const Offset(0, 2))
                ] : null,
              ),
              child: Row(
                mainAxisAlignment: showTitle ? MainAxisAlignment.start : MainAxisAlignment.center,
                children: [
                  Icon(icon, color: isSelected || isHovered ? Colors.white : const Color(0xFFCBD5E1), size: 22),
                  if (showTitle) ...[
                    const SizedBox(width: 16),
                    Text(
                      title,
                      style: TextStyle(
                        color: isSelected || isHovered ? Colors.white : const Color(0xFFCBD5E1),
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                  ]
                ],
              ),
            ),
          ),
        );
      }
    );
  }

  Widget _buildSidebarProfileHelp(dynamic user, bool isDrawer) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Need Help?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      const Text('Chat with AI', style: TextStyle(color: Colors.white54, fontSize: 12)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          _onTabChanged(3);
                          if (isDrawer && ResponsiveLayout.isMobile(context)) {
                            Navigator.of(context).pop();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PatientTheme.aiAssistant,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size(double.infinity, 36),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Ask AI'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: PatientTheme.primaryTealStart.withValues(alpha: 0.2),
                child: const Icon(Icons.person, color: PatientTheme.primaryTealStart),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.fullName ?? 'Patient',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      user?.patientId ?? 'ID: Pending',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PatientHomeView extends StatelessWidget {
  final Function(int) onNavigate;
  
  const _PatientHomeView({required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _buildSubtleBackgroundPattern(),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPremiumHeader(context),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInsightsSection(context),
                        const SizedBox(height: 32),
                        _buildUpcomingFollowUp(context),
                        _buildActiveAppointmentCard(context),
                        const SizedBox(height: 32),
                        const Text(
                          'Quick Actions',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PatientTheme.textPrimary),
                        ),
                        const SizedBox(height: 16),
                        _buildQuickActionsGrid(context),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubtleBackgroundPattern() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          children: [
            // Top Right Corner - Medical Cross
            Positioned(
              top: 150,
              right: -40,
              child: Icon(Icons.add_rounded, size: 250, color: PatientTheme.primaryTealStart.withValues(alpha: 0.02)),
            ),
            // Bottom Left Corner - Monitor Heart
            Positioned(
              bottom: 50,
              left: -50,
              child: Icon(Icons.monitor_heart_rounded, size: 200, color: PatientTheme.primaryTealStart.withValues(alpha: 0.02)),
            ),
            // Middle Right - Circle
            Positioned(
              top: 450,
              right: 100,
              child: Icon(Icons.trip_origin, size: 100, color: PatientTheme.primaryTealStart.withValues(alpha: 0.015)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumHeader(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    final name = user?.fullName ?? 'Patient';
    final isMobile = ResponsiveLayout.isMobile(context);

    Widget headerContent = Stack(
      children: [
        // Background Medical Decorations
        Positioned(
          right: -20,
          top: -20,
          child: Icon(Icons.favorite_rounded, size: 150, color: Colors.white.withValues(alpha: 0.05)),
        ),
        Positioned(
          right: 80,
          bottom: -30,
          child: Icon(Icons.monitor_heart_rounded, size: 100, color: Colors.white.withValues(alpha: 0.08)),
        ),
        Positioned(
          left: 100,
          top: 20,
          child: Icon(Icons.add_rounded, size: 40, color: Colors.white.withValues(alpha: 0.1)),
        ),
        // Content
        Padding(
          padding: isMobile ? const EdgeInsets.all(24) : const EdgeInsets.all(32),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white30, width: 2),
                ),
                child: const CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.person, color: Colors.white, size: 36),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Welcome Back,', style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color.fromRGBO(255, 255, 255, 0.18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'ID: ${user?.patientId ?? "Pending"}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (isMobile) {
      return Container(
        padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
        decoration: const BoxDecoration(
          gradient: PatientTheme.primaryGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        child: headerContent,
      );
    } else {
      return SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: PatientTheme.primaryGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: PatientTheme.primaryTealStart.withValues(alpha: 0.2),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: headerContent,
          ),
        ),
      );
    }
  }

    Widget _buildInsightsSection(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    if (user == null) return const SizedBox.shrink();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Health Insights',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PatientTheme.textPrimary),
        ),
        const SizedBox(height: 16),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 280,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            mainAxisExtent: 100,
          ),
          children: [
            // Appointments Card
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('appointments').where('patientId', isEqualTo: user.uid).snapshots(),
              builder: (context, snapshot) {
                int total = 0;
                int upcoming = 0;
                if (snapshot.hasData) {
                  total = snapshot.data!.docs.length;
                  final todayStr = DateTime.now().toIso8601String().split('T')[0];
                  for (var doc in snapshot.data!.docs) {
                     final data = doc.data() as Map<String, dynamic>;
                     final status = data['status']?.toString().toLowerCase() ?? '';
                     final date = data['appointmentDate']?.toString() ?? '';
                     if (status != 'cancelled' && date.compareTo(todayStr) >= 0) {
                       upcoming++;
                     }
                  }
                }
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MedicalHistoryScreen()),
                      );
                    },
                    child: _InsightCard(
                      title: 'Appointments',
                      value: upcoming > 0 ? '$upcoming Upcoming' : '$total Total',
                      icon: Icons.event_note_rounded,
                      accentColor: const Color(0xFF14B8A6),
                      bgColor: const Color(0xFFF0FDFA),
                      iconBgColor: const Color(0xFFCCFBF1),
                      borderColor: const Color(0xFF99F6E4),
                    ),
                  ),
                );
              },
            ),
            
            // Diet Plans Card
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('diet_wellness_plans').where('patientId', isEqualTo: user.uid).snapshots(),
              builder: (context, snapshot) {
                int active = 0;
                if (snapshot.hasData) {
                  final now = DateTime.now();
                  for (var doc in snapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final endDate = (data['endDate'] as Timestamp?)?.toDate();
                    if (endDate != null && endDate.isAfter(now.subtract(const Duration(days: 1)))) {
                      active++;
                    }
                  }
                }
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => DietPlanScreen(patientId: user.uid)),
                      );
                    },
                    child: _InsightCard(
                      title: 'Diet Plans',
                      value: '$active Active',
                      icon: Icons.restaurant_menu_rounded,
                      accentColor: const Color(0xFF3B82F6),
                      bgColor: const Color(0xFFEFF6FF),
                      iconBgColor: const Color(0xFFDBEAFE),
                      borderColor: const Color(0xFFBFDBFE),
                    ),
                  ),
                );
              },
            ),
            
            // Health Graphs Card
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('health_graphs').where('patientId', isEqualTo: user.uid).snapshots(),
              builder: (context, snapshot) {
                int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => HealthAnalyticsScreen(patientId: user.uid)),
                      );
                    },
                    child: _InsightCard(
                      title: 'Health Graphs',
                      value: '$count Graphs',
                      icon: Icons.show_chart_rounded,
                      accentColor: const Color(0xFFF59E0B),
                      bgColor: const Color(0xFFFFFBEB),
                      iconBgColor: const Color(0xFFFEF3C7),
                      borderColor: const Color(0xFFFDE68A),
                    ),
                  ),
                );
              },
            ),
            
            // Follow-up Appointments Card
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('follow_ups').where('patientId', isEqualTo: user.uid).where('status', isEqualTo: 'scheduled').snapshots(),
              builder: (context, snapshot) {
                int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PatientFollowUpHistoryScreen()),
                      );
                    },
                    child: _InsightCard(
                      title: 'Follow-ups',
                      value: count > 0 ? '$count Scheduled' : 'No Follow-up',
                      icon: Icons.event_repeat_rounded,
                      accentColor: const Color(0xFFF97316),
                      bgColor: const Color(0xFFFFF7ED),
                      iconBgColor: const Color(0xFFFED7AA),
                      borderColor: const Color(0xFFFDBA74),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUpcomingFollowUp(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    if (user == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('follow_ups')
          .where('patientId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'scheduled')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
        
        final doc = snapshot.data!.docs.first;
        final data = doc.data() as Map<String, dynamic>;

        return Container(
          margin: const EdgeInsets.only(bottom: 32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF2563EB)]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                child: const Icon(Icons.event_repeat_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('📅 Upcoming Follow-up Appointment', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Doctor: Dr. ${data['doctorName']}', style: const TextStyle(color: Colors.white, fontSize: 14)),
                    Text('Date: ${data['date'].toString().split('T')[0]}  |  Time: ${data['time']}', style: const TextStyle(color: Colors.white, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('Reason: ${data['reason']}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActiveAppointmentCard(BuildContext context) {
    final user = context.watch<AppAuthProvider>().firebaseUser;
    if (user == null) return const SizedBox.shrink();

    final currentPatientId = FirebaseAuth.instance.currentUser!.uid;

    return StreamBuilder<AppointmentModel?>(
      stream: context.watch<AppointmentProvider>().getLatestUpcomingStream(currentPatientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return const Center(child: Text('Error loading appointment.', style: TextStyle(color: PatientTheme.textSecondary)));
        }
        
        final appointment = snapshot.data;
        if (appointment == null) {
          return _buildEmptyAppointmentCard();
        }

        if (appointment.status.toLowerCase() == 'in_consultation') {
          return _buildConsultationInProgress(context, appointment);
        }

        return _buildUpcomingAppointment(context, appointment);
      },
    );
  }

  Widget _buildEmptyAppointmentCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Current Appointment',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PatientTheme.textPrimary),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E7EB)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 18,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Subtle corner pattern specifically for the empty card
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(Icons.add_rounded, size: 100, color: const Color(0xFF64748B).withValues(alpha: 0.03)),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: Icon(Icons.circle_outlined, size: 60, color: const Color(0xFF64748B).withValues(alpha: 0.02)),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEFF6FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.event_busy_rounded, size: 40, color: PatientTheme.info),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'No Active Appointment',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'You currently have no active appointments. Book one to consult a doctor.',
                      style: TextStyle(fontSize: 14, color: Color(0xFF64748B)),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildConsultationInProgress(BuildContext context, AppointmentModel appointment) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Consultation In Progress',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PatientTheme.warning),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFF59E0B), Color(0xFFD97706)]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: PatientTheme.warning.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 36),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dr. ${appointment.doctorName}',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Row(
                      children: [
                        Icon(Icons.sync_rounded, color: Colors.white70, size: 16),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Consultation is live',
                            style: TextStyle(color: Colors.white70, fontSize: 14),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'IN PROGRESS',
                  style: TextStyle(color: PatientTheme.warning, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildUpcomingAppointment(BuildContext context, AppointmentModel appointment) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upcoming Appointment',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE6EDF3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 18,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  QueueTokenWidget.responsive(
                    context: context,
                    queueNumber: appointment.queueNumber,
                    accentColor: PatientTheme.primaryTealStart,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Dr. ${appointment.doctorName}',
                          style: const TextStyle(color: Color(0xFF1E293B), fontSize: 18, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (appointment.doctorRole != null)
                          Text(
                            appointment.doctorRole!,
                            style: const TextStyle(color: PatientTheme.primaryTealStart, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        if (appointment.specialization != null)
                          Text(
                            appointment.specialization!,
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded, color: Color(0xFF64748B), size: 14),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                appointment.appointmentDate,
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Icon(Icons.access_time_rounded, color: Color(0xFF64748B), size: 14),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                appointment.appointmentTime,
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (appointment.symptoms.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Reason: ${appointment.symptoms}',
                            style: const TextStyle(color: Colors.black87, fontSize: 12, fontStyle: FontStyle.italic),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: appointment.getStatusColor().withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      appointment.status,
                      style: TextStyle(color: appointment.getStatusColor(), fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                ],
              ),
              if (appointment.status.toLowerCase() == 'pending') ...[
                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => _showCancelDialog(context, appointment),
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Cancel Appointment'),
                    style: TextButton.styleFrom(
                      foregroundColor: PatientTheme.reports,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _showCancelDialog(BuildContext context, AppointmentModel appointment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Appointment'),
        content: const Text('Are you sure you want to cancel this appointment?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('No')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: PatientTheme.reports),
            onPressed: () async {
              try {
                await context.read<AppointmentProvider>().cancelAppointment(appointment);
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsGrid(BuildContext context) {
    final currentPatientId = FirebaseAuth.instance.currentUser!.uid;
    
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 350,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        mainAxisExtent: 110,
      ),
      children: [
        _HoverActionCard(
          title: 'Book Appointment',
          description: 'Schedule a new visit',
          icon: Icons.calendar_today_rounded,
          gradientStart: const Color(0xFFF0FDFA),
          accentColor: const Color(0xFF14B8A6),
          iconBgColor: const Color(0xFFCCFBF1),
          onTap: () => onNavigate(1),
        ),
        _HoverActionCard(
          title: 'Medical Reports',
          description: 'View lab results',
          icon: Icons.assignment_rounded,
          gradientStart: const Color(0xFFEFF6FF),
          accentColor: const Color(0xFF3B82F6),
          iconBgColor: const Color(0xFFDBEAFE),
          onTap: () => onNavigate(2),
        ),
        _HoverActionCard(
          title: 'AI Chatbot',
          description: 'Symptom checker',
          icon: Icons.smart_toy_rounded,
          gradientStart: const Color(0xFFF5F3FF),
          accentColor: const Color(0xFF8B5CF6),
          iconBgColor: const Color(0xFFE9D5FF),
          onTap: () => onNavigate(3),
        ),
        _HoverActionCard(
          title: 'Patient Profile',
          description: 'Update your details',
          icon: Icons.person_rounded,
          gradientStart: const Color(0xFFF0FDF4),
          accentColor: const Color(0xFF10B981),
          iconBgColor: const Color(0xFFD1FAE5),
          onTap: () => onNavigate(4),
        ),
        _HoverActionCard(
          title: 'Prescriptions',
          description: 'Digital records',
          icon: Icons.medication_rounded,
          gradientStart: const Color(0xFFFFF7ED),
          accentColor: const Color(0xFFF97316),
          iconBgColor: const Color(0xFFFED7AA),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrescriptionRecordsScreen(patientId: currentPatientId))),
        ),
        _HoverActionCard(
          title: 'Diet Plan',
          description: 'Personalized nutrition guidance',
          icon: Icons.restaurant_rounded,
          gradientStart: const Color(0xFFF0FDF4),
          accentColor: const Color(0xFF22C55E),
          iconBgColor: const Color(0xFFDCFCE7),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DietPlanScreen(patientId: currentPatientId))),
        ),
        _HoverActionCard(
          title: 'Health Graph',
          description: 'Health analytics & trends',
          icon: Icons.monitor_heart_rounded,
          gradientStart: const Color(0xFFECFEFF),
          accentColor: const Color(0xFF0891B2),
          iconBgColor: const Color(0xFFCFFAFE),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HealthAnalyticsScreen(patientId: currentPatientId))),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final Color bgColor;
  final Color iconBgColor;
  final Color borderColor;

  const _InsightCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.bgColor,
    required this.iconBgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 18,
            spreadRadius: 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: accentColor, width: 4)),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B))), // Darker title
                    const SizedBox(height: 4),
                    Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF111827)), overflow: TextOverflow.ellipsis), // Bold value and numbers color
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HoverActionCard extends StatefulWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color gradientStart;
  final Color accentColor;
  final Color iconBgColor;
  final VoidCallback onTap;

  const _HoverActionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.gradientStart,
    required this.accentColor,
    required this.iconBgColor,
    required this.onTap,
  });

  @override
  State<_HoverActionCard> createState() => _HoverActionCardState();
}

class _HoverActionCardState extends State<_HoverActionCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.sizeOf(context).width > 800;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: (_isHovered && isDesktop) ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [widget.gradientStart, Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: (_isHovered && isDesktop) ? widget.accentColor : const Color(0xFFE2E8F0), width: 1),
            boxShadow: [
              BoxShadow(
                color: widget.accentColor,
                blurRadius: 0,
                offset: const Offset(-4, 0),
              ),
              if (_isHovered && isDesktop)
                BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 22, offset: const Offset(0, 8))
              else
                BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 16, offset: const Offset(0, 4)),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned(
                    right: -15,
                    bottom: -15,
                    child: Icon(
                      Icons.water_drop_outlined,
                      size: 80,
                      color: widget.accentColor.withValues(alpha: 0.05),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: widget.iconBgColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(widget.icon, color: widget.accentColor, size: 28),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                widget.title,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Color(0xFF1E293B)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.description,
                                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: (_isHovered && isDesktop) ? widget.accentColor : const Color(0xFF94A3B8),
                          size: 16,
                        ),
                      ],
                    ),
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
