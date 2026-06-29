import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/providers/appointment_provider.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:aarogyam/theme/patient_theme.dart';
import 'package:aarogyam/utils/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/screens/dashboard/patient_dashboard.dart';

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({super.key});

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {

  int? _selectedDoctorIndex;
  DateTime? _selectedDate = DateTime.now();
  final _patientNameController = TextEditingController();
  final _symptomsController = TextEditingController();
  final _ageController = TextEditingController();
  String? _selectedGender;
  String? _selectedBloodGroup;
  // Store selected doctor data for appointment booking
  Map<String, dynamic>? _selectedDoctor;

  @override
  void dispose() {
    _patientNameController.dispose();
    _symptomsController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  final List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'O+',
    'O-',
    'AB+',
    'AB-',
    'Don\'t Know',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PatientTheme.pageBg,
      appBar: AppBar(
        title: const Text(
          'Book Appointment',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: PatientTheme.primaryGradient),
        ),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Patient Details'),
            const SizedBox(height: 12),
            _buildPatientDetailsCard(),
            const SizedBox(height: 24),
            _buildSectionTitle('Select Doctor'),
            const SizedBox(height: 12),
            _buildDoctorList(),
            const SizedBox(height: 24),
            _buildSectionTitle('Appointment Date'),
            const SizedBox(height: 12),
            _buildDatePicker(),
            const SizedBox(height: 24),
            _buildSectionTitle('Symptoms / Health Issues'),
            const SizedBox(height: 12),
            _buildTextField(label: 'Describe your symptoms (Optional)', icon: Icons.health_and_safety_outlined, controller: _symptomsController),
            const SizedBox(height: 32),
            SafeArea(top: false, child: _buildBookButton()),
            const SizedBox(height: 40),
            _buildSectionTitle('Appointment History'),
            const SizedBox(height: 12),
            _buildAppointmentHistory(),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: _selectedDate ?? DateTime.now(),
          firstDate: DateTime.now(),
          lastDate: DateTime.now().add(const Duration(days: 30)),
        );
        if (date != null) setState(() => _selectedDate = date);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_month, color: PatientTheme.primaryTealStart),
            const SizedBox(width: 12),
            Text(_selectedDate == null ? 'Select Date' : DateFormat('dd MMM yyyy').format(_selectedDate!)),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentHistory() {
    final uid = context.watch<AppAuthProvider>().firebaseUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<List<AppointmentModel>>(
      stream: context.watch<AppointmentProvider>().getPatientHistoryStream(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'History Error:\n${snapshot.error}',
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        
        final appointments = snapshot.data ?? [];
        if (appointments.isEmpty) {
          return const Center(
            child: Text(
              'No appointment history found',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: appointments.length,
          itemBuilder: (context, index) {
            final appt = appointments[index];

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                leading: const Icon(Icons.history_toggle_off_rounded, color: PatientTheme.primaryTealStart),
                title: Text(appt.doctorName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${appt.appointmentDate} • ${appt.queueNumber ?? appt.appointmentTime}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: appt.getStatusColor().withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        appt.status,
                        style: TextStyle(
                          color: appt.getStatusColor(),
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
                      onPressed: () => _showDeleteDialog(context, appt),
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

  void _showDeleteDialog(BuildContext context, AppointmentModel appointment) {
    final isActive = appointment.status.toLowerCase() == 'pending' || appointment.status.toLowerCase() == 'approved';
    final title = isActive ? 'Delete Appointment?' : 'Delete Appointment History?';
    final content = isActive 
        ? 'This appointment is currently active.\n\nDeleting this history will also cancel your current appointment and remove it from doctor/admin queues.\n\nDo you want to continue?'
        : 'This action cannot be undone.';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: isActive ? const Text('No') : const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (appointment.appointmentId == null) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error: Invalid Appointment ID')));
                return;
              }
              await context.read<AppointmentProvider>().deleteAppointment(appointment.appointmentId!);
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(isActive ? 'Yes, Delete' : 'Delete', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: PatientTheme.textPrimary,
      ),
    );
  }

  Widget _buildPatientDetailsCard() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: PatientTheme.primaryTealStart.withValues(alpha: 0.1)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildTextField(label: 'Full Name', icon: Icons.person_outline, controller: _patientNameController),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _ageController,
                    label: 'Age',
                    icon: Icons.cake_outlined,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: _inputDecoration('Gender', Icons.wc_rounded),
                    items: ['Male', 'Female', 'Other']
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedGender = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: _inputDecoration(
                'Blood Group',
                Icons.bloodtype_outlined,
              ),
              items: _bloodGroups
                  .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedBloodGroup = v),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: context.watch<AppointmentProvider>().doctorsStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
            ),
            child: const Center(
              child: Text(
                'No doctors available',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          );
        }

        final doctors = snapshot.data!;
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: doctors.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final doctor = doctors[index];
            final isSelected = _selectedDoctorIndex == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isSelected ? PatientTheme.primaryTealStart : Colors.transparent,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: InkWell(
                onTap: (AppUser.fromMap({...doctor, 'uid': doctor['uid'] ?? ''}).dynamicAvailabilityStatus == 'Available') 
                  ? () => setState(() {
                      _selectedDoctorIndex = index;
                      _selectedDoctor = doctor;
                    })
                  : null,
                borderRadius: BorderRadius.circular(22),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.mintHighlight,
                        child: doctor['profileImage'] != null &&
                                (doctor['profileImage'] as String).isNotEmpty
                            ? ClipOval(
                                child: Image.network(
                                  doctor['profileImage'] as String,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(Icons.person,
                                        color: PatientTheme.primaryTealStart);
                                  },
                                ),
                              )
                            : const Icon(Icons.person,
                                color: PatientTheme.primaryTealStart),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dr. ${doctor['fullName'] ?? 'Unknown'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${doctor['specialization'] ?? 'General Physician'} • ${doctor['experience'] ?? '0'} yrs Exp.',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Builder(
                                  builder: (context) {
                                    final appUser = AppUser.fromMap({...doctor, 'uid': doctor['uid'] ?? ''});
                                    final status = appUser.dynamicAvailabilityStatus;
                                    Color statusColor;
                                    if (status == 'Available') {
                                      statusColor = Colors.green;
                                    } else if (status == 'Booking Closed') {
                                      statusColor = Colors.orange;
                                    } else {
                                      statusColor = Colors.red;
                                    }

                                    return Row(
                                      children: [
                                        Icon(Icons.circle, color: statusColor, size: 10),
                                        Text(
                                          ' $status',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: statusColor,
                                          ),
                                        ),
                                      ],
                                    );
                                  }
                                ),
                                const Spacer(),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: PatientTheme.primaryTealStart,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }



  Widget _buildBookButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.brandGradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () async {
            final auth = context.read<AppAuthProvider>();
            final enteredName = _patientNameController.text.trim();
            final enteredAge = _ageController.text.trim();
            if (enteredName.isEmpty || enteredAge.isEmpty || _selectedGender == null || _selectedBloodGroup == null) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all patient details.')));
              return;
            }
            if (_selectedDoctorIndex == null || _selectedDate == null) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select doctor and date.')));
              return;
            }
            if (_selectedDoctor != null) {
              final appUser = AppUser.fromMap({..._selectedDoctor!, 'uid': _selectedDoctor!['uid'] ?? ''});
              if (appUser.dynamicAvailabilityStatus != 'Available') {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This doctor is currently unavailable for new bookings.')));
                return;
              }
            }

            final currentUid = auth.firebaseUser!.uid;
            debugPrint('DEBUG: Current Patient UID: $currentUid');
            debugPrint('DEBUG: Appointment Patient UID: $currentUid');

            final appointment = AppointmentModel(
              patientId: auth.firebaseUser!.uid,
              patientName: enteredName,
              patientAccountName: auth.appUser?.fullName ?? 'Unknown',
              patientDisplayName: enteredName,
              patientEmail: auth.appUser?.email,
              patientPhone: auth.appUser?.mobileNumber,
              patientAge: enteredAge,
              patientGender: _selectedGender,
              patientBloodGroup: _selectedBloodGroup,
              doctorId: _selectedDoctor?['uid'] ?? '',
              doctorName: 'Dr. ${_selectedDoctor?['fullName'] ?? 'Unknown'}',
              doctorRole: _selectedDoctor?['subRole'] ?? 'Senior Doctor',
              appointmentDate: DateFormat('yyyy-MM-dd').format(_selectedDate!),
              appointmentTime: 'Queue Based',
              symptoms: _symptomsController.text,
              status: 'pending',
            );

            try {
              final queueNumber = await context.read<AppointmentProvider>().bookAppointment(appointment);
              _showSuccessDialog(
                queueNumber: queueNumber,
                doctorName: appointment.doctorName,
                date: DateFormat('dd MMM yyyy').format(_selectedDate!),
                status: appointment.status,
              );
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }
          },
          child: const Text(
            'Book Appointment',
            style: TextStyle(
              fontSize: 18,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  void _showSuccessDialog({
    required String queueNumber,
    required String doctorName,
    required String date,
    required String status,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline_rounded,
              color: PatientTheme.primaryTealStart,
              size: 80,
            ),
            const SizedBox(height: 16),
            const Text(
              'Appointment Booked Successfully',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildDialogDetailRow('Doctor:', doctorName),
            _buildDialogDetailRow('Date:', date),
            _buildDialogDetailRow('Queue Number:', queueNumber.replaceAll('Queue ', '')),
            _buildDialogDetailRow('Status:', status == 'pending' ? 'Pending Approval' : status),
            const SizedBox(height: 16),
            const Text(
              'Please arrive 10 minutes before your appointment.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: PatientTheme.primaryTealStart,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.pop(context); // Close dialog
                // Navigate back to the home tab (PatientDashboard)
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const PatientDashboard()),
                  (route) => false,
                );
              },
              child: const Text(
                'Back to Home',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDialogDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
          Expanded(flex: 3, child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: PatientTheme.primaryTealStart),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: PatientTheme.primaryTealStart),
      ),
      filled: true,
      fillColor: Colors.grey.withValues(alpha: 0.05),
    );
  }

  Widget _buildTextField({
    required String label,
    required IconData icon,
    TextEditingController? controller,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: _inputDecoration(label, icon),
    );
  }
}
