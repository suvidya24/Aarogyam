import re

file_path = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_patient_details_screen.dart'
with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# 1. Update _completeVisit to show confirmation dialog
new_complete_visit = """  Future<void> _completeVisit() async {
    final doctorId = widget.appointment.doctorId;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.medical_information_rounded, color: Colors.green),
            SizedBox(width: 8),
            Text('Complete Patient Consultation', style: TextStyle(fontSize: 18)),
          ],
        ),
        content: const Text(
          'Are you sure you want to complete this appointment?\\n\\n'
          'The following data will be saved:\\n'
          '• Prescription\\n'
          '• Medical Notes\\n'
          '• Uploaded Reports\\n'
          '• Diet Plan\\n'
          '• Health Analytics\\n'
          '• Consultation History'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              if (widget.appointment.appointmentId != null) {
                await context.read<AppointmentProvider>().completeAppointment(widget.appointment.appointmentId!, doctorId);
              }
              _logTimelineEvent(TimelineEventType.appointmentCompleted, "Visit Completed", "Consultation completed by Dr. ${widget.appointment.doctorName}.");
              if (mounted) {
                Navigator.pop(context); // Close screen
              }
            },
            child: const Text('Complete Consultation'),
          ),
        ],
      ),
    );
  }"""

old_complete_visit = """  Future<void> _completeVisit() async {
    if (widget.appointment.appointmentId != null) {
      await context.read<AppointmentProvider>().updateStatus(widget.appointment.appointmentId!, 'completed');
    }
    _logTimelineEvent(TimelineEventType.appointmentCompleted, "Visit Completed", "Consultation completed by Dr. ${widget.appointment.doctorName}.");
    if (mounted) {
      Navigator.pop(context);
    }
  }"""

if old_complete_visit in content:
    content = content.replace(old_complete_visit, new_complete_visit)

# 2. Remove AppBar action button
old_app_bar_actions = """        actions: [
          ElevatedButton.icon(
            onPressed: _completeVisit,
            icon: const Icon(Icons.check_circle_rounded, size: 18),
            label: const Text('Complete Visit'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(width: 16),
        ],"""
new_app_bar_actions = """        actions: [
          const SizedBox(width: 16),
        ],"""
if old_app_bar_actions in content:
    content = content.replace(old_app_bar_actions, new_app_bar_actions)

# 3. Add bottomNavigationBar
old_scaffold_bottom = """      body: TabBarView(
        controller: _tabController,
        children: ["""
new_scaffold_bottom = """      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -4))],
        ),
        child: AnimatedCompleteButton(onPressed: _completeVisit),
      ),
      body: TabBarView(
        controller: _tabController,
        children: ["""
if "AnimatedCompleteButton" not in content:
    content = content.replace(old_scaffold_bottom, new_scaffold_bottom)

# 4. Add AnimatedCompleteButton widget
animated_button_code = """
class AnimatedCompleteButton extends StatefulWidget {
  final VoidCallback onPressed;
  const AnimatedCompleteButton({super.key, required this.onPressed});

  @override
  State<AnimatedCompleteButton> createState() => _AnimatedCompleteButtonState();
}

class _AnimatedCompleteButtonState extends State<AnimatedCompleteButton> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _scale = Tween<double>(begin: 1.0, end: 1.02).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF43A047)]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.green.withValues(alpha: 0.4),
              blurRadius: 12,
              spreadRadius: 2,
            )
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: widget.onPressed,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 24),
                SizedBox(width: 12),
                Text(
                  'Complete Consultation',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
"""
if "class AnimatedCompleteButton" not in content:
    content += animated_button_code

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Patched senior_doctor_patient_details_screen.dart")
