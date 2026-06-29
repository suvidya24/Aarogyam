import os

files = [
    r'c:\FlutterProject\aarogyam\lib\screens\dashboard\admin_approval_screen.dart',
    r'c:\FlutterProject\aarogyam\lib\screens\dashboard\admin_queue_screen.dart',
    r'c:\FlutterProject\aarogyam\lib\screens\dashboard\admin_patient_records_screen.dart',
]

for file_path in files:
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    # Fix imports
    content = content.replace("import 'package:aarogyam/screens/dashboard/admin_dashboard.dart';", "import 'package:aarogyam/utils/admin_theme.dart';\nimport 'package:flutter_animate/flutter_animate.dart';")
    
    # Replace colors
    content = content.replace("AdminColors.", "AdminTheme.")
    content = content.replace("Color(0xFFF8FAFC)", "AdminTheme.bgStart")
    
    # Simple regex to replace common container decorations
    import re
    # Match standard card decoration block
    pattern = r'BoxDecoration\(\s*color:\s*Colors\.white,\s*borderRadius:\s*BorderRadius\.circular\(16\),\s*border:\s*Border\.all\(color:\s*AdminTheme\.border\),\s*boxShadow:\s*\[\s*BoxShadow\(\s*color:\s*Colors\.black\.withValues\(alpha:\s*0\.[0-9]+\),\s*blurRadius:\s*[0-9]+,\s*offset:\s*const Offset\(0,\s*[0-9]+\),?\s*\),?\s*\],\s*\)'
    content = re.sub(pattern, 'AdminTheme.cardDecoration', content)
    
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)

print("Updated screens successfully.")
