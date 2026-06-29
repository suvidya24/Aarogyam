import os
import re

old_file = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_patient_details_screen.dart'
new_file = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_consultation_screen.dart'

# Rename the file if it exists
if os.path.exists(old_file):
    os.rename(old_file, new_file)

# 1. Update senior_doctor_consultation_screen.dart
with open(new_file, 'r', encoding='utf-8') as f:
    content = f.read()

content = content.replace('SeniorDoctorPatientDetailsScreen', 'SeniorDoctorConsultationScreen')
content = content.replace('_SeniorDoctorPatientDetailsScreenState', '_SeniorDoctorConsultationScreenState')

with open(new_file, 'w', encoding='utf-8') as f:
    f.write(content)

# 2. Update senior_doctor_dashboard.dart
dashboard_file = r'c:\FlutterProject\aarogyam\lib\screens\dashboard\senior_doctor_dashboard.dart'
with open(dashboard_file, 'r', encoding='utf-8') as f:
    dashboard_content = f.read()

# Replace imports
dashboard_content = dashboard_content.replace(
    "import 'package:aarogyam/screens/dashboard/senior_doctor_patient_details_screen.dart';",
    "import 'package:aarogyam/screens/dashboard/senior_doctor_consultation_screen.dart';"
)

# Replace class references
dashboard_content = dashboard_content.replace('SeniorDoctorPatientDetailsScreen', 'SeniorDoctorConsultationScreen')

# Rewrite the buttons in the Current Appointments card
# Let's find the Row containing the buttons.
# We will use regex to replace the Row(mainAxisAlignment: MainAxisAlignment.end, children: [...]) block.

old_buttons_pattern = r"Row\(\s*mainAxisAlignment:\s*MainAxisAlignment\.end,\s*children:\s*\[\s*OutlinedButton\.icon\([\s\S]*?// Log timeline event"

new_buttons = """Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF1565C0)]),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    if (userSnap.hasData && userSnap.data!.exists) {
                                      final userMap = userSnap.data!.data() as Map<String, dynamic>;
                                      userMap['uid'] = userSnap.data!.id;
                                      final patient = AppUser.fromMap(userMap);
                                      Navigator.push(context, MaterialPageRoute(
                                        builder: (_) => SeniorDoctorConsultationScreen(appointment: appt, patient: patient),
                                      ));
                                    }
                                  },
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.medical_information_rounded, color: Colors.white, size: 20),
                                      SizedBox(width: 8),
                                      Text('Start Consultation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF43A047)]),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [BoxShadow(color: Colors.green.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    final doctorId = context.read<AppAuthProvider>().firebaseUser?.uid ?? '';
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Row(
                                          children: [
                                            Icon(Icons.check_circle_rounded, color: Colors.green),
                                            SizedBox(width: 8),
                                            Text('Complete Consultation', style: TextStyle(fontSize: 18)),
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
                                              Navigator.pop(context);
                                              if (appt.appointmentId != null) {
                                                await context.read<AppointmentProvider>().completeAppointment(appt.appointmentId!, doctorId);
                                              }
                                              final event = HealthTimelineEvent(
                                                eventId: '',
                                                patientId: appt.patientId,
                                                eventType: TimelineEventType.appointmentCompleted,
                                                title: "Visit Completed",
                                                description: "Consultation completed by Dr. ${appt.doctorName}.",
                                                createdAt: DateTime.now(),
                                                doctorId: appt.doctorId,
                                                doctorName: appt.doctorName,
                                                sourceDocId: appt.appointmentId,
                                              );
                                              FirebaseFirestore.instance.collection('health_timeline').add(event.toMap());
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Visit marked as completed!')));
                                              }
                                            },
                                            child: const Text('Complete Consultation'),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                                      SizedBox(width: 8),
                                      Text('Complete Consultation', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      // Log timeline event"""

# It's a bit tricky to replace because of the long block, let's use re.sub with care.
# The `old_buttons_pattern` ends at `// Log timeline event`. We replace up to that.
dashboard_content = re.sub(old_buttons_pattern, new_buttons + " // Log timeline event", dashboard_content)

# Remove the trailing code from the old ElevatedButton block that got left behind
# Specifically:
#                                 final event = HealthTimelineEvent(
#                                   ...
#                                 }
#                             },
#                             icon: const Icon(Icons.check_circle_rounded, size: 18),
#                             label: const Text('Complete Visit'),
#                             style: ElevatedButton.styleFrom(
#                               backgroundColor: Colors.green,
#                               foregroundColor: Colors.white,
#                               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
#                             ),
#                           ),
#                         ],
#                       ),
# We will just use string replacement for the leftover chunk since regex might be brittle.
leftover = """                                  final event = HealthTimelineEvent(
                                    eventId: '',
                                    patientId: appt.patientId,
                                    eventType: TimelineEventType.appointmentCompleted,
                                    title: "Visit Completed",
                                    description: "Consultation completed by Dr. ${appt.doctorName}.",
                                    createdAt: DateTime.now(),
                                    doctorId: appt.doctorId,
                                    doctorName: appt.doctorName,
                                    sourceDocId: appt.appointmentId,
                                  );
                                  FirebaseFirestore.instance.collection('health_timeline').add(event.toMap());
                                  
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Visit marked as completed!')));
                                  }
                                }
                            },
                            icon: const Icon(Icons.check_circle_rounded, size: 18),
                            label: const Text('Complete Visit'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ],
                      ),"""
if leftover in dashboard_content:
    dashboard_content = dashboard_content.replace(" // Log timeline event\n" + leftover, "")

with open(dashboard_file, 'w', encoding='utf-8') as f:
    f.write(dashboard_content)

print("Patched correctly.")
