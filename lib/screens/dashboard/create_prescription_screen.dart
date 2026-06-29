import 'package:aarogyam/models/medicine_model.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/providers/prescription_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

class CreatePrescriptionScreen extends StatefulWidget {
  final String? patientId; // Optional - pre-fill patient
  final String? patientName; // Optional - pre-fill patient name
  final String? appointmentId; // Optional - link to appointment

  const CreatePrescriptionScreen({
    super.key,
    this.patientId,
    this.patientName,
    this.appointmentId,
  });

  @override
  State<CreatePrescriptionScreen> createState() =>
      _CreatePrescriptionScreenState();
}

class _CreatePrescriptionScreenState extends State<CreatePrescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _doctorController = TextEditingController();
  final _notesController = TextEditingController();
  final _ageController = TextEditingController();

  String _selectedGender = 'Male';
  String _selectedBloodGroup = 'A+';

  final DateTime _selectedDate = DateTime.now();
  DateTime? _followUpDate;
  final List<MedicineModel> _medicines = [];

  @override
  void initState() {
    super.initState();
    // Pre-fill patient name if provided
    if (widget.patientName != null && widget.patientName!.isNotEmpty && widget.patientName != 'Unknown Patient') {
      _titleController.text = widget.patientName!;
    } else if (widget.patientId != null) {
      _fetchPatientName(widget.patientId!);
    }
    
    // Load patient data if patientId is provided
    if (widget.patientId != null) {
      _loadPatientData();
    }
    
    // Auto-fill doctor name
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AppAuthProvider>();
      if (mounted) {
        setState(() {
          _doctorController.text = auth.appUser?.fullName ?? auth.firebaseUser?.displayName ?? '';
        });
      }
    });
  }

  Future<void> _fetchPatientName(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _titleController.text = doc.data()?['fullName'] ?? 'Unknown Patient';
        });
      }
    } catch (e) {
      // ignore
    }
  }
  Future<void> _loadPatientData() async {
    try {
      if (widget.appointmentId != null) {
        final apptDoc = await FirebaseFirestore.instance
            .collection('appointments')
            .doc(widget.appointmentId)
            .get();
        if (apptDoc.exists && mounted) {
          final data = apptDoc.data() as Map<String, dynamic>;
          if (data['patientName'] != null) {
            setState(() {
              _titleController.text = data['patientName'];
            });
          }
        }
      } else {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(widget.patientId)
            .get();
        
        if (doc.exists && mounted) {
          final data = doc.data() as Map<String, dynamic>;
          setState(() {
            if (data['fullName'] != null && _titleController.text.isEmpty) {
              _titleController.text = data['fullName'];
            }
            if (data['age'] != null) {
              _ageController.text = data['age'].toString();
            }
            if (data['gender'] != null) {
              _selectedGender = data['gender'];
            }
            if (data['bloodGroup'] != null) {
              _selectedBloodGroup = data['bloodGroup'];
            }
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading patient data: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _doctorController.dispose();
    _notesController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  void _addMedicine() {
    setState(() {
      _medicines.add(
        MedicineModel(
          name: '',
          dosage: '', // Used for instructions in this context
          days: 1,
          morning: true,
          afternoon: false,
          night: true,
        ),
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_medicines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one medicine')),
      );
      return;
    }

    final auth = context.read<AppAuthProvider>();
    final authenticatedPatientUid = widget.patientId ?? auth.firebaseUser?.uid ?? '';
    final doctorId = auth.firebaseUser?.uid ?? '';

    // Concatenate extra info into notes since model is fixed
    final String clinicalNotes =
        """
${_notesController.text}
---
Patient Age: ${_ageController.text}
Gender: $_selectedGender
Blood Group: $_selectedBloodGroup
""";

    final docRef = FirebaseFirestore.instance.collection('prescriptions').doc();

    final authProvider = context.read<AppAuthProvider>();
    final authUser = authProvider.appUser;
    
    final prescription = PrescriptionModel(
      prescriptionId: docRef.id,
      patientId: authenticatedPatientUid,
      patientName: _titleController.text.trim().isNotEmpty ? _titleController.text.trim() : (widget.patientName ?? 'Unknown Patient'),
      doctorId: doctorId,
      doctorName: _doctorController.text,
      createdByRole: authUser?.role ?? 'Senior Doctor',
      createdByName: authUser?.fullName ?? _doctorController.text,
      appointmentId: widget.appointmentId,
      medicines: _medicines,
      notes: clinicalNotes,
      createdAt: DateTime.now(),
    );

    debugPrint("Saving Prescription");
    debugPrint("Patient UID: $authenticatedPatientUid");
    debugPrint("Appointment UID: ${widget.appointmentId}");

    await context.read<PrescriptionProvider>().addPrescription(prescription);
    
    if (_followUpDate != null) {
      try {
        await FirebaseFirestore.instance.collection('follow_ups').add({
          'patientId': authenticatedPatientUid,
          'patientName': prescription.patientName,
          'doctorId': doctorId,
          'doctorName': _doctorController.text,
          'doctorRole': authUser?.role ?? 'Senior Doctor',
          'department': authUser?.department ?? 'General',
          'date': _followUpDate!.toIso8601String(),
          'followUpDate': _followUpDate!.toIso8601String(),
          'time': 'TBD',
          'reason': 'Prescription Follow-up',
          'followUpType': 'Prescription Follow-up',
          'notes': 'Please review the prescribed medications.',
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'scheduled',
        });
      } catch (e) {
        debugPrint('Error saving follow-up: $e');
      }
    }
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prescription saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Create Prescription',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
            ),
          ),
        ),
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildHeaderInfo(),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPatientSection(),
                    const SizedBox(height: 24),
                    _buildDoctorSection(),
                    const SizedBox(height: 24),
                    _buildMedicineTable(),
                    const SizedBox(height: 24),
                    _buildBottomSection(),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomSheet: _buildSaveButton(),
    );
  }

  Widget _buildHeaderInfo() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Date',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              Text(
                DateFormat('dd MMM yyyy').format(_selectedDate),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Prescription ID',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              Text(
                'PRE-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0D9488),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPatientSection() {
    return _SectionCard(
      title: 'Patient Information',
      icon: Icons.person_outline_rounded,
      child: Column(
        children: [
          TextFormField(
            controller: _titleController,
            readOnly: true,
            decoration: _inputDecoration('Patient Full Name'),
            validator: (v) => v!.isEmpty ? 'Name required' : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration('Age'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDropdown(
                  'Gender',
                  ['Male', 'Female', 'Other'],
                  _selectedGender,
                  (v) {
                    setState(() => _selectedGender = v!);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildDropdown(
            'Blood Group',
            ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'],
            _selectedBloodGroup,
            (v) {
              setState(() => _selectedBloodGroup = v!);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorSection() {
    return _SectionCard(
      title: 'Doctor Information',
      icon: Icons.medical_information_outlined,
      child: Column(
        children: [
          TextFormField(
            controller: _doctorController,
            readOnly: true,
            decoration: _inputDecoration('Doctor Name').copyWith(
              fillColor: Colors.grey.shade100,
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildMedicineTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Medicines',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E293B),
              ),
            ),
            TextButton.icon(
              onPressed: _addMedicine,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Add Medicine'),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF0D9488),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_medicines.isEmpty)
          _buildEmptyMedicines()
        else
          ..._medicines.asMap().entries.map((e) => _buildMedicineRow(e.key)),
      ],
    );
  }

  Widget _buildEmptyMedicines() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Icon(
            Icons.medication_outlined,
            size: 48,
            color: Colors.grey.shade300,
          ),
          const SizedBox(height: 8),
          const Text(
            'No medicines added yet',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineRow(int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 5),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  decoration: _inputDecoration(
                    'Medicine Name',
                  ).copyWith(fillColor: Colors.transparent),
                  onChanged: (v) => _medicines[index].name = v,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () => setState(() => _medicines.removeAt(index)),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              _TimingBox(
                label: 'M',
                active: _medicines[index].morning,
                onTap: (v) => setState(() => _medicines[index].morning = v),
              ),
              _TimingBox(
                label: 'A',
                active: _medicines[index].afternoon,
                onTap: (v) => setState(() => _medicines[index].afternoon = v),
              ),
              _TimingBox(
                label: 'N',
                active: _medicines[index].night,
                onTap: (v) => setState(() => _medicines[index].night = v),
              ),
              const Spacer(),
              SizedBox(
                width: 80,
                child: TextFormField(
                  keyboardType: TextInputType.number,
                  decoration: _inputDecoration('Days').copyWith(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onChanged: (v) =>
                      _medicines[index].days = int.tryParse(v) ?? 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildDropdown(
                  'Food',
                  ['After Food', 'Before Food', 'With Food'],
                  'After Food',
                  (v) {},
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextFormField(
                  decoration: _inputDecoration(
                    'Instructions (e.g. Take with water)',
                  ),
                  onChanged: (v) => _medicines[index].dosage = v,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSection() {
    return _SectionCard(
      title: 'Additional Details',
      icon: Icons.note_alt_outlined,
      child: Column(
        children: [
          TextFormField(
            controller: _notesController,
            maxLines: 3,
            decoration: _inputDecoration('Doctor Notes'),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Next Follow-Up Date'),
            subtitle: Text(
              _followUpDate == null
                  ? 'Not set'
                  : DateFormat('dd MMM yyyy').format(_followUpDate!),
            ),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) setState(() => _followUpDate = date);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0D9488),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
          onPressed: context.watch<PrescriptionProvider>().isLoading
              ? null
              : _save,
          child: context.watch<PrescriptionProvider>().isLoading
              ? const CircularProgressIndicator(color: Colors.white)
              : const Text(
                  'Save Prescription',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF1F5F9),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }

  Widget _buildDropdown(
    String label,
    List<String> items,
    String value,
    Function(String?) onChanged,
  ) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: _inputDecoration(label),
      items: items
          .map((i) => DropdownMenuItem(value: i, child: Text(i)))
          .toList(),
      onChanged: onChanged,
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: const Color(0xFF0D9488)),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          child,
        ],
      ),
    );
  }
}

class _TimingBox extends StatelessWidget {
  final String label;
  final bool active;
  final Function(bool) onTap;
  const _TimingBox({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onTap(!active),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 40,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF0D9488) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? Colors.transparent : Colors.grey.shade300,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : Colors.grey.shade600,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
