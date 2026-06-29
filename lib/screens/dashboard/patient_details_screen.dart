import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/screens/dashboard/appointment_history_screen.dart';
import 'package:aarogyam/screens/dashboard/create_prescription_screen.dart';
import 'package:aarogyam/screens/dashboard/diet_plan_form_screen.dart';
import 'package:aarogyam/screens/dashboard/diet_plan_screen.dart';
import 'package:aarogyam/screens/dashboard/medical_reports_screen.dart';
import 'package:aarogyam/services/diet_wellness_service.dart';
import 'package:aarogyam/services/prescription_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Enhanced Patient Details Screen for Doctors
/// Supports Senior Doctor and Junior Doctor permissions
class _DetailsColors {
  static const primary = Color(0xFF6366F1);
  static const secondary = Color(0xFFA855F7);
  static const bgSoft = Color(0xFFF8FAFC);
  static const gradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class PatientDetailsScreen extends StatefulWidget {
  final String patientId;
  final String? appointmentId; // Optional: if opened from specific appointment
  final bool isDoctorView; // Whether this is being viewed by a doctor

  const PatientDetailsScreen({
    super.key,
    required this.patientId,
    this.appointmentId,
    this.isDoctorView = true,
  });

  @override
  State<PatientDetailsScreen> createState() => _PatientDetailsScreenState();
}

class _PatientDetailsScreenState extends State<PatientDetailsScreen> {
  Map<String, dynamic>? _patientData;
  AppointmentModel? _currentAppointment;

  @override
  void initState() {
    super.initState();
    _loadPatientData();
    if (widget.appointmentId != null) {
      _loadAppointmentData();
    }
  }

  Future<void> _loadPatientData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.patientId)
          .get();
      if (doc.exists) {
        setState(() {
          _patientData = doc.data() as Map<String, dynamic>;
        });
      }
    } catch (e) {
      debugPrint('Error loading patient data: $e');
    }
  }

  Future<void> _loadAppointmentData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('appointments')
          .doc(widget.appointmentId)
          .get();
      if (doc.exists) {
        setState(() {
          _currentAppointment = AppointmentModel.fromFirestore(doc);
        });
      }
    } catch (e) {
      debugPrint('Error loading appointment data: $e');
    }
  }

  Future<void> _completeAppointment() async {
    if (widget.appointmentId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Complete Appointment'),
        content: const Text(
          'Are you sure you want to mark this appointment as completed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Complete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      if (widget.appointmentId == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Invalid Appointment ID')));
        return;
      }
      try {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Consultation module under development'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _openCreatePrescription() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreatePrescriptionScreen(
          patientId: widget.patientId,
          patientName: _currentAppointment?.patientName ?? _patientData?['fullName'] ?? 'Unknown',
          appointmentId: widget.appointmentId,
        ),
      ),
    );
  }

  void _openMedicalReports() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MedicalReportsScreen(
          patientId: widget.patientId,
          patientName: _currentAppointment?.patientName ?? _patientData?['fullName'] ?? 'Unknown',
          isDoctorView: true,
        ),
      ),
    );
  }

  Future<void> _openDietPlanForm() async {
    // Fetch existing plan (if any) to pre-fill the form.
    final existing = await DietWellnessService().getLatestPlan(widget.patientId);
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DietPlanFormScreen(
          patientId:    widget.patientId,
          patientName: _currentAppointment?.patientName ?? _patientData?['fullName'] ?? 'Unknown',
          appointmentId: widget.appointmentId,
          existingPlan: existing,
        ),
      ),
    );
  }

  bool get isSeniorDoctor {
    final user = context.read<AppAuthProvider>().appUser;
    return user?.subRole == 'Senior Doctor';
  }

  @override
  Widget build(BuildContext context) {
    if (_patientData == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Patient Details'),
          backgroundColor: _DetailsColors.primary,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: _DetailsColors.bgSoft,
      appBar: AppBar(
        title: const Text(
          'Patient Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: _DetailsColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: widget.isDoctorView
            ? [
                if (widget.appointmentId != null &&
                    _currentAppointment?.status == 'approved')
                  IconButton(
                    onPressed: _completeAppointment,
                    icon: const Icon(Icons.check_circle_outline),
                    tooltip: 'Mark Completed',
                  ),
              ]
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Doctor Actions Bar
            if (widget.isDoctorView) ...[
              _buildDoctorActionsBar(),
              const SizedBox(height: 24),
            ],

            // Current Appointment Info (if available)
            if (_currentAppointment != null) ...[
              _buildCurrentAppointmentCard(),
              const SizedBox(height: 24),
            ],

            // Patient Profile Header
            _buildProfileHeader(_patientData!),
            const SizedBox(height: 24),

            // Medical Information
            _buildSection('Medical Information', [
              _DetailRow('Age', '${_patientData!['age'] ?? 'N/A'} Years'),
              _DetailRow('Gender', _patientData!['gender'] ?? 'N/A'),
              _DetailRow('Blood Group', _patientData!['bloodGroup'] ?? 'N/A'),
            ]),
            const SizedBox(height: 16),

            // Contact Information
            _buildSection('Contact Information', [
              _DetailRow('Phone', _patientData!['phone'] ?? 'N/A'),
              _DetailRow('Email', _patientData!['email'] ?? 'N/A'),
            ]),
            const SizedBox(height: 16),

            // Emergency Contact
            _buildSection('Emergency Contact', [
              _DetailRow(
                'Contact No',
                _patientData!['emergencyPhone'] ?? 'N/A',
              ),
              _DetailRow(
                'Relation',
                _patientData!['emergencyRelation'] ?? 'N/A',
              ),
            ]),
            const SizedBox(height: 24),

            // Clinical History Section
            const Text(
              'Clinical History',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 12),

            // History Tiles
            _HistoryTile(
              icon: Icons.folder_shared_rounded,
              label: 'Medical Reports',
              count: 'View Documents',
              onTap: _openMedicalReports,
            ),
            _HistoryTile(
              icon: Icons.history_edu_rounded,
              label: 'Prescription History',
              count: 'View Previous',
              onTap: () => _showPrescriptionHistory(),
            ),
            _HistoryTile(
              icon: Icons.event_note_rounded,
              label: 'Appointment History',
              count: 'View Schedule',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AppointmentHistoryScreen(
                    patientId: widget.patientId,
                    canManage: widget.isDoctorView,
                  ),
                ),
              ),
            ),
            _HistoryTile(
              icon: Icons.restaurant_menu_rounded,
              label: 'Diet Plan History',
              count: 'View Previous',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DietPlanScreen(
                    patientId: widget.patientId,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorActionsBar() {
    final auth = context.watch<AppAuthProvider>();
    final userRole = auth.appUser?.subRole ?? '';
    final isSenior = userRole == 'Senior Doctor';
    final isDoctor = isSenior || userRole == 'Junior Doctor';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _DetailsColors.primary.withValues(alpha: 0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.medical_services_rounded,
                color: _DetailsColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                isSenior ? 'Senior Doctor Actions' : 'Doctor Actions',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _ActionButton(
                icon: Icons.note_add_rounded,
                label: 'Create Prescription',
                color: Colors.green,
                onTap: _openCreatePrescription,
              ),
              _ActionButton(
                icon: Icons.upload_file_rounded,
                label: 'Upload Report',
                color: Colors.blue,
                onTap: _openMedicalReports,
              ),
              if (isDoctor)
                _ActionButton(
                  icon: Icons.restaurant_menu_rounded,
                  label: 'Diet Plan',
                  color: const Color(0xFFF59E0B),
                  onTap: _openDietPlanForm,
                ),
              if (widget.appointmentId != null &&
                  _currentAppointment?.status == 'approved')
                _ActionButton(
                  icon: Icons.check_circle_rounded,
                  label: 'Complete',
                  color: Colors.green,
                  onTap: _completeAppointment,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentAppointmentCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _getStatusColor(_currentAppointment!.status).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.event_available_rounded,
                color: _getStatusColor(_currentAppointment!.status),
                size: 24,
              ),
              const SizedBox(width: 12),
              const Text(
                'Current Appointment',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              _StatusChip(status: _currentAppointment!.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                _currentAppointment!.appointmentDate,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.access_time, size: 16, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                _currentAppointment!.queueNumber ?? _currentAppointment!.appointmentTime,
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          if (_currentAppointment!.symptoms.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Symptoms: ${_currentAppointment!.symptoms}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildProfileHeader(Map<String, dynamic> data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: _DetailsColors.gradient,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: _DetailsColors.primary.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.white24,
            backgroundImage: data['profileImage'] != null
                ? NetworkImage(data['profileImage'])
                : null,
            child: data['profileImage'] == null
                ? const Icon(Icons.person_rounded, size: 45, color: Colors.white)
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            _currentAppointment?.patientAccountName ?? _currentAppointment?.patientName ?? data['fullName'] ?? 'Name Not Available',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            data['email'] ?? 'No email provided',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> rows) {
    return Container(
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
              fontWeight: FontWeight.w800,
              color: _DetailsColors.primary,
              fontSize: 15,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(),
          ),
          ...rows,
        ],
      ),
    );
  }

  void _showPrescriptionHistory() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: _PrescriptionHistorySheet(patientId: widget.patientId),
      ),
    );
  }
}

/// Prescription History Bottom Sheet
class _PrescriptionHistorySheet extends StatelessWidget {
  final String patientId;
  final PrescriptionRepository _repository = PrescriptionRepository();

  _PrescriptionHistorySheet({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(Icons.history_edu_rounded, color: Color(0xFF6366F1)),
              const SizedBox(width: 12),
              const Text(
                'Prescription History',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: StreamBuilder<List<PrescriptionModel>>(
            stream: _repository.getPrescriptionsForPatient(patientId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Error: ${snapshot.error}'),
                );
              }

              final prescriptions = snapshot.data ?? [];

              if (prescriptions.isEmpty) {
                return const Center(
                  child: Text('No prescriptions found'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: prescriptions.length,
                itemBuilder: (context, index) {
                  final prescription = prescriptions[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green.withValues(alpha: 0.1),
                        child: const Icon(
                          Icons.medication_rounded,
                          color: Colors.green,
                        ),
                      ),
                      title: const Text(
                        'Prescription',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'Prepared By: ${prescription.createdByName} (${prescription.createdByRole})',
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                      onTap: () {
                        // Navigate to prescription detail if needed
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Prescription detail view coming soon')),
                        );
                      },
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
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.blue;
      case 'cancelled':
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

class _DetailRow extends StatelessWidget {
  final String label, val;

  const _DetailRow(this.label, this.val);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          Text(
            val,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.black87,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final IconData icon;
  final String label, count;
  final VoidCallback? onTap;

  const _HistoryTile({
    required this.icon,
    required this.label,
    required this.count,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _DetailsColors.primary.withValues(alpha: 0.1),
          child: Icon(icon, color: _DetailsColors.primary, size: 18),
        ),
        title: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        subtitle: Text(count, style: const TextStyle(fontSize: 11)),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 12,
          color: Colors.grey,
        ),
        onTap: onTap,
      ),
    );
  }
}