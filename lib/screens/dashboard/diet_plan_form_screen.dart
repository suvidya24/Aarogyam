import 'package:aarogyam/models/diet_wellness_plan.dart';
import 'package:aarogyam/models/health_timeline_event.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/services/diet_wellness_service.dart';
import 'package:aarogyam/services/health_timeline_service.dart';
import 'package:aarogyam/utils/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class DietPlanFormScreen extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String? appointmentId;

  /// If non-null, this is an update flow.
  final DietWellnessPlan? existingPlan;

  const DietPlanFormScreen({
    super.key,
    required this.patientId,
    required this.patientName,
    this.appointmentId,
    this.existingPlan,
  });

  @override
  State<DietPlanFormScreen> createState() => _DietPlanFormScreenState();
}

class _DietPlanFormScreenState extends State<DietPlanFormScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  late TextEditingController _breakfastCtrl;
  late TextEditingController _lunchCtrl;
  late TextEditingController _snackCtrl;
  late TextEditingController _dinnerCtrl;
  late TextEditingController _waterCtrl;
  late TextEditingController _caloriesCtrl;
  late TextEditingController _specialInstructionsCtrl;
  late TextEditingController _doctorNotesCtrl;

  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));
  DateTime? _followUpDate;

  bool get _isUpdate => widget.existingPlan != null;

  String? _resolvedPatientName;

  @override
  void initState() {
    super.initState();
    _resolvedPatientName = widget.patientName;
    if (_resolvedPatientName == null || _resolvedPatientName == 'Unknown Patient' || _resolvedPatientName!.isEmpty) {
      _fetchPatientName();
    }
    final p = widget.existingPlan;
    _breakfastCtrl = TextEditingController(text: p?.breakfast ?? '');
    _lunchCtrl = TextEditingController(text: p?.lunch ?? '');
    _snackCtrl = TextEditingController(text: p?.snack ?? '');
    _dinnerCtrl = TextEditingController(text: p?.dinner ?? '');
    _waterCtrl = TextEditingController(text: p?.waterIntake ?? '');
    _caloriesCtrl = TextEditingController(text: p?.calories ?? '');
    _specialInstructionsCtrl = TextEditingController(text: p?.specialInstructions ?? '');
    _doctorNotesCtrl = TextEditingController(text: p?.doctorNotes ?? '');

    if (p != null) {
      _startDate = p.startDate;
      _endDate = p.endDate;
      _followUpDate = p.followUpDate;
    }
  }

  @override
  void dispose() {
    _breakfastCtrl.dispose();
    _lunchCtrl.dispose();
    _snackCtrl.dispose();
    _dinnerCtrl.dispose();
    _waterCtrl.dispose();
    _caloriesCtrl.dispose();
    _specialInstructionsCtrl.dispose();
    _doctorNotesCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, {required bool isStart, bool isFollowUp = false}) async {
    final DateTime initialDate = isFollowUp
        ? (_followUpDate ?? _endDate)
        : (isStart ? _startDate : _endDate);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primaryGreen,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isFollowUp) {
          _followUpDate = picked;
        } else if (isStart) {
          _startDate = picked;
          if (_endDate.isBefore(_startDate)) {
            _endDate = _startDate.add(const Duration(days: 30));
          }
        } else {
          _endDate = picked;
        }
      });
    }
  }


  Future<void> _fetchPatientName() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(widget.patientId).get();
      if (doc.exists && mounted) {
        setState(() {
          _resolvedPatientName = doc.data()?['fullName'] ?? 'Unknown Patient';
        });
      }
    } catch (e) {
      // ignore
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final auth = context.read<AppAuthProvider>();
    final doctorId = auth.firebaseUser?.uid ?? '';
    final doctorName = auth.appUser?.fullName ?? 'Doctor';
    final creatorRole = auth.appUser?.role ?? 'Senior Doctor';
    final service = DietWellnessService();
    final timeline = HealthTimelineService();

    try {
      if (_isUpdate) {
        final updated = DietWellnessPlan(
          planId: widget.existingPlan!.planId,
          patientId: widget.patientId,
          patientName: _resolvedPatientName ?? widget.patientName,
          doctorId: doctorId,
          doctorName: doctorName,
          creatorRole: creatorRole,
          creatorName: doctorName,
          appointmentId: widget.appointmentId ?? widget.existingPlan!.appointmentId,
          breakfast: _breakfastCtrl.text.trim(),
          lunch: _lunchCtrl.text.trim(),
          snack: _snackCtrl.text.trim(),
          dinner: _dinnerCtrl.text.trim(),
          waterIntake: _waterCtrl.text.trim(),
          calories: _caloriesCtrl.text.trim().isEmpty ? null : _caloriesCtrl.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
          followUpDate: _followUpDate,
          specialInstructions: _specialInstructionsCtrl.text.trim(),
          doctorNotes: _doctorNotesCtrl.text.trim(),
          createdAt: widget.existingPlan!.createdAt,
        );
        await service.updatePlan(updated);

        await timeline.logEvent(
          patientId: widget.patientId,
          eventType: TimelineEventType.dietPlanUpdated,
          title: 'Diet Plan Updated',
          description: 'Dr. $doctorName updated your diet plan.',
          doctorId: doctorId,
          doctorName: doctorName,
          sourceDocId: widget.existingPlan!.planId,
        );
      } else {
        final plan = DietWellnessPlan(
          planId: '',
          patientId: widget.patientId,
          patientName: _resolvedPatientName ?? widget.patientName,
          doctorId: doctorId,
          doctorName: doctorName,
          creatorRole: creatorRole,
          creatorName: doctorName,
          appointmentId: widget.appointmentId,
          breakfast: _breakfastCtrl.text.trim(),
          lunch: _lunchCtrl.text.trim(),
          snack: _snackCtrl.text.trim(),
          dinner: _dinnerCtrl.text.trim(),
          waterIntake: _waterCtrl.text.trim(),
          calories: _caloriesCtrl.text.trim().isEmpty ? null : _caloriesCtrl.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
          followUpDate: _followUpDate,
          specialInstructions: _specialInstructionsCtrl.text.trim(),
          doctorNotes: _doctorNotesCtrl.text.trim(),
          createdAt: DateTime.now(),
        );
        final newId = await service.createPlan(plan);

        await timeline.logEvent(
          patientId: widget.patientId,
          eventType: TimelineEventType.dietPlanAdded,
          title: 'Diet Plan Added',
          description: 'Dr. $doctorName created a diet plan for you.',
          doctorId: doctorId,
          doctorName: doctorName,
          sourceDocId: newId,
        );
      }

      if (_followUpDate != null) {
        try {
          await FirebaseFirestore.instance.collection('follow_ups').add({
            'patientId': widget.patientId,
            'patientName': _resolvedPatientName ?? widget.patientName,
            'doctorId': doctorId,
            'doctorName': doctorName,
            'doctorRole': creatorRole,
            'department': auth.appUser?.department ?? 'General',
            'date': _followUpDate!.toIso8601String(),
            'followUpDate': _followUpDate!.toIso8601String(),
            'time': 'TBD',
            'reason': 'Diet Plan Follow-up',
            'followUpType': 'Diet Plan Follow-up',
            'notes': 'Please review your recent diet and wellness plan progress.',
            'createdAt': FieldValue.serverTimestamp(),
            'status': 'scheduled',
          });
        } catch (e) {
          debugPrint('Error saving diet plan follow-up: $e');
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isUpdate ? 'Diet plan updated!' : 'Diet plan created!'),
            backgroundColor: AppColors.primaryGreen,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundSoftWhite,
      appBar: AppBar(
        title: Text(_isUpdate ? 'Update Diet Plan' : 'Create Diet Plan', style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoBanner(),
              const SizedBox(height: 24),
              const Text('Meal Plan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
              const SizedBox(height: 16),
              _buildTextField(_breakfastCtrl, 'Breakfast', 'e.g. 2 Boiled eggs, 1 slice toast', Icons.free_breakfast_rounded),
              const SizedBox(height: 12),
              _buildTextField(_lunchCtrl, 'Lunch', 'e.g. Grilled chicken, quinoa', Icons.lunch_dining_rounded),
              const SizedBox(height: 12),
              _buildTextField(_snackCtrl, 'Evening Snack', 'e.g. 1 Apple, almonds', Icons.apple_rounded),
              const SizedBox(height: 12),
              _buildTextField(_dinnerCtrl, 'Dinner', 'e.g. Baked salmon, salad', Icons.dinner_dining_rounded),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildTextField(_waterCtrl, 'Water Intake', 'e.g. 3 Liters', Icons.water_drop_rounded)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildTextField(_caloriesCtrl, 'Calories (Opt)', 'e.g. 2000 kcal', Icons.local_fire_department_rounded, isRequired: false)),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Duration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildDatePicker('Start Date', _startDate, () => _selectDate(context, isStart: true))),
                  const SizedBox(width: 12),
                  Expanded(child: _buildDatePicker('End Date', _endDate, () => _selectDate(context, isStart: false))),
                ],
              ),
              const SizedBox(height: 12),
              _buildDatePicker(
                'Follow-up Date (Optional)',
                _followUpDate,
                () => _selectDate(context, isStart: false, isFollowUp: true),
                isOptional: true,
              ),
              const SizedBox(height: 24),
              const Text('Instructions & Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
              const SizedBox(height: 16),
              _buildTextField(_specialInstructionsCtrl, 'Special Instructions', 'e.g. Chew food slowly', Icons.info_outline_rounded, maxLines: 2),
              const SizedBox(height: 12),
              const SizedBox(height: 12),
              _buildTextField(_doctorNotesCtrl, 'Doctor Remarks', 'e.g. Avoid oily and fried food', Icons.medical_services_rounded, maxLines: 3),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.check_circle_outline_rounded, size: 20),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save Diet Plan',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person, color: AppColors.primaryGreen, size: 20),
              const SizedBox(width: 8),
              Text('Patient: ${widget.patientName}', style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
            ],
          ),
          if (widget.appointmentId != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.event, color: AppColors.primaryGreen, size: 20),
                const SizedBox(width: 8),
                Text('Apt ID: ${widget.appointmentId}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    String hint,
    IconData icon, {
    int maxLines = 1,
    bool isRequired = true,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: isRequired ? (v) => v == null || v.trim().isEmpty ? 'Required' : null : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: maxLines == 1 ? Icon(icon, color: AppColors.primaryGreen) : Padding(
          padding: const EdgeInsets.only(bottom: 30),
          child: Icon(icon, color: AppColors.primaryGreen),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primaryGreen),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildDatePicker(String label, DateTime? date, VoidCallback onTap, {bool isOptional = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_rounded, color: AppColors.primaryGreen, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(
                    date != null ? DateFormat('dd MMM yyyy').format(date) : (isOptional ? 'Not set' : 'Select date'),
                    style: TextStyle(fontWeight: FontWeight.bold, color: date != null ? AppColors.textDark : AppColors.textSecondary),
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
