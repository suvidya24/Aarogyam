import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/providers/medical_report_model.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/services/appointment_service.dart';
import 'package:aarogyam/services/prescription_repository.dart';
import 'package:aarogyam/providers/report_repository.dart';

import 'package:aarogyam/models/medicine_model.dart';

class MedicalHistoryScreen extends StatefulWidget {
  const MedicalHistoryScreen({super.key});

  @override
  State<MedicalHistoryScreen> createState() => _MedicalHistoryScreenState();
}

class _MedicalHistoryScreenState extends State<MedicalHistoryScreen> {
  static const Color _blue = Color(0xFF2563EB);
  static const Color _bg = Color(0xFFF5F7FA);
  static const Color _dark = Color(0xFF1E293B);
  static const Color _muted = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final user = auth.appUser;
    final uid = auth.firebaseUser?.uid;

    if (user == null || uid == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderSummaryChips(uid),
                  const SizedBox(height: 24),
                  _buildPatientHealthSummary(user),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Medical Timeline', Icons.timeline_rounded),
                  _buildMedicalTimeline(uid),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Consultation History', Icons.local_hospital_rounded),
                  _buildConsultationHistory(uid),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Prescription History', Icons.medication_rounded),
                  _buildPrescriptionHistory(uid),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Medical Reports', Icons.folder_shared_rounded),
                  _buildMedicalReports(uid),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Diagnosis History', Icons.healing_rounded),
                  _buildDiagnosisHistory(user),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Medicine History', Icons.medication_liquid_rounded),
                  _buildMedicineHistory(uid),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Lab Test History', Icons.science_rounded),
                  _buildLabTestHistory(uid),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Hospital Visit History', Icons.business_rounded),
                  _buildHospitalVisitHistory(uid),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 120.0,
      pinned: true,
      backgroundColor: _blue,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Medical History',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Your complete hospital medical records',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 10,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_blue, _blue.withValues(alpha: 0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -40,
                top: -40,
                child: Icon(Icons.health_and_safety_rounded, size: 140, color: Colors.white.withValues(alpha: 0.1)),
              ),
            ],
          ),
        ),
      ),
      iconTheme: const IconThemeData(color: Colors.white),
    );
  }

  Widget _buildHeaderSummaryChips(String uid) {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(uid),
      builder: (context, apptSnap) {
        return StreamBuilder<List<PrescriptionModel>>(
          stream: PrescriptionRepository().getPrescriptionsForPatient(uid),
          builder: (context, rxSnap) {
            return StreamBuilder<List<MedicalReportModel>>(
              stream: ReportRepository().getReportsStream(uid),
              builder: (context, reportSnap) {
                final appts = apptSnap.data ?? [];
                final rxs = rxSnap.data ?? [];
                final reports = reportSnap.data ?? [];

                // Sort appointments to find last visit date
                appts.sort((a, b) => b.createdAt?.compareTo(a.createdAt ?? DateTime.now()) ?? 0);
                String lastVisit = 'None';
                if (appts.isNotEmpty && appts.first.createdAt != null) {
                  lastVisit = DateFormat('dd MMM yyyy').format(appts.first.createdAt!);
                }

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildSummaryChip('${appts.length} Consultations', Icons.people_alt_rounded, Colors.teal),
                      const SizedBox(width: 8),
                      _buildSummaryChip('${rxs.length} Prescriptions', Icons.medication_rounded, Colors.orange),
                      const SizedBox(width: 8),
                      _buildSummaryChip('${reports.length} Reports', Icons.insert_drive_file_rounded, Colors.purple),
                      const SizedBox(width: 8),
                      _buildSummaryChip('Last Visit: $lastVisit', Icons.calendar_today_rounded, _blue),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 4, offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: _dark, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: _blue, size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _dark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientHealthSummary(AppUser user) {
    double? bmi;
    if (user.weight != null && user.height != null && user.height! > 0) {
      bmi = user.weight! / ((user.height! / 100) * (user.height! / 100));
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Patient Health Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _dark)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.spaceBetween,
            children: [
              _buildInfoPill('Blood Group', user.bloodGroup ?? '--', Icons.bloodtype_rounded, Colors.red),
              _buildInfoPill('Height', user.height != null ? '${user.height} cm' : '--', Icons.height_rounded, Colors.teal),
              _buildInfoPill('Weight', user.weight != null ? '${user.weight} kg' : '--', Icons.monitor_weight_rounded, Colors.orange),
              _buildInfoPill('BMI', bmi != null ? bmi.toStringAsFixed(1) : '--', Icons.calculate_rounded, _blue),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 16),
          _buildTextRow('Known Allergies', user.allergies?.isNotEmpty == true ? user.allergies! : 'None', Icons.warning_rounded, Colors.red),
          const SizedBox(height: 12),
          _buildTextRow('Chronic Diseases', user.chronicDiseases?.isNotEmpty == true ? user.chronicDiseases! : 'None', Icons.coronavirus_rounded, Colors.purple),
          const SizedBox(height: 12),
          _buildTextRow('Emergency Contact', '${user.emergencyContactName ?? "Not Provided"} (${user.emergencyContactNumber ?? "N/A"})', Icons.emergency_rounded, Colors.redAccent),
        ],
      ),
    );
  }

  Widget _buildInfoPill(String label, String value, IconData icon, Color color) {
    return SizedBox(
      width: 90,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(child: Text(label, style: TextStyle(color: _muted, fontSize: 11), overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
        ],
      ),
    );
  }

  Widget _buildTextRow(String label, String value, IconData icon, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: _muted, fontSize: 12)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String message, String subMessage, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: _blue.withValues(alpha: 0.05), shape: BoxShape.circle),
            child: Icon(icon, size: 48, color: _blue.withValues(alpha: 0.5)),
          ),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _dark)),
          const SizedBox(height: 8),
          Text(subMessage, textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 13)),
        ],
      ),
    );
  }

  // --- Medical Timeline ---
  Widget _buildMedicalTimeline(String uid) {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var appts = snapshot.data ?? [];
        if (appts.isEmpty) {
          return _buildEmptyState('No Medical Records Available', 'Your hospital medical history will appear here after your consultations.', Icons.timeline_rounded);
        }
        appts.sort((a, b) => b.createdAt?.compareTo(a.createdAt ?? DateTime.now()) ?? 0);
        
        return Column(
          children: appts.map((appt) {
            return IntrinsicHeight(
              child: Row(
                children: [
                  Column(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: _blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          width: 2,
                          color: _blue.withValues(alpha: 0.2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2))
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(appt.appointmentDate, style: const TextStyle(color: _blue, fontWeight: FontWeight.bold, fontSize: 13)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: appt.status == 'completed' ? Colors.green.shade50 : Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  appt.status.toUpperCase(),
                                  style: TextStyle(
                                    color: appt.status == 'completed' ? Colors.green.shade700 : Colors.orange.shade700,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('Dr. ${appt.doctorName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _dark)),
                          const SizedBox(height: 4),
                          Text('Hospital Consultation', style: TextStyle(color: _muted, fontSize: 13)),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _bg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline_rounded, size: 14, color: _blue),
                                const SizedBox(width: 6),
                                Expanded(child: Text('Diagnosis: General Consult', style: TextStyle(fontSize: 12, color: _dark, fontWeight: FontWeight.w500))),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // --- Consultation History ---
  Widget _buildConsultationHistory(String uid) {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var appts = snapshot.data ?? [];
        if (appts.isEmpty) {
          return _buildEmptyState('No Consultations', 'You have not attended any hospital consultations yet.', Icons.local_hospital_rounded);
        }
        return Column(
          children: appts.map((appt) {
            return Card(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: _border)),
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                collapsedIconColor: _muted,
                iconColor: _blue,
                shape: const Border(),
                title: Text('Dr. ${appt.doctorName}', style: const TextStyle(fontWeight: FontWeight.bold, color: _dark)),
                subtitle: Text('${appt.appointmentDate} • General Medicine', style: TextStyle(color: _muted, fontSize: 12)),
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: _blue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.person_rounded, color: _blue),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(),
                        const SizedBox(height: 8),
                        _buildDetailRow('Symptoms', 'N/A'),
                        const SizedBox(height: 8),
                        _buildDetailRow('Diagnosis', 'N/A'),
                        const SizedBox(height: 8),
                        _buildDetailRow('Treatment Summary', 'N/A'),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () {},
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _blue,
                              side: const BorderSide(color: _blue),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('View Full Details'),
                          ),
                        )
                      ],
                    ),
                  )
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _dark)),
      ],
    );
  }

  // --- Prescription History ---
  Widget _buildPrescriptionHistory(String uid) {
    return StreamBuilder<List<PrescriptionModel>>(
      stream: PrescriptionRepository().getPrescriptionsForPatient(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var rxs = snapshot.data ?? [];
        if (rxs.isEmpty) {
          return _buildEmptyState('No Prescriptions', 'No hospital prescriptions found.', Icons.medication_rounded);
        }
        rxs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        
        return Column(
          children: rxs.map((rx) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 6, offset: const Offset(0, 2))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat('dd MMM yyyy').format(rx.createdAt), style: const TextStyle(fontWeight: FontWeight.bold, color: _dark)),
                      Text('${rx.medicines.length} Medicines', style: TextStyle(color: _blue, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Prescribed by Dr. ${rx.doctorName}', style: TextStyle(color: _muted, fontSize: 13)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.visibility_rounded, size: 16),
                      label: const Text('View Prescription'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _bg,
                        foregroundColor: _blue,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  )
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // --- Medical Reports ---
  Widget _buildMedicalReports(String uid) {
    return StreamBuilder<List<MedicalReportModel>>(
      stream: ReportRepository().getReportsStream(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var reports = snapshot.data ?? [];
        if (reports.isEmpty) {
          return _buildEmptyState('No Reports', 'No medical reports have been uploaded to your file.', Icons.folder_shared_rounded);
        }
        
        return Column(
          children: reports.map((report) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.picture_as_pdf_rounded, color: Colors.purple.shade400),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(report.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _dark)),
                        const SizedBox(height: 4),
                        Text('Uploaded: ${DateFormat('dd MMM yyyy').format(report.date)}', style: TextStyle(color: _muted, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text('Category: General', style: TextStyle(color: _muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.download_rounded, color: _blue),
                    onPressed: () {},
                  )
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // --- Diagnosis History ---
  Widget _buildDiagnosisHistory(AppUser user) {
    List<String> conditions = user.medicalAlerts;
    if (conditions.isEmpty) {
      return _buildEmptyState('No Diagnoses', 'You do not have any recorded diagnoses.', Icons.healing_rounded);
    }
    
    return Column(
      children: conditions.map((condition) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: const Border(
              top: BorderSide(color: _border),
              right: BorderSide(color: _border),
              bottom: BorderSide(color: _border),
              left: BorderSide(color: Colors.orange, width: 4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(condition, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: _dark)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Diagnosed', style: TextStyle(color: _muted, fontSize: 12)),
                      const Text('Unknown Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: _dark)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('Status', style: TextStyle(color: _muted, fontSize: 12)),
                      const Text('Under Treatment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.orange)),
                    ],
                  ),
                ],
              )
            ],
          ),
        );
      }).toList(),
    );
  }

  // --- Medicine History ---
  Widget _buildMedicineHistory(String uid) {
    return StreamBuilder<List<PrescriptionModel>>(
      stream: PrescriptionRepository().getPrescriptionsForPatient(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var rxs = snapshot.data ?? [];
        List<MedicineModel> allMeds = [];
        for (var rx in rxs) {
          allMeds.addAll(rx.medicines);
        }
        if (allMeds.isEmpty) {
          return _buildEmptyState('No Medications', 'No current or past medications found.', Icons.medication_liquid_rounded);
        }
        
        return Column(
          children: allMeds.take(5).map((med) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.teal.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.medication_rounded, color: Colors.teal.shade600),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(med.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: _dark)),
                        const SizedBox(height: 4),
                        Text('Dosage: ${med.dosage} • ${med.days} days', style: TextStyle(color: _muted, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text('Frequency: ${[if (med.morning) 'Morning', if (med.afternoon) 'Afternoon', if (med.night) 'Night'].join(', ')}', style: TextStyle(color: _muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(8)),
                    child: Text('Active', style: TextStyle(color: Colors.green.shade700, fontSize: 11, fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  // --- Lab Test History ---
  Widget _buildLabTestHistory(String uid) {
    return _buildEmptyState('No Lab Tests', 'You do not have any recorded laboratory tests.', Icons.science_rounded);
  }

  // --- Hospital Visit History ---
  Widget _buildHospitalVisitHistory(String uid) {
    return StreamBuilder<List<AppointmentModel>>(
      stream: AppointmentService().getPatientAppointments(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        var appts = snapshot.data ?? [];
        if (appts.isEmpty) {
          return _buildEmptyState('No Visits', 'No hospital visits recorded.', Icons.business_rounded);
        }
        return Column(
          children: appts.map((appt) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Visit: ${appt.appointmentDate}', style: const TextStyle(fontWeight: FontWeight.bold, color: _dark)),
                      Text(appt.status.toUpperCase(), style: TextStyle(color: _blue, fontWeight: FontWeight.bold, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Department: General Medicine', style: TextStyle(color: _muted, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text('Doctor: Dr. ${appt.doctorName}', style: TextStyle(color: _muted, fontSize: 13)),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text('Reason: Routine Checkup', style: TextStyle(color: _dark, fontSize: 13, fontWeight: FontWeight.w500)),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
