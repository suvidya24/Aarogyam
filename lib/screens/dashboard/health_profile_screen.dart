import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/utils/app_colors.dart';
import '../../models/health_timeline_event.dart';
import '../../services/health_timeline_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

// ─── Predefined option lists ──────────────────────────────────────────────────
const List<String> _kMedicalAlertOptions = [
  'Diabetic',
  'Hypertension',
  'Heart Patient',
  'Asthma',
  'Allergy Risk',
  'Epilepsy',
  'Thyroid Disorder',
  'Kidney Disease',
];

const List<String> _kFamilyHistoryOptions = [
  'Diabetes',
  'Heart Disease',
  'Blood Pressure',
  'Cancer',
  'Stroke',
  'Kidney Disease',
  'Mental Illness',
  'Asthma',
];

const List<String> _kBloodGroups = [
  'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-',
];

const List<String> _kRelationships = [
  'Father', 'Mother', 'Brother', 'Sister', 'Spouse',
  'Son', 'Daughter', 'Friend', 'Other',
];

// ─── Alert chip colours ───────────────────────────────────────────────────────
Color _alertChipColor(String alert) {
  switch (alert) {
    case 'Diabetic':        return const Color(0xFFEF4444);
    case 'Hypertension':    return const Color(0xFFF97316);
    case 'Heart Patient':   return const Color(0xFFEC4899);
    case 'Asthma':          return const Color(0xFF8B5CF6);
    case 'Allergy Risk':    return const Color(0xFFF59E0B);
    case 'Epilepsy':        return const Color(0xFF6366F1);
    case 'Thyroid Disorder':return const Color(0xFF14B8A6);
    case 'Kidney Disease':  return const Color(0xFF0EA5E9);
    default:                return AppColors.primaryGreen;
  }
}

Color _familyChipColor(String item) {
  switch (item) {
    case 'Diabetes':        return const Color(0xFFEF4444);
    case 'Heart Disease':   return const Color(0xFFEC4899);
    case 'Blood Pressure':  return const Color(0xFFF97316);
    case 'Cancer':          return const Color(0xFF6366F1);
    case 'Stroke':          return const Color(0xFF8B5CF6);
    case 'Kidney Disease':  return const Color(0xFF0EA5E9);
    case 'Mental Illness':  return const Color(0xFFF59E0B);
    case 'Asthma':          return const Color(0xFF14B8A6);
    default:                return AppColors.secondaryTeal;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class HealthProfileScreen extends StatefulWidget {
  const HealthProfileScreen({super.key});

  @override
  State<HealthProfileScreen> createState() => _HealthProfileScreenState();
}

class _HealthProfileScreenState extends State<HealthProfileScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  bool _isEditing = false;

  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  // ── Emergency Contact ─────────────────────────────────────────
  late TextEditingController _ecNameCtrl;
  late TextEditingController _ecNumberCtrl;
  String? _selectedRelationship;

  // ── Health Information ────────────────────────────────────────
  String? _selectedBloodGroup;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _allergiesCtrl;
  late TextEditingController _chronicCtrl;
  late TextEditingController _medicationsCtrl;

  // ── Medical Alerts ────────────────────────────────────────────
  List<String> _selectedAlerts = [];

  // ── Family Medical History ────────────────────────────────────
  List<String> _selectedFamily = [];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeIn);
    _animCtrl.forward();

    _initControllers();
  }

  void _initControllers() {
    final user = context.read<AppAuthProvider>().appUser;

    _ecNameCtrl       = TextEditingController(text: user?.emergencyContactName ?? '');
    _ecNumberCtrl     = TextEditingController(text: user?.emergencyContactNumber ?? '');
    _selectedRelationship = user?.relationship;

    _selectedBloodGroup = user?.bloodGroup;
    _heightCtrl       = TextEditingController(text: user?.height?.toStringAsFixed(0) ?? '');
    _weightCtrl       = TextEditingController(text: user?.weight?.toStringAsFixed(0) ?? '');
    _allergiesCtrl    = TextEditingController(text: user?.allergies ?? '');
    _chronicCtrl      = TextEditingController(text: user?.chronicDiseases ?? '');
    _medicationsCtrl  = TextEditingController(text: user?.currentMedications ?? '');

    _selectedAlerts = List<String>.from(user?.medicalAlerts ?? []);
    _selectedFamily = List<String>.from(user?.familyMedicalHistory ?? []);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _ecNameCtrl.dispose();
    _ecNumberCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _allergiesCtrl.dispose();
    _chronicCtrl.dispose();
    _medicationsCtrl.dispose();
    super.dispose();
  }

  // ── Save to Firestore ─────────────────────────────────────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isSaving = false);
      return;
    }

    // Capture provider reference before any awaits to avoid async gap lint.
    final authProvider = context.read<AppAuthProvider>();

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        // Emergency Contact
        'emergencyContactName':   _ecNameCtrl.text.trim(),
        'emergencyContactNumber': _ecNumberCtrl.text.trim(),
        'relationship':           _selectedRelationship ?? '',
        // Health Information
        'bloodGroup':        _selectedBloodGroup ?? '',
        'height':            double.tryParse(_heightCtrl.text.trim()),
        'weight':            double.tryParse(_weightCtrl.text.trim()),
        'allergies':         _allergiesCtrl.text.trim(),
        'chronicDiseases':   _chronicCtrl.text.trim(),
        'currentMedications':_medicationsCtrl.text.trim(),
        // Lists
        'medicalAlerts':        _selectedAlerts,
        'familyMedicalHistory': _selectedFamily,
      });

      await authProvider.refreshUser();

      await HealthTimelineService().logEvent(
        patientId: uid,
        eventType: TimelineEventType.emergencyInfoUpdated,
        title: 'Health Profile Updated',
        description: 'Health information and emergency contacts were updated.',
        sourceDocId: uid,
      );

      if (mounted) {
        setState(() => _isEditing = false);
        _showToast('Health profile saved successfully!', Colors.green);
      }
    } catch (e) {
      if (mounted) _showToast('Error saving: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showToast(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AppAuthProvider>();
    final user      = auth.appUser;
    final fbUser    = auth.firebaseUser;

    if (user == null || fbUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.backgroundSoftWhite,
      appBar: AppBar(
        title: const Text(
          'Health Profile',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              tooltip: 'Edit Profile',
              onPressed: () => setState(() => _isEditing = true),
            )
          else
            TextButton(
              onPressed: () {
                _initControllers();
                setState(() => _isEditing = false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Stack(
          children: [
            Form(
              key: _formKey,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── Emergency Summary Card ────────────────────────────
                    _buildEmergencySummaryCard(user, fbUser),
                    const SizedBox(height: 24),

                    // ─── Section 6: Hospital Use Information (top) ─────────
                    _buildSectionTitle('Hospital Use Information', Icons.local_hospital_outlined, const Color(0xFF0EA5E9)),
                    const SizedBox(height: 10),
                    _buildHospitalInfoCard(user, fbUser),
                    const SizedBox(height: 24),

                    // ─── Section 1: Emergency Contact ──────────────────────
                    _buildSectionTitle('Emergency Contact', Icons.emergency_rounded, const Color(0xFFEF4444)),
                    const SizedBox(height: 10),
                    _buildEmergencyContactCard(),
                    const SizedBox(height: 24),

                    // ─── Section 2: Health Information ─────────────────────
                    _buildSectionTitle('Health Information', Icons.favorite_border_rounded, const Color(0xFFEC4899)),
                    const SizedBox(height: 10),
                    _buildHealthInfoCard(),
                    const SizedBox(height: 24),

                    // ─── Section 3: Medical Alerts ─────────────────────────
                    _buildSectionTitle('Medical Alerts', Icons.warning_amber_rounded, const Color(0xFFF59E0B)),
                    const SizedBox(height: 10),
                    _buildMedicalAlertsCard(),
                    const SizedBox(height: 24),

                    // ─── Section 5: Family Medical Information ─────────────
                    _buildSectionTitle('Family Medical History', Icons.people_alt_outlined, const Color(0xFF8B5CF6)),
                    const SizedBox(height: 10),
                    _buildFamilyHistoryCard(),
                    const SizedBox(height: 32),

                    // ─── Save Button ───────────────────────────────────────
                    if (_isEditing)
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving ? null : _save,
                          icon: const Icon(Icons.save_rounded, size: 20),
                          label: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text(
                                  'Save Health Profile',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryGreen,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),

            // Loading overlay
            if (_isSaving)
              Container(
                color: Colors.black.withValues(alpha: 0.08),
                child: const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryGreen),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ================================================================
  // SECTION 4 — EMERGENCY SUMMARY CARD
  // ================================================================
  Widget _buildEmergencySummaryCard(user, User fbUser) {
    final hasEmergency = (user.emergencyContactName?.isNotEmpty ?? false);
    final alertsText = _selectedAlerts.isEmpty ? 'None' : _selectedAlerts.join(', ');
    final allergiesText = (user.allergies?.isNotEmpty ?? false) ? user.allergies! : 'None';
    final bloodGroup = user.bloodGroup?.isNotEmpty == true ? user.bloodGroup! : 'Not Set';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEF4444), Color(0xFFB91C1C)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEF4444).withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.health_and_safety_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EMERGENCY PROFILE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      'For Medical Personnel',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 1,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          // Data rows
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _buildEmergencyRow(Icons.bloodtype_rounded, 'Blood Group', bloodGroup),
                const SizedBox(height: 12),
                _buildEmergencyRow(
                  Icons.person_pin_rounded,
                  'Emergency Contact',
                  hasEmergency ? user.emergencyContactName! : 'Not Set',
                ),
                const SizedBox(height: 12),
                _buildEmergencyRow(
                  Icons.phone_rounded,
                  'Phone',
                  (user.emergencyContactNumber?.isNotEmpty ?? false)
                      ? user.emergencyContactNumber!
                      : 'Not Set',
                ),
                const SizedBox(height: 12),
                _buildEmergencyRow(Icons.no_food_rounded, 'Allergies', allergiesText),
                const SizedBox(height: 12),
                _buildEmergencyRow(Icons.warning_rounded, 'Medical Alerts', alertsText),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white70, size: 16),
        const SizedBox(width: 10),
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  // ================================================================
  // SECTION 6 — HOSPITAL USE INFORMATION
  // ================================================================
  Widget _buildHospitalInfoCard(user, User fbUser) {
    final patientId = user.patientId ?? 'Not Assigned';
    final registrationDate = fbUser.metadata.creationTime != null
        ? DateFormat('dd MMM yyyy').format(fbUser.metadata.creationTime!)
        : 'Unknown';

    return _buildCard(
      child: Column(
        children: [
          Row(
            children: [
              _iconBox(Icons.badge_outlined, const Color(0xFF0EA5E9)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Patient ID', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(
                      patientId,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: patientId));
                  _showToast('Patient ID copied!', AppColors.primaryGreen);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0EA5E9).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF0EA5E9).withValues(alpha: 0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.copy_rounded, size: 14, color: Color(0xFF0EA5E9)),
                      SizedBox(width: 4),
                      Text('Copy', style: TextStyle(fontSize: 12, color: Color(0xFF0EA5E9), fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          _divider(),
          Row(
            children: [
              _iconBox(Icons.calendar_today_rounded, const Color(0xFF0EA5E9)),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Registration Date', style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(registrationDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text('Read Only', style: TextStyle(fontSize: 11, color: Colors.grey)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SECTION 1 — EMERGENCY CONTACT
  // ================================================================
  Widget _buildEmergencyContactCard() {
    return _buildCard(
      child: Column(
        children: [
          _buildTextField(
            controller: _ecNameCtrl,
            label: 'Emergency Contact Name',
            icon: Icons.person_outline_rounded,
            iconColor: const Color(0xFFEF4444),
            isRequired: true,
            hint: 'e.g. Sonal Shinde',
          ),
          _buildTextField(
            controller: _ecNumberCtrl,
            label: 'Contact Number',
            icon: Icons.phone_outlined,
            iconColor: const Color(0xFFEF4444),
            keyboardType: TextInputType.phone,
            isRequired: true,
            hint: 'e.g. 9876543210',
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Contact number is required.';
              if (v.trim().length < 10) return 'Enter a valid phone number.';
              return null;
            },
          ),
          _buildDropdown(
            label: 'Relationship',
            icon: Icons.people_outline_rounded,
            iconColor: const Color(0xFFEF4444),
            items: _kRelationships,
            value: _selectedRelationship,
            onChanged: (v) => setState(() => _selectedRelationship = v),
            hint: 'Select relationship',
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SECTION 2 — HEALTH INFORMATION
  // ================================================================
  Widget _buildHealthInfoCard() {
    return _buildCard(
      child: Column(
        children: [
          _buildDropdown(
            label: 'Blood Group',
            icon: Icons.bloodtype_outlined,
            iconColor: const Color(0xFFEC4899),
            items: _kBloodGroups,
            value: _selectedBloodGroup,
            onChanged: (v) => setState(() => _selectedBloodGroup = v),
            hint: 'Select blood group',
          ),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _heightCtrl,
                  label: 'Height (cm)',
                  icon: Icons.height_rounded,
                  iconColor: const Color(0xFFEC4899),
                  keyboardType: TextInputType.number,
                  hint: 'e.g. 182',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _weightCtrl,
                  label: 'Weight (kg)',
                  icon: Icons.monitor_weight_outlined,
                  iconColor: const Color(0xFFEC4899),
                  keyboardType: TextInputType.number,
                  hint: 'e.g. 90',
                ),
              ),
            ],
          ),
          _buildTextField(
            controller: _allergiesCtrl,
            label: 'Allergies',
            icon: Icons.no_food_outlined,
            iconColor: const Color(0xFFEC4899),
            hint: 'e.g. None / Penicillin',
            maxLines: 2,
          ),
          _buildTextField(
            controller: _chronicCtrl,
            label: 'Chronic Diseases',
            icon: Icons.local_hospital_outlined,
            iconColor: const Color(0xFFEC4899),
            hint: 'e.g. None / Diabetes',
            maxLines: 2,
          ),
          _buildTextField(
            controller: _medicationsCtrl,
            label: 'Current Medications',
            icon: Icons.medication_outlined,
            iconColor: const Color(0xFFEC4899),
            hint: 'e.g. Vitamin D / Metformin',
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  // ================================================================
  // SECTION 3 — MEDICAL ALERTS
  // ================================================================
  Widget _buildMedicalAlertsCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isEditing && _selectedAlerts.isEmpty)
            const Text(
              'No medical alerts added.',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            )
          else if (!_isEditing)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _selectedAlerts.map((alert) {
                final color = _alertChipColor(alert);
                return _buildDisplayChip(alert, color);
              }).toList(),
            )
          else ...[
            const Text(
              'Select all that apply:',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kMedicalAlertOptions.map((alert) {
                final selected = _selectedAlerts.contains(alert);
                final color = _alertChipColor(alert);
                return _buildSelectableChip(
                  label: alert,
                  selected: selected,
                  color: color,
                  onTap: () => setState(() {
                    if (selected) {
                      _selectedAlerts.remove(alert);
                    } else {
                      _selectedAlerts.add(alert);
                    }
                  }),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ================================================================
  // SECTION 5 — FAMILY MEDICAL HISTORY
  // ================================================================
  Widget _buildFamilyHistoryCard() {
    return _buildCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isEditing && _selectedFamily.isEmpty)
            const Text(
              'No family medical history added.',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            )
          else if (!_isEditing)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _selectedFamily.map((item) {
                final color = _familyChipColor(item);
                return _buildDisplayChip(item, color);
              }).toList(),
            )
          else ...[
            const Text(
              'Select family history (if applicable):',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kFamilyHistoryOptions.map((item) {
                final selected = _selectedFamily.contains(item);
                final color = _familyChipColor(item);
                return _buildSelectableChip(
                  label: item,
                  selected: selected,
                  color: color,
                  onTap: () => setState(() {
                    if (selected) {
                      _selectedFamily.remove(item);
                    } else {
                      _selectedFamily.add(item);
                    }
                  }),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ================================================================
  // REUSABLE WIDGETS
  // ================================================================

  Widget _buildSectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: child,
    );
  }

  Widget _iconBox(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 18),
    );
  }

  Widget _divider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Divider(height: 1, color: Colors.grey.withValues(alpha: 0.15)),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required Color iconColor,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool isRequired = false,
    String? hint,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        enabled: _isEditing,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator ??
            (isRequired
                ? (v) {
                    if (v == null || v.trim().isEmpty) return '$label is required.';
                    return null;
                  }
                : null),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: _isEditing ? iconColor : Colors.grey, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: iconColor, width: 2),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          filled: !_isEditing,
          fillColor: Colors.grey.shade50,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required IconData icon,
    required Color iconColor,
    required List<String> items,
    required String? value,
    required ValueChanged<String?> onChanged,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        // ignore: deprecated_member_use
        value: value,
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: _isEditing ? onChanged : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon, color: _isEditing ? iconColor : Colors.grey, size: 20),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: iconColor, width: 2),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          filled: !_isEditing,
          fillColor: Colors.grey.shade50,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
        disabledHint: Text(value ?? '', style: const TextStyle(color: Colors.black87)),
      ),
    );
  }

  Widget _buildSelectableChip({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.3),
            width: selected ? 0 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(Icons.check_rounded, size: 14, color: Colors.white),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDisplayChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}
