import os

# Delete senior_doctor_consultation_screen.dart
screen_to_delete = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_consultation_screen.dart'
if os.path.exists(screen_to_delete):
    os.remove(screen_to_delete)

# Update senior_doctor_dashboard.dart
file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_dashboard.dart'
with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Replace imports
content = content.replace(
    "import 'package:aarogyam/screens/dashboard/senior_doctor_consultation_screen.dart';",
    "import 'package:aarogyam/screens/dashboard/patient_dashboard.dart';"
)

# Replace the navigation logic
old_nav = """Navigator.push(context, MaterialPageRoute(
                                        builder: (_) => SeniorDoctorConsultationScreen(appointment: appt, patient: patient),
                                      ));"""
new_nav = """Navigator.push(context, MaterialPageRoute(
                                        builder: (_) => PatientDashboard(patientId: appt.patientId, consultationMode: true, appointment: appt),
                                      ));"""
content = content.replace(old_nav, new_nav)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Updated senior_doctor_dashboard.dart")
