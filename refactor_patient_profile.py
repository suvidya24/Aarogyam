import os

file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\patient_profile_screen.dart'
if not os.path.exists(file_path):
    print("Not found")
    exit(0)

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

if "final String? patientId;" not in content:
    content = content.replace(
        "class PatientProfileScreen extends StatefulWidget {\n  const PatientProfileScreen({super.key});",
        "class PatientProfileScreen extends StatefulWidget {\n  final String? patientId;\n  const PatientProfileScreen({super.key, this.patientId});"
    )

content = content.replace(
    "final uid = context.read<AppAuthProvider>().firebaseUser?.uid;",
    "final uid = widget.patientId ?? context.read<AppAuthProvider>().firebaseUser?.uid;"
)
content = content.replace(
    "final uid = context.watch<AppAuthProvider>().firebaseUser?.uid;",
    "final uid = widget.patientId ?? context.watch<AppAuthProvider>().firebaseUser?.uid;"
)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

# Update PatientDashboard to pass the parameter
dash_file = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\patient_dashboard.dart'
with open(dash_file, 'r', encoding='utf-8') as f:
    dash = f.read()
dash = dash.replace(
    "const PatientProfileScreen(), // Note: PatientProfileScreen needs to handle patientId if possible",
    "PatientProfileScreen(patientId: widget.patientId),"
)
with open(dash_file, 'w', encoding='utf-8') as f:
    f.write(dash)

print("Updated PatientProfileScreen")
