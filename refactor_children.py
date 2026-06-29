import re
import os

def refactor_medical_reports():
    file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\medical_reports_screen.dart'
    if not os.path.exists(file_path): return
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # It already has patientId parameter, let's fix the uid usage
    # old: final uid = context.watch<AppAuthProvider>().firebaseUser?.uid;
    # new: final uid = widget.patientId ?? context.watch<AppAuthProvider>().firebaseUser?.uid;
    content = content.replace(
        "final uid = context.watch<AppAuthProvider>().firebaseUser?.uid;",
        "final uid = widget.patientId ?? context.watch<AppAuthProvider>().firebaseUser?.uid;"
    )
    content = content.replace(
        "final uid = context.read<AppAuthProvider>().firebaseUser?.uid;",
        "final uid = widget.patientId ?? context.read<AppAuthProvider>().firebaseUser?.uid;"
    )
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)
    print("Refactored medical_reports_screen.dart")

def refactor_prescription_records():
    file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\prescription_records_screen.dart'
    if not os.path.exists(file_path): return
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    if "final String? patientId;" not in content:
        # Add constructor params
        content = content.replace(
            "class PrescriptionRecordsScreen extends StatefulWidget {\n  const PrescriptionRecordsScreen({super.key});",
            "class PrescriptionRecordsScreen extends StatefulWidget {\n  final String? patientId;\n  const PrescriptionRecordsScreen({super.key, this.patientId});"
        )
    
    content = content.replace(
        "final uid = context.watch<AppAuthProvider>().firebaseUser?.uid ?? '';",
        "final uid = widget.patientId ?? context.watch<AppAuthProvider>().firebaseUser?.uid ?? '';"
    )
    content = content.replace(
        "final uid = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';",
        "final uid = widget.patientId ?? context.read<AppAuthProvider>().firebaseUser?.uid ?? '';"
    )
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)
    print("Refactored prescription_records_screen.dart")

def refactor_diet_plan():
    file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\diet_plan_view_screen.dart'
    if not os.path.exists(file_path): return
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    if "final String? patientId;" not in content:
        content = content.replace(
            "class DietPlanViewScreen extends StatefulWidget {\n  const DietPlanViewScreen({super.key});",
            "class DietPlanViewScreen extends StatefulWidget {\n  final String? patientId;\n  const DietPlanViewScreen({super.key, this.patientId});"
        )

    content = content.replace(
        "final uid = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';",
        "final uid = widget.patientId ?? context.read<AppAuthProvider>().firebaseUser?.uid ?? '';"
    )
    content = content.replace(
        "final uid = context.watch<AppAuthProvider>().firebaseUser?.uid ?? '';",
        "final uid = widget.patientId ?? context.watch<AppAuthProvider>().firebaseUser?.uid ?? '';"
    )
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)
    print("Refactored diet_plan_view_screen.dart")

def refactor_health_analytics():
    file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\health_analytics_screen.dart'
    if not os.path.exists(file_path): return
    with open(file_path, 'r', encoding='utf-8') as f:
        content = f.read()

    if "final String? patientId;" not in content:
        content = content.replace(
            "class HealthAnalyticsScreen extends StatefulWidget {\n  const HealthAnalyticsScreen({super.key});",
            "class HealthAnalyticsScreen extends StatefulWidget {\n  final String? patientId;\n  const HealthAnalyticsScreen({super.key, this.patientId});"
        )

    content = content.replace(
        "final uid = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';",
        "final uid = widget.patientId ?? context.read<AppAuthProvider>().firebaseUser?.uid ?? '';"
    )
    content = content.replace(
        "final uid = context.watch<AppAuthProvider>().firebaseUser?.uid ?? '';",
        "final uid = widget.patientId ?? context.watch<AppAuthProvider>().firebaseUser?.uid ?? '';"
    )
    with open(file_path, 'w', encoding='utf-8') as f:
        f.write(content)
    print("Refactored health_analytics_screen.dart")

if __name__ == "__main__":
    refactor_medical_reports()
    refactor_prescription_records()
    refactor_diet_plan()
    refactor_health_analytics()
