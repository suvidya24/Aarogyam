import re

file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_patient_details_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

content = content.replace(
    "category: 'General',",
    "category: 'General',\n          createdAt: DateTime.now(),"
)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Patch applied to MedicalReportModel.")
