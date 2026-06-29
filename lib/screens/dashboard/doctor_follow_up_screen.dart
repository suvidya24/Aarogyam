import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DoctorFollowUpScreen extends StatelessWidget {
  final String patientId;
  final String patientName;

  const DoctorFollowUpScreen({
    super.key,
    required this.patientId,
    required this.patientName,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('Follow-up: $patientName', style: const TextStyle(fontWeight: FontWeight.bold)),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUpcomingFollowUp(),
            const SizedBox(height: 24),
            _buildSectionHeader('Previous Follow-up History', Icons.history_rounded),
            _buildHistoryStream('follow_ups', (data) {
              final dateStr = data['followUpDate']?.toString().split('T')[0] ?? 'N/A';
              final reason = data['followUpReason'] ?? 'Routine Review';
              final docName = data['doctorName'] ?? 'Doctor';
              return 'Date: $dateStr | Dr. $docName\\nReason: $reason';
            }),
            const SizedBox(height: 24),
            _buildSectionHeader('Previous Prescriptions', Icons.medication_rounded),
            _buildHistoryStream('prescriptions', (data) {
              final date = (data['createdAt'] as Timestamp?)?.toDate();
              final dateStr = date != null ? DateFormat('dd MMM yyyy').format(date) : 'N/A';
              final notes = data['notes'] ?? 'No notes';
              return 'Date: $dateStr\\nNotes: $notes';
            }),
            const SizedBox(height: 24),
            _buildSectionHeader('Previous Diet Plans', Icons.restaurant_menu_rounded),
            _buildHistoryStream('diet_plans', (data) {
              final date = (data['createdAt'] as Timestamp?)?.toDate();
              final dateStr = date != null ? DateFormat('dd MMM yyyy').format(date) : 'N/A';
              final notes = data['doctorNotes'] ?? 'No notes';
              return 'Generated: $dateStr\\nRemarks: $notes';
            }),
            const SizedBox(height: 24),
            _buildSectionHeader('Previous Health Graphs', Icons.show_chart_rounded),
            _buildHistoryStream('health_analytics', (data) {
              final date = (data['recordedAt'] as Timestamp?)?.toDate();
              final dateStr = date != null ? DateFormat('dd MMM yyyy').format(date) : 'N/A';
              return 'Recorded: $dateStr\\nBMI: ${data['bmi']?.toStringAsFixed(1) ?? 'N/A'}';
            }),
            const SizedBox(height: 24),
            _buildSectionHeader('Previous Consultation Notes', Icons.note_alt_rounded),
            _buildHistoryStream('consultation_notes', (data) {
              final date = (data['createdAt'] as Timestamp?)?.toDate();
              final dateStr = date != null ? DateFormat('dd MMM yyyy').format(date) : 'N/A';
              final reason = data['reason'] ?? 'Routine';
              return 'Date: $dateStr\\nReason: $reason';
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingFollowUp() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('follow_ups')
          .where('patientId', isEqualTo: patientId)
          .where('status', isEqualTo: 'scheduled')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildCard(
            child: const Text('No upcoming follow-ups scheduled.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
          );
        }

        final data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
        final dateStr = data['followUpDate']?.toString().split('T')[0] ?? 'N/A';
        final reason = data['followUpReason'] ?? 'Routine Review';
        final docName = data['doctorName'] ?? 'Doctor';

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF2563EB)]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.blue.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.event_repeat_rounded, color: Colors.white, size: 24),
                  SizedBox(width: 8),
                  Text('Upcoming Follow-up', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 16),
              Text('Date: $dateStr', style: const TextStyle(color: Colors.white, fontSize: 15)),
              const SizedBox(height: 4),
              Text('Doctor: Dr. $docName', style: const TextStyle(color: Colors.white, fontSize: 15)),
              const SizedBox(height: 4),
              Text('Reason: $reason', style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF0D9488), size: 20),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
        ],
      ),
    );
  }

  Widget _buildHistoryStream(String collectionName, String Function(Map<String, dynamic>) formatter) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(collectionName)
          .where('patientId', isEqualTo: patientId)
          .limit(5)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildCard(
            child: const Text('No records found.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
          );
        }

        return _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: snapshot.data!.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  formatter(data),
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8),
        ],
      ),
      child: child,
    );
  }
}
