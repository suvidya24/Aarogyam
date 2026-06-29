import os
import re

# 1. Fix patient_dashboard.dart
patient_dash_file = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\patient_dashboard.dart'
if os.path.exists(patient_dash_file):
    with open(patient_dash_file, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # Remove _buildDoctorBottomBar reference
    content = re.sub(
        r'bottomNavigationBar:\s*widget\.consultationMode\s*\?\s*_buildDoctorBottomBar\(context\)\s*:\s*NavigationBar\(',
        'bottomNavigationBar: NavigationBar(',
        content
    )
    
    # Remove _buildDoctorModeActiveAppointmentCard reference
    content = re.sub(
        r'if\s*\(consultationMode\s*&&\s*appointment\s*!=\s*null\)\s*\{\s*return\s*_buildDoctorModeActiveAppointmentCard\(context\);\s*\}',
        '',
        content
    )
    
    with open(patient_dash_file, 'w', encoding='utf-8') as f:
        f.write(content)


# 2. Add AuthProvider import to screens
def add_import(filepath):
    if not os.path.exists(filepath): return
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
        
    import_stmt = "import 'package:aarogyam/providers/auth_provider.dart';"
    if import_stmt not in content:
        # Find first import and insert before it
        content = re.sub(r'(import .*?;)', r'\1\n' + import_stmt, content, count=1)
        
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(content)

add_import(r'c:\FlutterProject\aarogyam\lib\screens\dashboard\consultation_screen.dart')
add_import(r'c:\FlutterProject\aarogyam\lib\screens\dashboard\junior_doctor_dashboard.dart')
add_import(r'c:\FlutterProject\aarogyam\lib\screens\dashboard\patient_details_screen.dart')

print("All errors fixed!")
