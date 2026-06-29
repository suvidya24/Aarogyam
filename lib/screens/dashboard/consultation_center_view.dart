import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/screens/dashboard/patient_medical_record_screen.dart';
import 'package:aarogyam/utils/admin_theme.dart';
import 'package:aarogyam/widgets/admin_stat_card.dart';
import 'package:aarogyam/widgets/queue_token_widget.dart';
import 'package:aarogyam/widgets/skeleton.dart';

// ---------------------------------------------------------------------------
// Tab badge helper
// ---------------------------------------------------------------------------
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

// ---------------------------------------------------------------------------
// Main widget
// ---------------------------------------------------------------------------
class ConsultationCenterView extends StatefulWidget {
  const ConsultationCenterView({super.key});

  @override
  State<ConsultationCenterView> createState() => _ConsultationCenterViewState();
}

class _ConsultationCenterViewState extends State<ConsultationCenterView> {
  AppointmentModel? _selectedAppointment;
  String _searchQuery = '';

  Stream<List<AppointmentModel>>? _appointmentsStream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appointmentsStream == null) {
      final doctorId = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';
      _appointmentsStream = context.read<AppointmentProvider>().getDoctorAppointmentsStream(doctorId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final bool isDesktop = (width >= 1100) == true;
    final doctorName = context.read<AppAuthProvider>().appUser?.fullName ?? 'Doctor';

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: AdminTheme.bgStart,
        // ── ROOT STACK: Layer 0 = normal Queue UI,  Layer 1 = full-screen overlay ──
        body: Stack(
          children: [
            // ── Layer 0: Normal Queue + Split-Screen Layout ──────────────────────
            Column(
              children: [
                _buildHeader(context, doctorName),
                Expanded(
                  child: StreamBuilder<List<AppointmentModel>>(
                    stream: _appointmentsStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: _buildStatsGrid(
                                width: width,
                                today: 0, pending: 0, approved: 0, completed: 0, cancelled: 0, rejected: 0,
                                isLoading: true,
                              ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(24.0),
                                child: Column(
                                  children: const [
                                    SkeletonListTile(),
                                    SkeletonListTile(),
                                    SkeletonListTile(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Text('Error: ${snapshot.error}',
                              style: const TextStyle(color: AdminTheme.danger)),
                        );
                      }

                      final allAppointments = snapshot.data ?? [];
                      final todayStr = _getTodayDateString();
                      final todayCount =
                          allAppointments.where((a) => a.appointmentDate == todayStr).length;
                      final pending =
                          allAppointments.where((a) => a.status.toLowerCase() == 'pending').toList();
                      final approved =
                          allAppointments.where((a) => a.status.toLowerCase() == 'approved').toList();
                      final completed =
                          allAppointments.where((a) => a.status.toLowerCase() == 'completed').toList();
                      final cancelled =
                          allAppointments.where((a) => a.status.toLowerCase() == 'cancelled').toList();
                      final rejected =
                          allAppointments.where((a) => a.status.toLowerCase() == 'rejected').toList();

                      return Column(
                        children: [
                          // Statistics Cards
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: _buildStatsGrid(
                              width: width,
                              today: todayCount,
                              pending: pending.length,
                              approved: approved.length,
                              completed: completed.length,
                              cancelled: cancelled.length,
                              rejected: rejected.length,
                            ),
                          ),
                          Expanded(
                            child: isDesktop
                                ? _buildDesktopLayout(
                                    pending, approved, completed, cancelled, rejected)
                                : _buildMobileLayout(
                                    pending, approved, completed, cancelled, rejected),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),

          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────────────────
  // Helpers
  // ──────────────────────────────────────────────────────────────────────────

  String _getTodayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, String doctorName) {
    final user = context.watch<AppAuthProvider>().appUser;
    final status = user?.dynamicAvailabilityStatus ?? 'Offline';
    Color statusColor = Colors.red;
    if (status == 'Available') statusColor = Colors.green;
    if (status == 'Booking Closed') statusColor = Colors.orange;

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
            child: const Icon(Icons.medical_services_rounded, color: AdminTheme.primary, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appointment Queue', style: AdminTheme.heading.copyWith(fontSize: 24)),
                const SizedBox(height: 4),
                Text(
                  'Manage patient consultations assigned to you.',
                  style: AdminTheme.body.copyWith(color: AdminTheme.textSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                            width: 8,
                            height: 8,
                            decoration:
                                BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text(
                          status.toUpperCase(),
                          style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.refresh_rounded, color: AdminTheme.textSecondary),
                    tooltip: 'Refresh',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _getTodayDateString(),
                style: const TextStyle(fontWeight: FontWeight.bold, color: AdminTheme.textPrimary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Stats Grid ─────────────────────────────────────────────────────────────
  Widget _buildStatsGrid({
    required double width,
    required int today,
    required int pending,
    required int approved,
    required int completed,
    required int cancelled,
    required int rejected,
    bool isLoading = false,
  }) {
    final int crossAxisCount = width > 1200 ? 6 : (width > 800 ? 3 : 2);
    
    if (isLoading) {
      return GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 2.5,
        children: List.generate(6, (index) => const SkeletonCard(height: 120)),
      );
    }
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
          label: "Today's Appointments",
          value: '$today',
          icon: Icons.event_available_rounded,
          color: AdminTheme.primary,
          bgColor: Colors.white,
          borderColor: AdminTheme.border,
          iconBgColor: AdminTheme.primary.withValues(alpha: 0.1),
          delay: 0,
        ),
        AdminStatCard(
          label: 'Pending Approvals',
          value: '$pending',
          icon: Icons.pending_actions_rounded,
          color: AdminTheme.warning,
          bgColor: Colors.white,
          borderColor: AdminTheme.border,
          iconBgColor: AdminTheme.warning.withValues(alpha: 0.1),
          delay: 100,
        ),
        AdminStatCard(
          label: 'Approved List',
          value: '$approved',
          icon: Icons.check_circle_outline_rounded,
          color: Colors.blue,
          bgColor: Colors.white,
          borderColor: AdminTheme.border,
          iconBgColor: Colors.blue.withValues(alpha: 0.1),
          delay: 200,
        ),
        AdminStatCard(
          label: 'Completed',
          value: '$completed',
          icon: Icons.task_alt_rounded,
          color: AdminTheme.success,
          bgColor: Colors.white,
          borderColor: AdminTheme.border,
          iconBgColor: AdminTheme.success.withValues(alpha: 0.1),
          delay: 300,
        ),
        AdminStatCard(
          label: 'Cancelled',
          value: '$cancelled',
          icon: Icons.cancel_outlined,
          color: Colors.orange,
          bgColor: Colors.white,
          borderColor: AdminTheme.border,
          iconBgColor: Colors.orange.withValues(alpha: 0.1),
          delay: 400,
        ),
        AdminStatCard(
          label: 'Rejected',
          value: '$rejected',
          icon: Icons.highlight_off_rounded,
          color: AdminTheme.danger,
          bgColor: Colors.white,
          borderColor: AdminTheme.border,
          iconBgColor: AdminTheme.danger.withValues(alpha: 0.1),
          delay: 500,
        ),
      ],
    );
  }

  // ── Search Bar ─────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search by Patient Name, ID, Queue Number, or Phone...',
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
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
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
        onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
      ),
    );
  }

  // ── Tab Bar ────────────────────────────────────────────────────────────────
  Widget _buildTabBar(
      int pending, int approved, int completed, int cancelled, int rejected) {
    return Container(
      color: Colors.white,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TabBar(
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        labelColor: AdminTheme.primary,
        unselectedLabelColor: AdminTheme.textSecondary,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: AdminTheme.primary.withValues(alpha: 0.1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        labelPadding: const EdgeInsets.symmetric(horizontal: 24),
        dividerColor: Colors.transparent,
        tabs: [
          Tab(child: _TabBadge('Pending', pending, AdminTheme.warning)),
          Tab(child: _TabBadge('Approved', approved, Colors.blue)),
          Tab(child: _TabBadge('Completed', completed, AdminTheme.success)),
          Tab(child: _TabBadge('Cancelled', cancelled, Colors.orange)),
          Tab(child: _TabBadge('Rejected', rejected, AdminTheme.danger)),
        ],
      ),
    );
  }

  // ── Filter ─────────────────────────────────────────────────────────────────
  List<AppointmentModel> _filterList(List<AppointmentModel> list) {
    if (_searchQuery.isEmpty) return list;
    return list.where((a) {
      final bool matchName = a.patientName.toLowerCase().contains(_searchQuery);
      final bool matchId = a.patientId.toLowerCase().contains(_searchQuery);
      final bool matchQueue =
          a.queueNumber != null && a.queueNumber!.toLowerCase().contains(_searchQuery);
      final bool matchPhone =
          a.patientPhone != null && a.patientPhone!.toLowerCase().contains(_searchQuery);
      final bool matchDate = a.appointmentDate.toLowerCase().contains(_searchQuery);
      return matchName || matchId || matchQueue || matchPhone || matchDate;
    }).toList();
  }

  // ── Desktop Layout ─────────────────────────────────────────────────────────
  // Note: ConsultationScreen is no longer placed here. It lives exclusively
  // in the Stack overlay above so its state is always preserved.
  Widget _buildDesktopLayout(
      List<AppointmentModel> pending,
      List<AppointmentModel> approved,
      List<AppointmentModel> completed,
      List<AppointmentModel> cancelled,
      List<AppointmentModel> rejected) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Pane: Queue List
        Expanded(
          flex: 1,
          child: Column(
            children: [
              _buildSearchBar(),
              _buildTabBar(
                  pending.length, approved.length, completed.length,
                  cancelled.length, rejected.length),
              const Divider(height: 1, color: AdminTheme.border),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildList(_filterList(pending), 'No Pending Patients'),
                    _buildList(_filterList(approved),
                        'No Approved Patients Ready For Consultation'),
                    _buildList(_filterList(completed), 'No Completed Consultations'),
                    _buildList(_filterList(cancelled), 'No Cancelled Consultations'),
                    _buildList(_filterList(rejected), 'No Rejected Consultations'),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 16),

        // Right Pane: Consultation Preview Panel
        // When a patient is selected, shows a "Ready to consult" card and an
        // Expand button to launch the full-screen workspace. The actual
        // ConsultationScreen lives in the Stack overlay (Layer 1).
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.only(right: 16, bottom: 16, top: 0),
            child: _selectedAppointment == null
                ? _buildEmptyConsultationPanel()
                : _buildReadyToConsultPanel(_selectedAppointment!),
          ),
        ),
      ],
    );
  }

  /// Placeholder shown in the right panel when no patient is selected.
  Widget _buildEmptyConsultationPanel() {
    return Container(
      decoration: AdminTheme.cardDecoration,
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.medical_services_outlined, size: 72, color: Colors.grey),
            SizedBox(height: 24),
            Text(
              'Select an approved patient\nto begin consultation',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 16, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  /// Ready-to-consult card shown in the right panel after a patient is selected.
  /// Tapping "Open Consultation Workspace" triggers the full-screen overlay.
  Widget _buildReadyToConsultPanel(AppointmentModel appt) {
    const Color green = Color(0xFF22C55E);

    return Container(
      decoration: AdminTheme.cardDecoration,
      // ── Column: scrollable content area on top, pinned action footer below ──
      child: Column(
        children: [
          // ── Scrollable content (avatar, name, badge, symptoms) ──────────────
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Patient Queue Token
                  QueueTokenWidget(
                      queueNumber: appt.queueNumber,
                      accentColor: const Color(0xFFF59E0B),
                      size: QueueTokenSize.large,
                    ),
                  const SizedBox(height: 20),
                  Text(
                    appt.patientName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(height: 8),
                  // Queue badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: Colors.orange.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      'Queue: ${appt.queueNumber ?? "N/A"}',
                      style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${appt.appointmentDate}  •  ${appt.appointmentTime}',
                    style: const TextStyle(color: Colors.blueGrey, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  // Symptom preview (optional)
                  if (appt.symptoms.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.orange.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        appt.symptoms,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 14,
                            height: 1.5),
                      ),
                    ),
                  const SizedBox(height: 8),
                  // State-preserved indicator
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: green.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shield_outlined, size: 14, color: green),
                        SizedBox(width: 6),
                        Text(
                          'State preserved during expand / collapse',
                          style: TextStyle(
                              color: green,
                              fontSize: 11,
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Pinned action footer — always visible, never overflows ──────────
          Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                    color: Colors.grey.withValues(alpha: 0.12), width: 1),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Removed Workspace buttons as they are now handled by the 'View' button in the list.
              ],
            ),
          ),
        ],
      ),
    );
  }


  // ── Mobile Layout ──────────────────────────────────────────────────────────
  Widget _buildMobileLayout(
      List<AppointmentModel> pending,
      List<AppointmentModel> approved,
      List<AppointmentModel> completed,
      List<AppointmentModel> cancelled,
      List<AppointmentModel> rejected) {
    if (_selectedAppointment != null) {
      // On mobile, show the ReadyToConsult panel which has the open button.
      return Column(
        children: [
          Expanded(
            child: Padding(
              padding:
                  const EdgeInsets.only(left: 16, right: 16, bottom: 16),
              child: _buildReadyToConsultPanel(_selectedAppointment!),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        _buildSearchBar(),
        _buildTabBar(pending.length, approved.length, completed.length,
            cancelled.length, rejected.length),
        const Divider(height: 1, color: AdminTheme.border),
        Expanded(
          child: TabBarView(
            children: [
              _buildList(_filterList(pending), 'No Pending Patients'),
              _buildList(_filterList(approved),
                  'No Approved Patients Ready For Consultation'),
              _buildList(_filterList(completed), 'No Completed Consultations'),
              _buildList(_filterList(cancelled), 'No Cancelled Consultations'),
              _buildList(_filterList(rejected), 'No Rejected Consultations'),
            ],
          ),
        ),
      ],
    );
  }

  // ── Queue List ─────────────────────────────────────────────────────────────
  Widget _buildList(List<AppointmentModel> appointments, String emptyMessage) {
    if (appointments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.event_busy_rounded, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: const TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        final appointment = appointments[index];
        final statusColor = appointment.getStatusColor();
        final bool isSelected =
            appointment.appointmentId == _selectedAppointment?.appointmentId;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AdminTheme.primary : AdminTheme.border,
              width: isSelected ? 2 : 1,
            ),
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
                          'ID: ${appointment.patientId}',
                          style: AdminTheme.caption,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _buildMiniBadge(
                                '${appointment.patientAge ?? "N/A"} yrs'),
                            const SizedBox(width: 8),
                            _buildMiniBadge(
                                appointment.patientGender ?? 'N/A'),
                            const SizedBox(width: 8),
                            _buildMiniBadge(
                                appointment.patientBloodGroup ?? 'N/A',
                                isRed: true),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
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
                                  fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 14, color: AdminTheme.textSecondary),
                          const SizedBox(width: 4),
                          Text(
                            '${appointment.appointmentDate} • ${appointment.appointmentTime}',
                            style: AdminTheme.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: AdminTheme.border),
              const SizedBox(height: 16),
              _buildActionButtons(appointment),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMiniBadge(String text, {bool isRed = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isRed
            ? Colors.red.withValues(alpha: 0.1)
            : Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isRed ? Colors.red : Colors.grey[800],
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildActionButtons(AppointmentModel appointment) {
    final status = appointment.status.toLowerCase();

    if (status == 'pending') {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildOutlinedBtn('View Details', Icons.info_outline, () {
            _showDetailsDialog(appointment);
          }),
          const Text('Waiting for Admin',
              style: TextStyle(
                  color: Colors.orange,
                  fontSize: 12,
                  fontStyle: FontStyle.italic)),
        ],
      );
    }

    if (status == 'approved' || status == 'completed') {
      return Align(
        alignment: Alignment.centerRight,
        child: ElevatedButton.icon(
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
          label: const Text('View', style: TextStyle(fontWeight: FontWeight.bold)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1565C0), // Blue
            foregroundColor: Colors.white, // White text
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );
    }

    if (status == 'cancelled') {
      return const Text('Cancelled',
          style: TextStyle(
              color: Colors.orange,
              fontSize: 13,
              fontWeight: FontWeight.w600));
    }

    if (status == 'rejected') {
      return const Text('Rejected by Admin',
          style: TextStyle(
              color: Colors.red, fontSize: 13, fontWeight: FontWeight.w600));
    }

    return const SizedBox.shrink();
  }

  Widget _buildOutlinedBtn(
      String label, IconData icon, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 14),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        minimumSize: Size.zero,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: const BorderSide(color: AdminTheme.border),
        foregroundColor: AdminTheme.textPrimary,
      ),
    );
  }

  void _showDetailsDialog(AppointmentModel appointment) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Appointment Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Patient: ${appointment.patientName}'),
            const SizedBox(height: 8),
            Text('Symptoms: ${appointment.symptoms}'),
            const SizedBox(height: 8),
            Text('Date: ${appointment.appointmentDate}'),
            const SizedBox(height: 8),
            Text('Time: ${appointment.appointmentTime}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
