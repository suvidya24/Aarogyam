import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/models/diet_wellness_plan.dart';
import 'package:aarogyam/providers/medical_report_model.dart';
import 'package:aarogyam/services/appointment_service.dart';
import 'package:aarogyam/services/prescription_repository.dart';
import 'package:aarogyam/providers/report_repository.dart';
import 'package:aarogyam/utils/app_colors.dart';
import 'package:aarogyam/screens/dashboard/medical_dashboard_widgets.dart';
import 'package:aarogyam/screens/dashboard/prescription_detail_screen.dart';
import 'package:aarogyam/screens/dashboard/diet_plan_screen.dart';
import 'package:aarogyam/screens/dashboard/health_analytics_screen.dart';
import 'package:aarogyam/screens/dashboard/medical_reports_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class PatientMedicalRecordScreen extends StatefulWidget {
  final String patientId;
  final String patientName;

  const PatientMedicalRecordScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  State<PatientMedicalRecordScreen> createState() => _PatientMedicalRecordScreenState();
}

class _PatientMedicalRecordScreenState extends State<PatientMedicalRecordScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  double? _rightPanelWidth;
  bool _isDividerHovered = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 7, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSoftWhite,
      appBar: AppBar(
        title: Text('${widget.patientName} - Medical Record', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: AppColors.headerGradient)),
        foregroundColor: Colors.white,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth > 1000) {
            return _buildDesktopLayout(constraints.maxWidth);
          }
          return _buildMobileLayout();
        },
      ),
    );
  }

  Widget _buildDesktopLayout(double maxWidth) {
    _rightPanelWidth ??= maxWidth * 0.30;
    final overviewWidth = maxWidth * 0.25;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: overviewWidth,
          child: Container(
            color: Colors.white,
            child: _buildOverviewTab(), // This contains Header, QuickStats, Vitals
          ),
        ),
        VerticalDivider(width: 1, color: Colors.grey.withValues(alpha: 0.2)),
        Expanded(
          child: Container(
            color: AppColors.backgroundSoftWhite,
            child: CustomScrollView(
              slivers: [
                const SliverPadding(
                  padding: EdgeInsets.all(16),
                  sliver: SliverToBoxAdapter(
                    child: Text('Clinical Records', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
                SliverFillRemaining(
                  child: DefaultTabController(
                    length: 4,
                    child: Column(
                      children: [
                        const TabBar(
                          labelColor: AppColors.primaryGreen,
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: AppColors.primaryGreen,
                          tabs: [
                            Tab(text: 'Prescriptions'),
                            Tab(text: 'Diet Plans'),
                            Tab(text: 'Reports'),
                            Tab(text: 'Notes'),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _buildPrescriptionsTab(),
                              _buildDietPlansTab(),
                              _buildReportsTab(),
                              _buildConsultationNotesTab(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        MouseRegion(
          cursor: SystemMouseCursors.resizeLeftRight,
          onEnter: (_) => setState(() => _isDividerHovered = true),
          onExit: (_) => setState(() => _isDividerHovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: (details) {
              setState(() {
                _rightPanelWidth = (_rightPanelWidth! - details.delta.dx);
                if (_rightPanelWidth! < 450.0) {
                  _rightPanelWidth = 450.0;
                }
                final maxRightPanelWidth = maxWidth - overviewWidth - 400.0;
                if (_rightPanelWidth! > maxRightPanelWidth) {
                  _rightPanelWidth = maxRightPanelWidth;
                }
              });
            },
            child: Container(
              width: 8.0,
              alignment: Alignment.center,
              child: Container(
                width: _isDividerHovered ? 4.0 : 2.0,
                decoration: BoxDecoration(
                  color: _isDividerHovered ? AppColors.primaryGreen : Colors.grey.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: _isDividerHovered 
                      ? [BoxShadow(color: AppColors.primaryGreen.withValues(alpha: 0.2), blurRadius: 2, spreadRadius: 1)] 
                      : null,
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: _rightPanelWidth,
          child: Container(
            color: Colors.white,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Health Graph & Appointments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: DefaultTabController(
                    length: 2,
                    child: Column(
                      children: [
                        const TabBar(
                          labelColor: AppColors.primaryGreen,
                          unselectedLabelColor: Colors.grey,
                          indicatorColor: AppColors.primaryGreen,
                          tabs: [
                            Tab(text: 'Health Graph'),
                            Tab(text: 'Appointments'),
                          ],
                        ),
                        Expanded(
                          child: TabBarView(
                            children: [
                              _buildHealthGraphTab(),
                              _buildAppointmentsTab(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        Container(
          color: AppColors.primaryGreen,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white.withValues(alpha: 0.7),
            tabs: const [
              Tab(text: 'Overview & Analytics'),
              Tab(text: 'Health Graph'),
              Tab(text: 'Prescriptions'),
              Tab(text: 'Diet Plans'),
              Tab(text: 'Reports'),
              Tab(text: 'Notes'),
              Tab(text: 'Appointments'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildOverviewTab(),
              _buildHealthGraphTab(),
              _buildPrescriptionsTab(),
              _buildDietPlansTab(),
              _buildReportsTab(),
              _buildConsultationNotesTab(),
              _buildAppointmentsTab(),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _deletePrescription(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Prescription'),
        content: const Text('Are you sure you want to delete this prescription? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance.collection('prescriptions').doc(id).delete();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Prescription deleted'), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _deleteDietPlan(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Diet Plan'),
        content: const Text('Are you sure you want to delete this diet plan? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseFirestore.instance.collection('diet_wellness_plans').doc(id).delete();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diet plan deleted'), backgroundColor: Colors.redAccent));
    }
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Overview Tab
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildOverviewTab() {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(widget.patientId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final doc = snapshot.data!;
        if (!doc.exists) return const Center(child: Text('Patient profile not found.'));

        final user = AppUser.fromMap(doc.data() as Map<String, dynamic>);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PatientHeaderCard(user: user),
              const SizedBox(height: 24),
              QuickStatsGrid(uid: widget.patientId),
              const SizedBox(height: 48),
            ],
          ),
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Health Graph Tab
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildHealthGraphTab() {
    return HealthAnalyticsScreen(
      patientId: widget.patientId,
      hideAppBar: true,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Prescriptions Tab
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildPrescriptionsTab() {
    return StreamBuilder<List<PrescriptionModel>>(
      stream: PrescriptionRepository().getPrescriptionsForPatient(widget.patientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var list = snapshot.data ?? [];
        if (list.isEmpty) return const Center(child: Text('No prescriptions found.'));

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final pres = list[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text('Dr. ${pres.doctorName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text('PRESCRIBED', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Date: ${pres.createdAt.day}/${pres.createdAt.month}/${pres.createdAt.year}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('Medicines: ${pres.medicines.length}', style: const TextStyle(color: Colors.black87, fontSize: 14)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrescriptionDetailScreen(prescription: pres))),
                          icon: const Icon(Icons.visibility_outlined, size: 16, color: AppColors.primaryGreen),
                          label: const Text('View Prescription', style: TextStyle(color: AppColors.primaryGreen)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primaryGreen),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () => _deletePrescription(pres.prescriptionId),
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        tooltip: 'Delete Prescription',
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Diet Plans Tab
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildDietPlansTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('diet_wellness_plans')
          .where('patientId', isEqualTo: widget.patientId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return const Center(child: Text('No diet plans found.'));
        
        final list = docs.map((d) => DietWellnessPlan.fromMap(d.data() as Map<String, dynamic>, d.id)).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final plan = list[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.green,
                  child: Icon(Icons.restaurant, color: Colors.white),
                ),
                title: Text('Prepared For: ${plan.patientName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text('Prepared By: ${plan.creatorName} (${plan.creatorRole})\nDate: ${plan.createdAt.day}/${plan.createdAt.month}/${plan.createdAt.year}'),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => _deleteDietPlan(plan.planId),
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      tooltip: 'Delete Diet Plan',
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DietPlanScreen(patientId: widget.patientId, initialPlan: plan),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Reports Tab
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildReportsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MedicalReportsScreen(
                    patientId: widget.patientId,
                    patientName: widget.patientName,
                    isDoctorView: true,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.upload_file_rounded, color: Colors.white),
            label: const Text('Manage & Upload Reports', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryGreen,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<MedicalReportModel>>(
            stream: ReportRepository().getReportsStream(widget.patientId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              final reports = snapshot.data ?? [];
              if (reports.isEmpty) return const Center(child: Text('No reports found.'));

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: reports.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final report = reports[index];
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppColors.primaryGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.primaryGreen, size: 24),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text('Prepared For: ${report.patientName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${report.createdAt.day}/${report.createdAt.month}/${report.createdAt.year}',
                                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(report.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primaryGreen), maxLines: 2, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 4),
                                  Text('Category: ${report.category}', style: const TextStyle(color: Colors.grey, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      InkWell(
                                        onTap: () async {
                                          final uri = Uri.parse(report.fileUrl);
                                          if (await canLaunchUrl(uri)) {
                                            await launchUrl(uri);
                                          }
                                        },
                                        child: const Text('View Report', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14)),
                                      ),
                                      const SizedBox(width: 16),
                                      InkWell(
                                        onTap: () async {
                                          final uri = Uri.parse(report.fileUrl);
                                          if (await canLaunchUrl(uri)) {
                                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                                          }
                                        },
                                        child: const Text('Download', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Appointments Tab
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildAppointmentsTab() {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(widget.patientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var appts = snapshot.data ?? [];
        
        if (appts.isEmpty) return const Center(child: Text('No appointments found.'));

        appts.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: appts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final appt = appts[index];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(appt.doctorName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'COMPLETED',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Date: ${appt.appointmentDate}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('Time: ${appt.appointmentTime}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 8),
                  Text('Reason for Visit: ${appt.symptoms}', style: const TextStyle(color: Colors.black87, fontSize: 14)),
                  if (appt.consultationNotes != null && appt.consultationNotes!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text('Consultation Notes: ${appt.consultationNotes}', style: const TextStyle(color: Colors.black87, fontSize: 13)),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Consultation Notes Tab
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildConsultationNotesTab() {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(widget.patientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var appts = snapshot.data ?? [];
        appts = appts.where((a) => a.status.toLowerCase() == 'completed' && a.consultationNotes != null && a.consultationNotes!.isNotEmpty).toList();
        
        if (appts.isEmpty) return const Center(child: Text('No consultation notes found.'));

        appts.sort((a, b) {
          if (a.createdAt == null && b.createdAt == null) return 0;
          if (a.createdAt == null) return 1;
          if (b.createdAt == null) return -1;
          return b.createdAt!.compareTo(a.createdAt!);
        });

        return ListView.separated(
          padding: const EdgeInsets.all(24),
          itemCount: appts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final appt = appts[index];
            return Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('Prepared For: ${widget.patientName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          appt.appointmentDate,
                          style: const TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Prepared By: ${appt.doctorName} (${appt.doctorRole ?? 'Doctor'})',
                      style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                    ),
                    const Divider(height: 32),
                    const Text('Diagnosis & Findings:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primaryGreen)),
                    const SizedBox(height: 8),
                    Text(appt.consultationNotes ?? 'No notes provided', style: const TextStyle(fontSize: 14, height: 1.5)),
                    if (appt.followUpDate != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.calendar_month_rounded, color: Colors.orange, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              'Follow-up: ${appt.followUpDate!.split('T')[0]}',
                              style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
