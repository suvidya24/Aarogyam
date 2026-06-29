import os

content = """import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/providers/medical_report_model.dart';
import 'package:aarogyam/models/diet_wellness_plan.dart';
import 'package:aarogyam/models/health_analytics_model.dart';
import 'package:aarogyam/models/consultation_note_model.dart';
import 'package:aarogyam/models/health_timeline_event.dart';

import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/providers/report_repository.dart';
import 'package:aarogyam/services/diet_wellness_service.dart';
import 'package:aarogyam/services/prescription_repository.dart';

class SeniorDoctorPatientDetailsScreen extends StatefulWidget {
  final AppointmentModel appointment;
  final AppUser patient;

  const SeniorDoctorPatientDetailsScreen({
    super.key,
    required this.appointment,
    required this.patient,
  });

  @override
  State<SeniorDoctorPatientDetailsScreen> createState() => _SeniorDoctorPatientDetailsScreenState();
}

class _SeniorDoctorPatientDetailsScreenState extends State<SeniorDoctorPatientDetailsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _logTimelineEvent(TimelineEventType.appointmentApproved, "Consultation Started", "Doctor viewed the patient profile.");
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _logTimelineEvent(TimelineEventType type, String title, String desc) {
    final event = HealthTimelineEvent(
      eventId: '',
      patientId: widget.patient.uid,
      eventType: type,
      title: title,
      description: desc,
      createdAt: DateTime.now(),
      doctorId: widget.appointment.doctorId,
      doctorName: widget.appointment.doctorName,
      sourceDocId: widget.appointment.appointmentId,
    );
    FirebaseFirestore.instance.collection('health_timeline').add(event.toMap());
  }

  Future<void> _completeVisit() async {
    if (widget.appointment.appointmentId != null) {
      await context.read<AppointmentProvider>().updateStatus(widget.appointment.appointmentId!, 'completed');
    }
    _logTimelineEvent(TimelineEventType.appointmentCompleted, "Visit Completed", "Consultation completed by Dr. ${widget.appointment.doctorName}.");
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF4FF),
      appBar: AppBar(
        title: Text('${widget.patient.fullName} Profile', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF1565C0),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          ElevatedButton.icon(
            onPressed: _completeVisit,
            icon: const Icon(Icons.check_circle_rounded, size: 18),
            label: const Text('Complete Visit'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(width: 16),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Profile Info'),
            Tab(text: 'Prescriptions'),
            Tab(text: 'Medical Reports'),
            Tab(text: 'Diet Plan'),
            Tab(text: 'Health Analytics'),
            Tab(text: 'Consultation Notes'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProfileInfoTab(),
          _PrescriptionTab(patient: widget.patient, appointment: widget.appointment, onLog: _logTimelineEvent),
          _MedicalReportsTab(patient: widget.patient, appointment: widget.appointment, onLog: _logTimelineEvent),
          _DietPlanTab(patient: widget.patient, appointment: widget.appointment, onLog: _logTimelineEvent),
          _HealthAnalyticsTab(patient: widget.patient, appointment: widget.appointment),
          _ConsultationNotesTab(patient: widget.patient, appointment: widget.appointment, onLog: _logTimelineEvent),
        ],
      ),
    );
  }

  Widget _buildProfileInfoTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCard(
            title: 'Personal Information',
            children: [
              _buildInfoRow('Name', widget.patient.fullName),
              _buildInfoRow('Age', widget.patient.age?.toString() ?? '-'),
              _buildInfoRow('Gender', widget.patient.gender ?? '-'),
              _buildInfoRow('Blood Group', widget.patient.bloodGroup ?? '-'),
              _buildInfoRow('Phone', widget.patient.mobileNumber ?? '-'),
              _buildInfoRow('Email', widget.patient.email),
            ],
          ),
          const SizedBox(height: 16),
          _buildCard(
            title: 'Medical Information',
            children: [
              _buildInfoRow('Allergies', widget.patient.allergies ?? 'None'),
              _buildInfoRow('Chronic Diseases', widget.patient.chronicDiseases ?? 'None'),
              _buildInfoRow('Current Medications', widget.patient.currentMedications ?? 'None'),
            ],
          ),
          const SizedBox(height: 16),
          _buildCard(
            title: 'Appointment Details',
            children: [
              _buildInfoRow('Date', widget.appointment.appointmentDate),
              _buildInfoRow('Queue / Time', widget.appointment.queueNumber ?? widget.appointment.appointmentTime),
              _buildInfoRow('Symptoms', widget.appointment.symptoms),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PRESCRIPTION TAB
// -----------------------------------------------------------------------------
class _PrescriptionTab extends StatefulWidget {
  final AppUser patient;
  final AppointmentModel appointment;
  final Function(TimelineEventType, String, String) onLog;

  const _PrescriptionTab({required this.patient, required this.appointment, required this.onLog});

  @override
  State<_PrescriptionTab> createState() => _PrescriptionTabState();
}

class _PrescriptionTabState extends State<_PrescriptionTab> {
  final _diagCtrl = TextEditingController();
  final _sympCtrl = TextEditingController();
  final _medCtrl = TextEditingController();
  final _dosCtrl = TextEditingController();
  final _durCtrl = TextEditingController();
  final _instCtrl = TextEditingController();
  final _repo = PrescriptionRepository();

  Future<void> _save() async {
    if (_diagCtrl.text.isEmpty || _medCtrl.text.isEmpty) return;
    final model = PrescriptionModel(
      prescriptionId: '',
      patientId: widget.patient.uid,
      patientName: widget.patient.fullName,
      doctorId: widget.appointment.doctorId,
      doctorName: widget.appointment.doctorName,
      diagnosis: _diagCtrl.text,
      symptoms: _sympCtrl.text,
      medicines: [_medCtrl.text],
      dosage: _dosCtrl.text,
      duration: _durCtrl.text,
      instructions: _instCtrl.text,
      date: DateTime.now(),
    );
    await _repo.savePrescription(model);
    widget.onLog(TimelineEventType.prescriptionCreated, 'Prescription Created', 'Prescribed ${_medCtrl.text} for ${_diagCtrl.text}.');
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Prescription Saved')));
    _diagCtrl.clear();
    _sympCtrl.clear();
    _medCtrl.clear();
    _dosCtrl.clear();
    _durCtrl.clear();
    _instCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Create Prescription', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
            const Divider(height: 24),
            TextField(controller: _diagCtrl, decoration: const InputDecoration(labelText: 'Diagnosis', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _sympCtrl, decoration: const InputDecoration(labelText: 'Symptoms', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _medCtrl, decoration: const InputDecoration(labelText: 'Medicine Name', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _dosCtrl, decoration: const InputDecoration(labelText: 'Dosage (e.g. 1-0-1)', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _durCtrl, decoration: const InputDecoration(labelText: 'Duration (e.g. 5 days)', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _instCtrl, decoration: const InputDecoration(labelText: 'Special Instructions', border: OutlineInputBorder()), maxLines: 3),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _save, child: const Text('Save Prescription')),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// MEDICAL REPORTS TAB
// -----------------------------------------------------------------------------
class _MedicalReportsTab extends StatefulWidget {
  final AppUser patient;
  final AppointmentModel appointment;
  final Function(TimelineEventType, String, String) onLog;

  const _MedicalReportsTab({required this.patient, required this.appointment, required this.onLog});

  @override
  State<_MedicalReportsTab> createState() => _MedicalReportsTabState();
}

class _MedicalReportsTabState extends State<_MedicalReportsTab> {
  final _repo = ReportRepository();
  bool _isUploading = false;

  Future<void> _upload() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'png'], withData: true);
    if (result != null && result.files.single.bytes != null) {
      setState(() => _isUploading = true);
      String fileName = result.files.single.name;
      String? url = await _repo.uploadPDF(null, '${DateTime.now().millisecondsSinceEpoch}_$fileName', fileBytes: result.files.single.bytes);
      if (url != null) {
        final r = MedicalReportModel(
          id: '',
          patientId: widget.patient.uid,
          patientName: widget.patient.fullName,
          title: fileName,
          fileUrl: url,
          category: 'General',
          date: DateTime.now(),
        );
        await _repo.saveReport(r);
        widget.onLog(TimelineEventType.reportUploaded, 'Report Uploaded', 'Doctor uploaded a new medical report: $fileName');
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report Uploaded')));
      }
      setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            const Text('Upload Medical Report', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
            const SizedBox(height: 24),
            if (_isUploading) const CircularProgressIndicator()
            else ElevatedButton.icon(
              onPressed: _upload,
              icon: const Icon(Icons.upload_file),
              label: const Text('Select File (PDF/Image)'),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// DIET PLAN TAB
// -----------------------------------------------------------------------------
class _DietPlanTab extends StatefulWidget {
  final AppUser patient;
  final AppointmentModel appointment;
  final Function(TimelineEventType, String, String) onLog;

  const _DietPlanTab({required this.patient, required this.appointment, required this.onLog});

  @override
  State<_DietPlanTab> createState() => _DietPlanTabState();
}

class _DietPlanTabState extends State<_DietPlanTab> {
  final _service = DietWellnessService();
  final _bCtrl = TextEditingController();
  final _lCtrl = TextEditingController();
  final _dCtrl = TextEditingController();
  final _sCtrl = TextEditingController();
  final _wCtrl = TextEditingController();
  final _eCtrl = TextEditingController();
  final _nCtrl = TextEditingController();

  Future<void> _save() async {
    final p = DietWellnessPlan(
      planId: '',
      patientId: widget.patient.uid,
      doctorId: widget.appointment.doctorId,
      breakfast: _bCtrl.text,
      lunch: _lCtrl.text,
      dinner: _dCtrl.text,
      snacks: _sCtrl.text,
      waterIntake: _wCtrl.text,
      exerciseRecommendation: _eCtrl.text,
      specialNotes: _nCtrl.text,
      createdAt: DateTime.now(),
      isActive: true,
    );
    await _service.createPlan(p);
    widget.onLog(TimelineEventType.dietPlanAdded, 'Diet Plan Created', 'Doctor prescribed a new diet and wellness plan.');
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Diet Plan Saved')));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Create Diet Plan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
            const Divider(height: 24),
            TextField(controller: _bCtrl, decoration: const InputDecoration(labelText: 'Breakfast', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _lCtrl, decoration: const InputDecoration(labelText: 'Lunch', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _dCtrl, decoration: const InputDecoration(labelText: 'Dinner', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _sCtrl, decoration: const InputDecoration(labelText: 'Snacks', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _wCtrl, decoration: const InputDecoration(labelText: 'Water Intake', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _eCtrl, decoration: const InputDecoration(labelText: 'Exercise Recommendation', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _nCtrl, decoration: const InputDecoration(labelText: 'Special Notes', border: OutlineInputBorder()), maxLines: 3),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _save, child: const Text('Save Diet Plan')),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// HEALTH ANALYTICS TAB
// -----------------------------------------------------------------------------
class _HealthAnalyticsTab extends StatefulWidget {
  final AppUser patient;
  final AppointmentModel appointment;

  const _HealthAnalyticsTab({required this.patient, required this.appointment});

  @override
  State<_HealthAnalyticsTab> createState() => _HealthAnalyticsTabState();
}

class _HealthAnalyticsTabState extends State<_HealthAnalyticsTab> {
  final _wCtrl = TextEditingController();
  final _bpCtrl = TextEditingController();
  final _sCtrl = TextEditingController();

  Future<void> _save() async {
    final a = HealthAnalyticsModel(
      patientId: widget.patient.uid,
      doctorId: widget.appointment.doctorId,
      doctorName: widget.appointment.doctorName,
      weight: double.tryParse(_wCtrl.text),
      bloodPressure: _bpCtrl.text,
      sugarLevel: double.tryParse(_sCtrl.text),
      createdAt: DateTime.now(),
    );
    await FirebaseFirestore.instance.collection('health_analytics').add(a.toMap());
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Analytics Logged')));
    _wCtrl.clear();
    _bpCtrl.clear();
    _sCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 1,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Log Vitals', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                  const Divider(height: 24),
                  TextField(controller: _wCtrl, decoration: const InputDecoration(labelText: 'Weight (kg)', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _bpCtrl, decoration: const InputDecoration(labelText: 'Blood Pressure', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: _sCtrl, decoration: const InputDecoration(labelText: 'Sugar Level', border: OutlineInputBorder())),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _save, child: const Text('Log Analytics')),
                ],
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Trends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 300,
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('health_analytics').where('patientId', isEqualTo: widget.patient.uid).orderBy('createdAt').snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text('No data recorded.'));
                        final docs = snapshot.data!.docs;
                        List<FlSpot> weightSpots = [];
                        List<FlSpot> sugarSpots = [];
                        for (int i=0; i<docs.length; i++) {
                           final data = docs[i].data() as Map<String, dynamic>;
                           if (data['weight'] != null) weightSpots.add(FlSpot(i.toDouble(), data['weight'] + 0.0));
                           if (data['sugarLevel'] != null) sugarSpots.add(FlSpot(i.toDouble(), data['sugarLevel'] + 0.0));
                        }
                        return LineChart(
                          LineChartData(
                            lineBarsData: [
                              if (weightSpots.isNotEmpty) LineChartBarData(spots: weightSpots, color: Colors.blue, isCurved: true),
                              if (sugarSpots.isNotEmpty) LineChartBarData(spots: sugarSpots, color: Colors.red, isCurved: true),
                            ],
                            titlesData: const FlTitlesData(topTitles: AxisTitles(), rightTitles: AxisTitles()),
                          ),
                        );
                      }
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CONSULTATION NOTES TAB
// -----------------------------------------------------------------------------
class _ConsultationNotesTab extends StatefulWidget {
  final AppUser patient;
  final AppointmentModel appointment;
  final Function(TimelineEventType, String, String) onLog;

  const _ConsultationNotesTab({required this.patient, required this.appointment, required this.onLog});

  @override
  State<_ConsultationNotesTab> createState() => _ConsultationNotesTabState();
}

class _ConsultationNotesTabState extends State<_ConsultationNotesTab> {
  final _oCtrl = TextEditingController();
  final _rCtrl = TextEditingController();
  final _prCtrl = TextEditingController();
  final _puCtrl = TextEditingController();

  Future<void> _save() async {
    final c = ConsultationNoteModel(
      patientId: widget.patient.uid,
      appointmentId: widget.appointment.appointmentId ?? '',
      doctorId: widget.appointment.doctorId,
      doctorName: widget.appointment.doctorName,
      observations: _oCtrl.text,
      recommendations: _rCtrl.text,
      privateNotes: _prCtrl.text,
      publicNotes: _puCtrl.text,
      createdAt: DateTime.now(),
    );
    await FirebaseFirestore.instance.collection('consultation_notes').add(c.toMap());
    widget.onLog(TimelineEventType.doctorNoteAdded, 'Doctor Notes Added', 'Consultation notes have been recorded.');
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notes Saved')));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Consultation Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
            const Divider(height: 24),
            TextField(controller: _oCtrl, decoration: const InputDecoration(labelText: 'Observations', border: OutlineInputBorder()), maxLines: 3),
            const SizedBox(height: 12),
            TextField(controller: _rCtrl, decoration: const InputDecoration(labelText: 'Recommendations', border: OutlineInputBorder()), maxLines: 3),
            const SizedBox(height: 12),
            TextField(controller: _puCtrl, decoration: const InputDecoration(labelText: 'Public Notes (Patient Visible)', border: OutlineInputBorder()), maxLines: 2),
            const SizedBox(height: 12),
            TextField(controller: _prCtrl, decoration: const InputDecoration(labelText: 'Private Notes (Doctor Only)', border: OutlineInputBorder()), maxLines: 2),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _save, child: const Text('Save Notes')),
          ],
        ),
      ),
    );
  }
}
"""

with open(r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_patient_details_screen.dart', 'w', encoding='utf-8') as f:
    f.write(content)
print("Screen generated.")
