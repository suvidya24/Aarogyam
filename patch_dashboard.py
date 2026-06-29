import re

file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_dashboard.dart'
with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Add import
if "import 'package:aarogyam/screens/dashboard/completed_appointments_screen.dart';" not in content:
    content = content.replace(
        "import 'package:aarogyam/screens/dashboard/hospital_management_screen.dart';",
        "import 'package:aarogyam/screens/dashboard/hospital_management_screen.dart';\nimport 'package:aarogyam/screens/dashboard/completed_appointments_screen.dart';"
    )

# Update sidebar
if "SidebarItem(label: 'Completed Appointments', icon: Icons.history_rounded)," not in content:
    content = content.replace(
        "SidebarItem(label: 'Prescriptions', icon: Icons.history_edu_rounded),",
        "SidebarItem(label: 'Prescriptions', icon: Icons.history_edu_rounded),\n    SidebarItem(label: 'Completed Appointments', icon: Icons.history_rounded),"
    )

# Map sidebar index to tab index
# Since we inserted 'Completed Appointments' at index 5, the following shift:
# Old: 5 => 3, 6 => 4, 7 => 4
# We will create a new _buildContent tab for it.
# Let's add a new tab index: 6 -> CompletedAppointmentsScreen
# Let's replace _mapSidebarIndexToTab entirely to be safe
old_map = """  int _mapSidebarIndexToTab(int i) {
    return switch (i) {
      0 => 0,
      1 => 1,
      2 => 2,
      3 => 2,
      4 => 5, // Map Prescriptions to a new tab or module index
      5 => 3,
      6 => 4,
      7 => 4,
      _ => 0,
    };
  }"""
new_map = """  int _mapSidebarIndexToTab(int i) {
    return switch (i) {
      0 => 0,
      1 => 1,
      2 => 2,
      3 => 2,
      4 => 5, // Map Prescriptions
      5 => 6, // Completed Appointments
      6 => 3, // AI Insights
      7 => 4, // Profile
      8 => 4, // Settings
      _ => 0,
    };
  }"""
if old_map in content:
    content = content.replace(old_map, new_map)

# Add logic for _tab == 6 in _buildContent
tab_6_logic = """    if (_tab == 6) {
      return const CompletedAppointmentsScreen();
    }"""
if tab_6_logic not in content:
    content = content.replace(
        "if (_tab == 5) {\n      return const PrescriptionRecordsScreen();\n    }",
        "if (_tab == 5) {\n      return const PrescriptionRecordsScreen();\n    }\n\n    if (_tab == 6) {\n      return const CompletedAppointmentsScreen();\n    }"
    )

# Replace Record Sync card
old_card = """        _ActionCard(
          title: 'Record Sync',
          icon: Icons.sync_rounded,
          color: Colors.teal,
        ),"""
new_card = """        _ActionCard(
          title: 'Completed Appointments',
          icon: Icons.task_alt_rounded,
          color: const Color(0xFF00C853), // Green Medical Gradient
          onTap: () {
             Navigator.push(context, MaterialPageRoute(builder: (_) => const CompletedAppointmentsScreen()));
          },
        ),"""
content = content.replace(old_card, new_card)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Patched senior_doctor_dashboard.dart")
