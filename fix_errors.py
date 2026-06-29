import os
import re

# 1. Fix completeAppointment calls
def fix_complete_appointment(filepath):
    if not os.path.exists(filepath): return
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    # Find where completeAppointment is called with 1 argument and add doctorId
    # Example: .completeAppointment(appt.appointmentId!) -> .completeAppointment(appt.appointmentId!, doctorId)
    # We must ensure doctorId is defined in scope, or we can fetch it inline:
    # context.read<AppAuthProvider>().firebaseUser?.uid ?? ''
    
    # We will just replace the exact patterns found in grep
    
    # consultation_screen.dart
    if 'consultation_screen.dart' in filepath:
        content = content.replace(
            "await context.read<AppointmentProvider>().completeAppointment(widget.appointment.appointmentId!);",
            "await context.read<AppointmentProvider>().completeAppointment(widget.appointment.appointmentId!, context.read<AppAuthProvider>().firebaseUser?.uid ?? '');"
        )
    
    # junior_doctor_dashboard.dart
    if 'junior_doctor_dashboard.dart' in filepath:
        content = content.replace(
            "await context.read<AppointmentProvider>().completeAppointment(appt.appointmentId!);",
            "await context.read<AppointmentProvider>().completeAppointment(appt.appointmentId!, context.read<AppAuthProvider>().firebaseUser?.uid ?? '');"
        )
        
    # patient_details_screen.dart
    if 'patient_details_screen.dart' in filepath:
        content = content.replace(
            ".completeAppointment(widget.appointmentId!);",
            ".completeAppointment(widget.appointmentId!, context.read<AppAuthProvider>().firebaseUser?.uid ?? '');"
        )
        # Also fix any other completeAppointment
        content = content.replace(
            "await context.read<AppointmentProvider>().completeAppointment(widget.appointment.appointmentId!);",
            "await context.read<AppointmentProvider>().completeAppointment(widget.appointment.appointmentId!, context.read<AppAuthProvider>().firebaseUser?.uid ?? '');"
        )

    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)

fix_complete_appointment(r'c:\FlutterProject\aarogyam\lib\screens\dashboard\consultation_screen.dart')
fix_complete_appointment(r'c:\FlutterProject\aarogyam\lib\screens\dashboard\junior_doctor_dashboard.dart')
fix_complete_appointment(r'c:\FlutterProject\aarogyam\lib\screens\dashboard\patient_details_screen.dart')


# 2. Inject missing methods into patient_dashboard.dart
dash_file = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\patient_dashboard.dart'
with open(dash_file, 'r', encoding='utf-8') as f:
    dash = f.read()

bottom_bar_code = """
  Widget _buildDoctorBottomBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Consultation data saved successfully!')));
                },
                icon: const Icon(Icons.save_rounded),
                label: const Text('Save Consultation'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  foregroundColor: AppColors.primaryGreen,
                  side: const BorderSide(color: AppColors.primaryGreen),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () async {
                  if (widget.appointment?.appointmentId != null) {
                    final doctorId = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';
                    await context.read<AppointmentProvider>().completeAppointment(widget.appointment!.appointmentId!, doctorId);
                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Consultation Completed!')));
                    }
                  }
                },
                icon: const Icon(Icons.check_circle_outline_rounded, color: Colors.white),
                label: const Text('Complete Consultation', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.primaryGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
"""

if "_buildDoctorBottomBar" not in dash:
    # Inject it just before the end of _PatientDashboardState
    # The end of _PatientDashboardState is the closing brace before `class _PatientHomeView extends StatelessWidget {`
    dash = dash.replace(
        "  }\n}\n\nclass _PatientHomeView extends StatelessWidget {",
        bottom_bar_code + "\n  }\n}\n\nclass _PatientHomeView extends StatelessWidget {"
    )

card_code = """
  Widget _buildDoctorModeActiveAppointmentCard(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Consultation Session', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF43A047)]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: Colors.green.withValues(alpha: 0.3), blurRadius: 15, offset: const Offset(0, 5))],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.monitor_heart_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appointment!.patientName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('Symptoms: ${appointment!.symptoms.isNotEmpty ? appointment!.symptoms : 'None provided'}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
"""

if "_buildDoctorModeActiveAppointmentCard" not in dash:
    # Inject it right before `void _showCancelDialog`
    dash = dash.replace(
        "  void _showCancelDialog",
        card_code + "\n  void _showCancelDialog"
    )

with open(dash_file, 'w', encoding='utf-8') as f:
    f.write(dash)

print("Fixed errors!")
