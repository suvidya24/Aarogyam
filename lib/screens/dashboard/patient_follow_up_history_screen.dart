import 'package:aarogyam/providers/auth_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class PatientFollowUpHistoryScreen extends StatelessWidget {
  const PatientFollowUpHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppAuthProvider>().appUser;
    
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Follow-ups', style: TextStyle(fontWeight: FontWeight.bold)),
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
            ),
          ),
        ),
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('follow_ups')
                  .where('patientId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF0D9488)));
                }
                
                if (snapshot.hasError) {
                  return const Center(child: Text('Error loading follow-ups'));
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No follow-up appointments scheduled.', style: TextStyle(color: Colors.black54, fontSize: 16)),
                  );
                }

                final docs = snapshot.data!.docs.toList();
                
                // Sort in memory to handle missing 'followUpDate' gracefully (some use 'date' or 'createdAt')
                docs.sort((a, b) {
                  final dataA = a.data() as Map<String, dynamic>;
                  final dataB = b.data() as Map<String, dynamic>;
                  
                  final dateAStr = dataA['followUpDate']?.toString() ?? dataA['date']?.toString() ?? '';
                  final dateBStr = dataB['followUpDate']?.toString() ?? dataB['date']?.toString() ?? '';
                  
                  return dateAStr.compareTo(dateBStr); // Nearest first
                });
                
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    
                    final rawDate = data['followUpDate']?.toString() ?? data['date']?.toString() ?? '';
                    String formattedDate = 'N/A';
                    if (rawDate.isNotEmpty) {
                      try {
                         final parsed = DateTime.parse(rawDate);
                         formattedDate = DateFormat('dd MMMM yyyy').format(parsed);
                      } catch (_) {
                         formattedDate = rawDate.split('T')[0];
                      }
                    }

                    final doctorName = data['doctorName'] ?? 'Unknown Doctor';
                    final doctorRole = data['doctorRole'] ?? 'Senior Doctor';
                    final department = data['department'] ?? 'General';
                    final patientName = data['patientName'] ?? user.fullName ?? 'Unknown Patient';
                    
                    final type = data['followUpType'] ?? 'General Follow-up';
                    final reason = data['reason'] ?? 'Routine Review';
                    final notes = data['notes'] ?? reason;
                    final status = data['status']?.toString().toLowerCase() ?? 'scheduled';
                    
                    // Determine Status
                    bool isUpcoming = false;
                    bool isToday = false;
                    if (status == 'scheduled' && rawDate.isNotEmpty) {
                       final todayStr = DateTime.now().toIso8601String().split('T')[0];
                       final aptDateStr = rawDate.split('T')[0];
                       if (aptDateStr == todayStr) {
                         isToday = true;
                       } else if (aptDateStr.compareTo(todayStr) > 0) {
                         isUpcoming = true;
                       }
                    }

                    Color statusColor = Colors.grey;
                    String statusText = 'Completed';
                    if (status == 'missed') {
                      statusColor = Colors.red;
                      statusText = 'Missed';
                    } else if (isToday) {
                      statusColor = Colors.blue;
                      statusText = 'Today';
                    } else if (isUpcoming || status == 'scheduled') {
                      statusColor = Colors.orange;
                      statusText = 'Upcoming';
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                        ],
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header (Doctor Info & Type)
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDFA),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: const Color(0xFF14B8A6),
                                  child: Text(
                                    doctorName.isNotEmpty ? doctorName[0].toUpperCase() : 'D',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Dr. $doctorName', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F766E))),
                                      Text('$doctorRole • $department', style: const TextStyle(fontSize: 13, color: Color(0xFF0D9488))),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: const Color(0xFF5EEAD4)),
                                        ),
                                        child: Text(type, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0D9488))),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                          // Body (Patient, Date, Status, Notes)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Patient Info
                                Row(
                                  children: [
                                    const Icon(Icons.person_outline, size: 16, color: Colors.black54),
                                    const SizedBox(width: 8),
                                    Text('Patient: ', style: const TextStyle(color: Colors.black54, fontSize: 14)),
                                    Text(patientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                
                                // Date & Status Row
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Follow-up Date', style: TextStyle(color: Colors.black54, fontSize: 12)),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              const Icon(Icons.calendar_month_rounded, size: 16, color: Color(0xFFF97316)),
                                              const SizedBox(width: 6),
                                              Text(formattedDate, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('Status', style: TextStyle(color: Colors.black54, fontSize: 12)),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                                            ),
                                            child: Text(
                                              statusText,
                                              style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Divider(),
                                ),
                                
                                // Notes
                                const Text('Doctor Note', style: TextStyle(color: Colors.black54, fontSize: 12)),
                                const SizedBox(height: 4),
                                Text(notes, style: const TextStyle(fontSize: 14, height: 1.4)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
