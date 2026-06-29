import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/screens/dashboard/create_prescription_screen.dart';
import 'package:aarogyam/screens/dashboard/prescription_detail_screen.dart';
import 'package:aarogyam/widgets/shimmer.dart';
import 'package:flutter/material.dart';
import 'package:aarogyam/widgets/patient_name_display.dart';
import 'package:aarogyam/theme/patient_theme.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/screens/dashboard/patient_dashboard.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PrescriptionRecordsScreen extends StatefulWidget {
  final String? patientId;
  const PrescriptionRecordsScreen({super.key, this.patientId});

  @override
  State<PrescriptionRecordsScreen> createState() =>
      _PrescriptionRecordsScreenState();
}

class _PrescriptionRecordsScreenState extends State<PrescriptionRecordsScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Active'];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final role = auth.appUser?.subRole ?? 'Patient';
    final userId = auth.firebaseUser?.uid ?? '';
    final isStaff = role != 'Patient';
    final currentPatientId = widget.patientId ?? userId;

    return Scaffold(
      backgroundColor: PatientTheme.pageBg,
      body: Column(
        children: [
          _buildHeader(context, isStaff),
          Expanded(
            child: StreamBuilder<List<PrescriptionModel>>(
              stream: FirebaseFirestore.instance
                  .collection('prescriptions')
                  .where('patientId', isEqualTo: currentPatientId)
                  .snapshots()
                  .map((snapshot) {
                    debugPrint("Logged In UID: ${FirebaseAuth.instance.currentUser!.uid}");
                    debugPrint('Prescription Count: ${snapshot.docs.length}');
                    
                    final list = snapshot.docs.map((doc) {
                      final prescription = PrescriptionModel.fromFirestore(doc);
                      debugPrint("Prescription Patient UID: ${prescription.patientId}");
                      return prescription;
                    }).toList();
                    
                    // Sort descending by createdAt manually since we removed orderBy to avoid index issues if they exist, or just rely on local sorting
                    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                    
                    debugPrint("Total prescriptions fetched: ${list.length}");
                    return list;
                  }),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildLoadingState();
                }

                if (snapshot.hasError) {
                  debugPrint("Prescription Error: ${snapshot.error}");
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline_rounded, size: 48, color: Colors.red),
                          const SizedBox(height: 16),
                          const Text('Failed to load prescriptions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          Text(
                            snapshot.error.toString(),
                            style: const TextStyle(color: Colors.red),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final allRecords = snapshot.data ?? [];
                final filteredRecords = _filterRecords(allRecords);

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildStatsRow(allRecords),
                            const SizedBox(height: 24),
                            _buildSearchSection(),
                            const SizedBox(height: 16),
                            _buildFilterSection(),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                    if (filteredRecords.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmptyState(isStaff),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _PrescriptionCard(
                              prescription: filteredRecords[index],
                            ),
                            childCount: filteredRecords.length,
                          ),
                        ),
                      ),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: isStaff
          ? FloatingActionButton.extended(
              backgroundColor: PatientTheme.primaryTealStart,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreatePrescriptionScreen(),
                ),
              ),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'New Prescription',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : null,
    );
  }

  List<PrescriptionModel> _filterRecords(List<PrescriptionModel> records) {
    return records.where((p) {
      final matchesSearch =
          p.doctorName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.notes.toLowerCase().contains(_searchQuery.toLowerCase());

      return matchesSearch;
    }).toList();
  }

  Widget _buildHeader(BuildContext context, bool isStaff) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.paddingOf(context).top + 20,
        24,
        30,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const PatientDashboard(),
                      ),
                    );
                  }
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.description_rounded,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Prescription Records',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (isStaff)
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CreatePrescriptionScreen(patientId: widget.patientId),
                    ),
                  ),
                  icon: const Icon(Icons.add, color: Colors.white, size: 18),
                  label: const Text(
                    'Create Prescription',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'View all prescriptions prescribed by doctors',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSection() {
    return TextField(
      onChanged: (v) => setState(() => _searchQuery = v),
      decoration: InputDecoration(
        hintText: 'Search Prescription...',
        prefixIcon: const Icon(Icons.search, color: Color(0xFF0D9488)),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.1)),
        ),
      ),
    );
  }

  Widget _buildFilterSection() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (val) {
                if (val) setState(() => _selectedFilter = filter);
              },
              selectedColor: const Color(0xFF0D9488),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              backgroundColor: PatientTheme.pageBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? Colors.transparent : Colors.grey[200]!,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: 5,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Shimmer(
          child: Container(
            height: 100,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDoctor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medication_outlined,
            size: 80,
            color: Colors.teal.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Prescription Records Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search or filters',
            style: TextStyle(color: Colors.grey[500]),
          ),
          if (isDoctor) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreatePrescriptionScreen(),
                ),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Create Prescription'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0D9488),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsRow(List<PrescriptionModel> records) {
    return Row(
      children: [
        _StatMini(
          label: 'Total Prescriptions',
          value: records.length.toString(),
          color: Colors.teal,
        ),
      ],
    );
  }
}


class _StatMini extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatMini({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrescriptionCard extends StatelessWidget {
  final PrescriptionModel prescription;
  const _PrescriptionCard({required this.prescription});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final role = auth.appUser?.subRole ?? 'Patient';
    final canDelete = role == 'Senior Doctor' || role == 'Admin';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PrescriptionDetailScreen(
                  prescription: prescription,
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF0D9488).withValues(alpha: 0.1),
                  child: const Icon(
                    Icons.medication_liquid_rounded,
                    color: Color(0xFF0D9488),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PatientNameDisplay(
                        patientId: prescription.patientId,
                        initialName: prescription.patientName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text(
                        'Prepared By: ${prescription.createdByName} (${prescription.createdByRole})',
                        style: const TextStyle(
                          color: Color(0xFF0D9488),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (prescription.medicines.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text('Medicines & Instructions:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ...prescription.medicines.map((m) => Text('- ${m.name} (Inst: ${m.dosage})', style: const TextStyle(color: Colors.grey, fontSize: 12))),
                      ],
                      if (prescription.notes.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        const Text('Notes:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        Text(
                          prescription.notes,
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      DateFormat('dd MMM yyyy').format(prescription.createdAt),
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const SizedBox(height: 8),
                    if (canDelete)
                      _buildActionButton(Icons.delete_outline_rounded, Colors.red, () {
                        showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Delete Prescription'),
                            content: const Text('This action will permanently delete this prescription from the hospital records.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                              ),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                                onPressed: () async {
                                  Navigator.pop(context);
                                  try {
                                    await FirebaseFirestore.instance.collection('prescriptions').doc(prescription.prescriptionId).delete();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Your prescription has been deleted by the Hospital Management.')),
                                      );
                                    }
                                  } catch (e) {
                                    debugPrint('Error deleting prescription: ');
                                  }
                                },
                                child: const Text('Delete Permanently'),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        margin: const EdgeInsets.only(left: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: color),
      ),
    );
  }
}
