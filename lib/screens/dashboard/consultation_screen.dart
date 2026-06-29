import 'package:flutter/material.dart';
import 'package:aarogyam/screens/dashboard/doctor_follow_up_screen.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/appointment_model.dart';
import '../../models/prescription_model.dart';
import '../../models/medicine_model.dart';
import '../../services/health_timeline_service.dart';
import '../../models/health_timeline_event.dart';
import '../../providers/appointment_provider.dart';
import 'doctor_patient_profile_screen.dart';
import 'diet_plan_form_screen.dart';
import 'prescription_detail_screen.dart';
import '../../models/diet_wellness_plan.dart';
import 'patient_medical_record_screen.dart';
import 'health_analytics_screen.dart';
import '../../services/health_analytics_service.dart';
import '../../providers/report_repository.dart';
import '../../providers/medical_report_model.dart';
import '../../services/appointment_service.dart';
import 'package:aarogyam/screens/dashboard/medical_reports_screen.dart';
// ─────────────────────────────────────────────────────────────────────────────
// ConsultationScreen
// Clean, modern EMR interface.
// Removed: Vitals, Lab Reports, Reported Symptoms, Clinical Diagnosis.
// Added:   Consultation Notes (rich notes + follow-up), premium patient card.
// All Firebase / Firestore / business logic is UNTOUCHED.
// ─────────────────────────────────────────────────────────────────────────────

class ConsultationScreen extends StatefulWidget {
  final AppointmentModel appointment;
  final bool isFullScreen;
  final VoidCallback? onToggleFullScreen;
  /// Called when the consultation is completed/closed from inside the overlay.
  /// Use this instead of Navigator.pop() since the screen lives in a Stack overlay.
  final VoidCallback? onConsultationClosed;

  const ConsultationScreen({
    super.key,
    required this.appointment,
    this.isFullScreen = false,
    this.onToggleFullScreen,
    this.onConsultationClosed,
  });

  @override
  State<ConsultationScreen> createState() => _ConsultationScreenState();
}

class _ConsultationScreenState extends State<ConsultationScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  // Notes controller (replaces the old separate diagnosis + notes fields
  // in the UI — internally still saves to 'consultationNotes' field)
  final _notesController = TextEditingController();

  // Follow-up
  DateTime? _followUpDate;
  final _followUpInstructionsController = TextEditingController();

  final List<MedicineModel> _medicines = [];
  bool _isLoading = false;

  // ── Design tokens ──────────────────────────────────────────────────────────
  static const Color _blue   = Color(0xFF2563EB);
  static const Color _green  = Color(0xFF22C55E);
  static const Color _bg     = Color(0xFFF5F7FA);
  static const Color _dark   = Color(0xFF1E293B);
  static const Color _muted  = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _notesController.dispose();
    _followUpInstructionsController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // ── Firebase save — unified transaction ───────────────────────────────
  Future<void> _saveConsultation() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.appointment.appointmentId == null) return;

    setState(() => _isLoading = true);
    try {
      final appUser = context.read<AppAuthProvider>().appUser;
      final docName = appUser?.fullName ?? widget.appointment.doctorName;
      final creatorUid = appUser?.uid ?? widget.appointment.doctorId;
      final creatorRole = appUser?.role ?? 'Senior Doctor';
      final docId = widget.appointment.doctorId;
      final notes = _notesController.text.trim();

      // Save Prescription
      int prescriptionCount = 0;
      if (_medicines.isNotEmpty) {
        final presModel = PrescriptionModel(
          prescriptionId:
              FirebaseFirestore.instance.collection('prescriptions').doc().id,
          patientId: widget.appointment.patientId,
          patientName: widget.appointment.patientName,
          doctorId: docId,
          doctorName: docName,
          createdByRole: creatorRole,
          createdByName: docName,
          appointmentId: widget.appointment.appointmentId,
          medicines: _medicines,
          notes: notes,
          createdAt: DateTime.now(),
        );
        await FirebaseFirestore.instance
            .collection('prescriptions')
            .doc(presModel.prescriptionId)
            .set(presModel.toMap());
        prescriptionCount = _medicines.length;
      }

      await FirebaseFirestore.instance
          .collection('appointments')
          .doc(widget.appointment.appointmentId)
          .update({
        'status': 'completed',
        'diagnosis': notes, // maps consultation notes → diagnosis field
        'consultationNotes': notes,
        'completedAt': FieldValue.serverTimestamp(),
        'followUpDate': _followUpDate?.toIso8601String(),
        'reportsUploadedCount': 0,
        'prescriptionCount': prescriptionCount,
        'patientId': widget.appointment.patientId,
        'patientName': widget.appointment.patientName,
        'doctorId': docId,
        'doctorName': docName,
        'creatorId': creatorUid,
        'creatorName': docName,
        'creatorRole': creatorRole,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await HealthTimelineService().logEvent(
        patientId: widget.appointment.patientId,
        eventType: TimelineEventType.appointmentCompleted,
        title: 'Consultation Completed',
        description:
            'Consultation with Dr. $docName completed. Notes: $notes',
        doctorId: docId,
        doctorName: docName,
        sourceDocId: widget.appointment.appointmentId,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Consultation Completed!'),
            backgroundColor: _green,
          ),
        );
        if (widget.onConsultationClosed != null) {
            widget.onConsultationClosed!();
          } else {
            Navigator.pop(context);
          }
        }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _rejectConsultation(String reason) async {
    if (widget.appointment.appointmentId == null) return;

    setState(() => _isLoading = true);
    try {
      final docName = context.read<AppAuthProvider>().appUser?.fullName ??
          widget.appointment.doctorName;
          
      await context.read<AppointmentProvider>().rejectAppointment(
        widget.appointment,
        reason,
        docName,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Consultation Rejected!'),
            backgroundColor: Colors.red,
          ),
        );
        if (widget.onConsultationClosed != null) {
          widget.onConsultationClosed!();
        } else {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Helper builders ────────────────────────────────────────────────────────

  InputDecoration _inputDeco(String hint, {String? label}) {
    return InputDecoration(
      hintText: hint,
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      hintStyle: TextStyle(color: _muted.withValues(alpha: 0.6), fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _border)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _blue, width: 2)),
    );
  }

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4)),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionLabel(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: _blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: _blue, size: 18),
        ),
        const SizedBox(width: 12),
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 17,
                color: _dark,
                letterSpacing: -0.2)),
      ],
    );
  }

  Widget _infoPill(String label, String value, IconData icon,
      {Color? iconColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: _bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor ?? _muted),
          const SizedBox(width: 6),
          Text('$label: ',
              style: TextStyle(fontSize: 12, color: _muted)),
          Text(value,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _dark)),
        ],
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: _dark,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(49),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: _border)),
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: _blue,
            unselectedLabelColor: _muted,
            indicatorColor: _blue,
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            dividerColor: Colors.transparent,
            tabs: const [
              Tab(text: 'Current Consultation'),
              Tab(text: 'Patient History'),
            ],
          ),
        ),
      ),
      leading: widget.isFullScreen
          ? Tooltip(
              message: 'Collapse workspace',
              child: IconButton(
                icon: const Icon(Icons.close_fullscreen_rounded),
                color: _blue,
                onPressed: widget.onToggleFullScreen,
              ),
            )
          : null,
      title: Row(
        children: [
          const Text('Consultation Workspace',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: _dark)),
          if (widget.isFullScreen) ...[
            const SizedBox(width: 16),
            Container(width: 1, height: 20, color: _border),
            const SizedBox(width: 16),
            CircleAvatar(
              radius: 13,
              backgroundColor: _blue.withValues(alpha: 0.12),
              child: Text(
                (widget.appointment.patientAccountName ?? widget.appointment.patientName).isNotEmpty
                    ? (widget.appointment.patientAccountName ?? widget.appointment.patientName)[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _blue),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                widget.appointment.patientAccountName ?? widget.appointment.patientName,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _dark),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border:
                    Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Text(
                'Q-${widget.appointment.queueNumber ?? "N/A"}',
                style: const TextStyle(
                    fontSize: 11,
                    color: Colors.orange,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (widget.isFullScreen) ...[
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _saveConsultation,
              icon: const Icon(Icons.check_circle_outline, size: 15),
              label: const Text('Save & Complete',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ] else if (widget.onToggleFullScreen != null) ...[
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10)),
            child: IconButton(
              icon: const Icon(Icons.open_in_full_rounded),
              color: _blue,
              tooltip: 'Open Full Screen',
              onPressed: widget.onToggleFullScreen,
            ),
          ),
        ],
      ],
    );
  }

  // ── Bottom Action Bar ──────────────────────────────────────────────────────
  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _border)),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, -4)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: widget.onConsultationClosed ??
                () => Navigator.maybePop(context),
            style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14)),
            child: Text('Cancel',
                style: TextStyle(color: _muted, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PatientMedicalRecordScreen(
                    patientId: widget.appointment.patientId,
                    patientName: widget.appointment.patientName,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.history_rounded, size: 17, color: _blue),
            label: const Text('View Patient History',
                style: TextStyle(
                    color: _blue,
                    fontWeight: FontWeight.bold,
                    fontSize: 14)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              side: const BorderSide(color: _blue),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : _saveConsultation,
            icon: const Icon(Icons.check_circle_outline, size: 17),
            label: const Text('Save & Complete',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _isLoading ? null : () {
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
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                      onPressed: () {
                        Navigator.pop(context);
                        _rejectConsultation(reasonController.text.trim());
                      },
                      child: const Text('Reject'),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.cancel_outlined, size: 17),
            label: const Text('Reject',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  // ── Section 2: Premium Patient Card ───────────────────────────────────────
  Widget _buildPatientCard() {
    final appt = widget.appointment;
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: avatar + name + ID + View Profile button
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar with gradient ring
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      _blue.withValues(alpha: 0.6),
                      _blue.withValues(alpha: 0.2)
                    ],
                  ),
                ),
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: _blue.withValues(alpha: 0.1),
                  child: Text(
                    (appt.patientAccountName ?? appt.patientName).isNotEmpty
                        ? (appt.patientAccountName ?? appt.patientName)[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 26),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appt.patientAccountName ?? appt.patientName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                          color: _dark,
                          letterSpacing: -0.4),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Patient ID: ${appt.patientId}',
                      style: TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              // View Full Profile
              ElevatedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          DoctorPatientProfileScreen(appointment: appt)),
                ),
                icon: const Icon(Icons.person_search_rounded, size: 16),
                label: const Text('View Profile',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blue.withValues(alpha: 0.08),
                  foregroundColor: _blue,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),
          Divider(color: _border, height: 1),
          const SizedBox(height: 18),

          // Info pills grid
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _infoPill('Age', '${appt.patientAge ?? "N/A"} yrs',
                  Icons.cake_outlined),
              _infoPill('Gender', appt.patientGender ?? 'N/A',
                  Icons.person_outline),
              _infoPill('Blood Group', appt.patientBloodGroup ?? 'N/A',
                  Icons.bloodtype_outlined,
                  iconColor: Colors.red),
              _infoPill('Phone', appt.patientPhone ?? 'N/A',
                  Icons.phone_outlined),
              _infoPill('Queue', appt.queueNumber ?? 'N/A',
                  Icons.numbers_outlined,
                  iconColor: Colors.orange),
              _infoPill(
                  'Date',
                  '${appt.appointmentDate} • ${appt.appointmentTime}',
                  Icons.calendar_today_outlined),
            ],
          ),
        ],
      ),
    );
  }

  // ── Section 3: Consultation Notes ─────────────────────────────────────────
  Widget _buildNotesSection() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel('Consultation Notes', Icons.edit_note_rounded),
          const SizedBox(height: 16),
          TextFormField(
            controller: _notesController,
            maxLines: null,
            minLines: 7,
            keyboardType: TextInputType.multiline,
            decoration: _inputDeco(
              'Write consultation findings, observations, treatment plan, and follow-up instructions...',
            ),
            validator: (val) =>
                val == null || val.trim().isEmpty ? 'Notes are required' : null,
            style: const TextStyle(
                fontSize: 15, height: 1.6, color: _dark),
          ),
        ],
      ),
    );
  }

  // ── Section 4: Prescription Builder ───────────────────────────────────────
  Widget _buildPrescriptionSection() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionLabel('Prescription', Icons.medication_outlined),
              ElevatedButton.icon(
                onPressed: _showAddMedicineDialog,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add Medicine',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_medicines.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 28),
              decoration: BoxDecoration(
                  color: _bg, borderRadius: BorderRadius.circular(14)),
              child: Column(
                children: [
                  Icon(Icons.medication_outlined,
                      size: 42, color: _muted.withValues(alpha: 0.4)),
                  const SizedBox(height: 10),
                  Text('No medicines prescribed yet.',
                      style: TextStyle(
                          color: _muted,
                          fontWeight: FontWeight.w500,
                          fontSize: 14)),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _medicines.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final med = _medicines[index];
                final freq = [
                  if (med.morning) 'Morning',
                  if (med.afternoon) 'Afternoon',
                  if (med.night) 'Night'
                ].join(' · ');
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                            color: _blue.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.medication,
                            color: _blue, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(med.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: _dark)),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                _pill(med.dosage, Colors.purple),
                                if (freq.isNotEmpty) _pill(freq, _blue),
                                _pill('${med.days} days', _green),
                              ],
                            ),
                            if (med.notes != null &&
                                med.notes!.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(med.notes!,
                                  style: TextStyle(
                                      color: _muted,
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic)),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.redAccent, size: 20),
                        tooltip: 'Remove medicine',
                        onPressed: () =>
                            setState(() => _medicines.removeAt(index)),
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

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700)),
    );
  }

  // ── Section 4.5: Diet Plan ──────────────────────────────────────────────────
  Widget _buildDietPlanSection() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionLabel('Diet Plan (Optional)', Icons.restaurant_rounded),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DietPlanFormScreen(
                        patientId: widget.appointment.patientId,
                        patientName: widget.appointment.patientName,
                        appointmentId: widget.appointment.appointmentId,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Create Diet Plan',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          Text(
            'Creating a diet plan will save it immediately to the patient\'s record.',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ── Section 4.6: Medical Reports ──────────────────────────────────────────────
  Widget _buildMedicalReportsSection() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionLabel('Medical Reports', Icons.picture_as_pdf_rounded),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MedicalReportsScreen(
                        patientId: widget.appointment.patientId,
                        patientName: widget.appointment.patientName,
                        appointmentId: widget.appointment.appointmentId,
                        doctorId: widget.appointment.doctorId,
                        doctorName: widget.appointment.doctorName,
                        isDoctorView: true,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.upload_file_rounded, size: 17),
                label: const Text('Manage Reports',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<MedicalReportModel>>(
            stream: ReportRepository().getReportsStream(widget.appointment.patientId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              final reports = snapshot.data ?? [];
              if (reports.isEmpty) {
                return Text(
                  'No reports found for this patient. Click Manage Reports to view or upload.',
                  style: TextStyle(color: _muted, fontSize: 13),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: reports.length > 3 ? 3 : reports.length, // Show latest 3 inline
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final report = reports[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                      title: Text(report.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${report.category} • ${report.date.day}/${report.date.month}/${report.date.year}'),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ── Section 4.6: Health Graph ──────────────────────────────────────────────────
  Widget _buildHealthGraphSection() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionLabel('Health Graph (Optional)', Icons.ssid_chart_rounded),
              ElevatedButton.icon(
                onPressed: () {
                  HealthGraphDialogs.showCreateGraphDialog(
                    context,
                    patientId: widget.appointment.patientId,
                    patientName: widget.appointment.patientName,
                    service: HealthAnalyticsService(),
                    onGraphCreated: (graph) {
                      HealthGraphDialogs.showAddValueDialog(
                        context,
                        graph: graph,
                        patientId: widget.appointment.patientId,
                        service: HealthAnalyticsService(),
                      );
                    },
                  );
                },
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Create Health Graph',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Create a new health tracking graph for this patient. You can log values for today or past dates.',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ── Section 5: Follow-up Information ──────────────────────────────────────
  Widget _buildFollowUpSection() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _sectionLabel('Follow-up Information', Icons.event_repeat_rounded),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DoctorFollowUpScreen(
                            patientId: widget.appointment.patientId,
                            patientName: widget.appointment.patientName,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.history_rounded, size: 17),
                    label: const Text('View History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _blue,
                      side: const BorderSide(color: _blue),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: _openFollowUpDialog,
                    icon: const Icon(Icons.calendar_month_rounded, size: 17),
                    label: const Text('Schedule Follow-up',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _followUpDate != null 
              ? 'Follow-up scheduled for ${_followUpDate.toString().split(' ')[0]}.'
              : 'No follow-up required at this time.',
            style: TextStyle(color: _muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Future<void> _openFollowUpDialog() async {
    DateTime? selectedDate = _followUpDate ?? DateTime.now().add(const Duration(days: 7));
    TimeOfDay? selectedTime = const TimeOfDay(hour: 10, minute: 30);
    final reasonCtrl = TextEditingController(text: 'Routine Review');
    final notesCtrl = TextEditingController(text: _followUpInstructionsController.text);

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Schedule Follow-up'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.calendar_today, color: _blue),
                      title: const Text('Date'),
                      subtitle: Text(selectedDate!.toString().split(' ')[0]),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate!,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null) setDialogState(() => selectedDate = date);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.access_time, color: _blue),
                      title: const Text('Time'),
                      subtitle: Text(selectedTime!.format(context)),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: selectedTime!,
                        );
                        if (time != null) setDialogState(() => selectedTime = time);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: reasonCtrl,
                      decoration: const InputDecoration(labelText: 'Reason', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Notes', border: OutlineInputBorder()),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    setState(() {
                      _followUpDate = selectedDate;
                      _followUpInstructionsController.text = notesCtrl.text;
                    });
                    
                    // Save to follow_ups collection immediately
                    await FirebaseFirestore.instance.collection('follow_ups').add({
                      'patientId': widget.appointment.patientId,
                      'doctorId': widget.appointment.doctorId,
                      'doctorName': widget.appointment.doctorName,
                      'date': selectedDate!.toIso8601String(),
                      'time': selectedTime!.format(context),
                      'reason': reasonCtrl.text,
                      'notes': notesCtrl.text,
                      'createdAt': FieldValue.serverTimestamp(),
                      'status': 'scheduled',
                    });
                    
                    if (!context.mounted) return;
                    
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Follow-up scheduled & patient notified'), backgroundColor: _green));
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      bottomNavigationBar: _buildBottomBar(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _blue))
          : TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Current Consultation
                Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                    children: [
                      _buildPatientCard(),
                      const SizedBox(height: 20),
                      _buildNotesSection(),
                      const SizedBox(height: 20),
                      _buildPrescriptionSection(),
                      const SizedBox(height: 20),
                      _buildMedicalReportsSection(),
                      const SizedBox(height: 20),
                      _buildDietPlanSection(),
                      const SizedBox(height: 20),
                      _buildHealthGraphSection(),
                      const SizedBox(height: 20),
                      _buildFollowUpSection(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                // Tab 2: Patient History
                _PatientHistoryTab(
                  patientId: widget.appointment.patientId,
                  patientName: widget.appointment.patientName,
                ),
              ],
            ),
    );
  }

  // ── Add Medicine Dialog ────────────────────────────────────────────────────
  void _showAddMedicineDialog() {
    final nameCtrl    = TextEditingController();
    final dosageCtrl  = TextEditingController();
    final daysCtrl    = TextEditingController();
    final notesCtrl   = TextEditingController();
    bool morning = false, afternoon = false, night = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          titlePadding:
              const EdgeInsets.fromLTRB(24, 24, 24, 0),
          contentPadding:
              const EdgeInsets.fromLTRB(24, 16, 24, 0),
          actionsPadding: const EdgeInsets.all(16),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: _blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.medication_outlined,
                    color: _blue, size: 20),
              ),
              const SizedBox(width: 12),
              const Text('Add Medicine',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: _dark)),
            ],
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  TextField(
                    controller: nameCtrl,
                    decoration: _inputDeco('e.g. Paracetamol',
                        label: 'Medicine Name'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dosageCtrl,
                          decoration:
                              _inputDeco('e.g. 500mg', label: 'Dosage'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: daysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: _inputDeco('e.g. 5',
                              label: 'Duration (Days)'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: _inputDeco('e.g. After meals',
                        label: 'Instructions'),
                  ),
                  const SizedBox(height: 20),
                  Text('Frequency',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: _muted)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _border)),
                    child: Column(
                      children: [
                        _freqTile(
                            'Morning',
                            Icons.wb_sunny_outlined,
                            Colors.amber,
                            morning,
                            (v) => setD(() => morning = v!)),
                        Divider(
                            height: 1,
                            color: _border,
                            indent: 16,
                            endIndent: 16),
                        _freqTile(
                            'Afternoon',
                            Icons.wb_cloudy_outlined,
                            Colors.orange,
                            afternoon,
                            (v) => setD(() => afternoon = v!)),
                        Divider(
                            height: 1,
                            color: _border,
                            indent: 16,
                            endIndent: 16),
                        _freqTile(
                            'Night',
                            Icons.nightlight_outlined,
                            _blue,
                            night,
                            (v) => setD(() => night = v!)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel',
                  style: TextStyle(
                      color: _muted, fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty ||
                    dosageCtrl.text.trim().isEmpty ||
                    daysCtrl.text.trim().isEmpty) { return; }
                setState(() {
                  _medicines.add(MedicineModel(
                    name: nameCtrl.text.trim(),
                    dosage: dosageCtrl.text.trim(),
                    days: int.tryParse(daysCtrl.text.trim()) ?? 1,
                    morning: morning,
                    afternoon: afternoon,
                    night: night,
                    notes: notesCtrl.text.trim().isNotEmpty
                        ? notesCtrl.text.trim()
                        : null,
                  ));
                });
                Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
              child: const Text('Add Medicine',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  CheckboxListTile _freqTile(String label, IconData icon, Color color,
      bool value, void Function(bool?) onChanged) {
    return CheckboxListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      title: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w500, color: _dark)),
        ],
      ),
      value: value,
      activeColor: _blue,
      shape: const RoundedRectangleBorder(),
      onChanged: onChanged,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Patient History Tab
// ─────────────────────────────────────────────────────────────────────────────

class _PatientHistoryTab extends StatelessWidget {
  final String patientId;
  final String patientName;

  const _PatientHistoryTab({
    required this.patientId,
    required this.patientName,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 6,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              isScrollable: true,
              labelColor: Color(0xFF2563EB),
              unselectedLabelColor: Color(0xFF64748B),
              indicatorColor: Color(0xFF2563EB),
              tabs: [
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
              children: [
                _buildHealthGraphTab(),
                _buildPrescriptionsTab(context),
                _buildDietPlansTab(context),
                _buildReportsTab(context),
                _buildConsultationNotesTab(context),
                _buildAppointmentsTab(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthGraphTab() {
    return HealthAnalyticsScreen(
      patientId: patientId,
      patientName: patientName,
      hideAppBar: true,
    );
  }

  Widget _buildPrescriptionsTab(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('prescriptions')
          .where('patientId', isEqualTo: patientId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('No prescriptions found.'));
        }
        final list = docs.map((d) => PrescriptionModel.fromFirestore(d)).toList();
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));

        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: list.length,
          itemBuilder: (context, index) {
            final p = list[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF2563EB),
                  child: Icon(Icons.medication, color: Colors.white),
                ),
                title: Text('Prescribed by Dr. ${p.doctorName}'),
                subtitle: Text('${p.createdAt.day}/${p.createdAt.month}/${p.createdAt.year} - ${p.medicines.length} medicines'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PrescriptionDetailScreen(prescription: p),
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

  Widget _buildDietPlansTab(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('diet_wellness_plans')
          .where('patientId', isEqualTo: patientId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('No diet plans found.'));
        }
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
                title: Text('Prescribed by Dr. ${plan.doctorName}'),
                subtitle: Text('${plan.createdAt.day}/${plan.createdAt.month}/${plan.createdAt.year}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DietPlanFormScreen(
                        patientId: patientId,
                        patientName: patientName,
                        existingPlan: plan,
                      ),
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

  Widget _buildReportsTab(BuildContext context) {
    return StreamBuilder<List<MedicalReportModel>>(
      stream: ReportRepository().getReportsStream(patientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        final reports = snapshot.data ?? [];
        if (reports.isEmpty) return const Center(child: Text('No reports found.'));

        return ListView.separated(
          padding: const EdgeInsets.all(24),
          itemCount: reports.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final report = reports[index];
            return Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFF2563EB).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFF2563EB), size: 24),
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
                          Text(report.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF2563EB)), maxLines: 2, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Text('Category: ${report.category}', style: const TextStyle(color: Colors.grey, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildConsultationNotesTab(BuildContext context) {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(patientId),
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
                          child: Text('Prepared For: $patientName', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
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
                    const Text('Diagnosis & Findings:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF2563EB))),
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

  Widget _buildAppointmentsTab(BuildContext context) {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(patientId),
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
          padding: const EdgeInsets.all(24),
          itemCount: appts.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final appt = appts[index];
            return Card(
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16),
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
