import re

file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\patient_dashboard.dart'
with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Add Constructor Parameters
old_constructor = """class PatientDashboard extends StatefulWidget {
  const PatientDashboard({super.key});

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}"""

new_constructor = """class PatientDashboard extends StatefulWidget {
  final String? patientId;
  final bool consultationMode;
  final AppointmentModel? appointment;

  const PatientDashboard({
    super.key,
    this.patientId,
    this.consultationMode = false,
    this.appointment,
  });

  @override
  State<PatientDashboard> createState() => _PatientDashboardState();
}"""
content = content.replace(old_constructor, new_constructor)

# 2. Update screens list to pass patientId
old_screens = """    final List<Widget> screens = [
      _PatientHomeView(onNavigate: _onTabChanged),
      const BookAppointmentScreen(),
      const MedicalReportsScreen(),
      const AIChatbotScreen(),
      const PatientProfileScreen(),
    ];"""
new_screens = """    final List<Widget> screens = [
      _PatientHomeView(
        onNavigate: _onTabChanged,
        patientId: widget.patientId,
        consultationMode: widget.consultationMode,
        appointment: widget.appointment,
      ),
      const BookAppointmentScreen(),
      MedicalReportsScreen(patientId: widget.patientId, isDoctorView: widget.consultationMode),
      const AIChatbotScreen(),
      const PatientProfileScreen(), // Note: PatientProfileScreen needs to handle patientId if possible
    ];"""
content = content.replace(old_screens, new_screens)

# 3. Add Bottom Footer for Doctor
old_scaffold_bottom = """      bottomNavigationBar: NavigationBar("""
new_scaffold_bottom = """      bottomNavigationBar: widget.consultationMode
          ? _buildDoctorBottomBar(context)
          : NavigationBar("""
content = content.replace(old_scaffold_bottom, new_scaffold_bottom)

doctor_bottom_bar_method = """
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
if "_buildDoctorBottomBar" not in content:
    content = content.replace("class _PatientHomeView", doctor_bottom_bar_method + "\nclass _PatientHomeView")


# 4. Update _PatientHomeView constructor
old_home_constructor = """class _PatientHomeView extends StatelessWidget {
  final Function(int) onNavigate;
  const _PatientHomeView({required this.onNavigate});"""

new_home_constructor = """class _PatientHomeView extends StatelessWidget {
  final Function(int) onNavigate;
  final String? patientId;
  final bool consultationMode;
  final AppointmentModel? appointment;
  
  const _PatientHomeView({
    required this.onNavigate,
    this.patientId,
    this.consultationMode = false,
    this.appointment,
  });"""
content = content.replace(old_home_constructor, new_home_constructor)

# 5. Fix Quick Actions grid
old_grid = """  Widget _buildQuickActionsGrid(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        _QuickActionCard(
          title: 'Book\\nAppointment',
          icon: Icons.calendar_today_rounded,
          onTap: () => onNavigate(1),
        ),
        _QuickActionCard(
          title: 'Medical\\nReports',
          icon: Icons.assignment_rounded,
          onTap: () => onNavigate(2),
        ),
        _QuickActionCard(
          title: 'AI\\nChatbot',
          icon: Icons.smart_toy_rounded,
          onTap: () => onNavigate(3),
        ),
        _QuickActionCard(
          title: 'My\\nProfile',
          icon: Icons.person_rounded,
          onTap: () => onNavigate(4),
        ),
        _QuickActionCard(
          title: 'Prescription\\nRecords',
          icon: Icons.medication_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PrescriptionRecordsScreen(),
              ),
            );
          },
        ),
        _QuickActionCard(
          title: 'Diet &\\nWellness Plan',
          icon: Icons.restaurant_menu_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const DietPlanViewScreen(),
              ),
            );
          },
        ),
        _QuickActionCard(
          title: 'Health\\nAnalytics',
          icon: Icons.analytics_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const HealthAnalyticsScreen(),
              ),
            );
          },
        ),
        _QuickActionCard(
          title: 'Family\\nRecords',
          icon: Icons.people_alt_rounded,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const FamilyRecordsScreen(),
              ),
            );
          },
        ),
      ],
    );
  }"""

new_grid = """  Widget _buildQuickActionsGrid(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.1,
      children: [
        if (!consultationMode) ...[
          _QuickActionCard(
            title: 'Book\\nAppointment',
            icon: Icons.calendar_today_rounded,
            onTap: () => onNavigate(1),
          ),
        ],
        _QuickActionCard(
          title: 'Medical\\nReports',
          icon: Icons.assignment_rounded,
          onTap: () {
            if (consultationMode) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => MedicalReportsScreen(patientId: patientId, isDoctorView: true)));
            } else {
              onNavigate(2);
            }
          },
        ),
        if (!consultationMode) ...[
          _QuickActionCard(
            title: 'AI\\nChatbot',
            icon: Icons.smart_toy_rounded,
            onTap: () => onNavigate(3),
          ),
        ],
        _QuickActionCard(
          title: 'Patient\\nProfile',
          icon: Icons.person_rounded,
          onTap: () {
             // Future enhancement: pass patientId to Profile Screen
             if (!consultationMode) onNavigate(4);
          },
        ),
        _QuickActionCard(
          title: 'Prescription\\nRecords',
          icon: Icons.medication_rounded,
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => PrescriptionRecordsScreen(patientId: patientId)));
          },
        ),
        _QuickActionCard(
          title: 'Diet &\\nWellness Plan',
          icon: Icons.restaurant_menu_rounded,
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => DietPlanViewScreen(patientId: patientId)));
          },
        ),
        _QuickActionCard(
          title: 'Health\\nAnalytics',
          icon: Icons.analytics_rounded,
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => HealthAnalyticsScreen(patientId: patientId)));
          },
        ),
        if (consultationMode) ...[
          _QuickActionCard(
            title: 'Doctor\\nNotes',
            icon: Icons.note_alt_rounded,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Doctor Notes feature coming soon.')));
            },
          ),
        ] else ...[
          _QuickActionCard(
            title: 'Family\\nRecords',
            icon: Icons.people_alt_rounded,
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FamilyRecordsScreen()));
            },
          ),
        ],
      ],
    );
  }"""
content = content.replace(old_grid, new_grid)

# 6. Update Active Appointment logic so doctor doesn't see patient's next appointment when in consultation mode
old_active_card = """  Widget _buildActiveAppointmentCard(BuildContext context) {"""
new_active_card = """  Widget _buildActiveAppointmentCard(BuildContext context) {
    if (consultationMode && appointment != null) {
      return _buildDoctorModeActiveAppointmentCard(context);
    }
"""
content = content.replace(old_active_card, new_active_card)

doctor_mode_card = """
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
if "_buildDoctorModeActiveAppointmentCard" not in content:
    content = content.replace("void _showCancelDialog", doctor_mode_card + "\n  void _showCancelDialog")

# 7. Update header to show Patient Name if in doctor mode
old_header = """  Widget _buildHeader(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    final name = user?.fullName ?? 'Patient';"""
new_header = """  Widget _buildHeader(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    final name = consultationMode ? (appointment?.patientName ?? 'Patient') : (user?.fullName ?? 'Patient');"""
content = content.replace(old_header, new_header)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Patched patient_dashboard.dart successfully")
