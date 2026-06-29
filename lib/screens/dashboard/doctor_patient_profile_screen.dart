import 'package:flutter/material.dart';
import 'package:aarogyam/models/appointment_model.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:aarogyam/models/medicine_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DoctorPatientProfileScreen – Patient Medical Record
//
// Tabs: Overview | Prescriptions
// Removed: Appointments, Reports, Timeline, Graphs (tabs + their screens)
// Prescriptions tab: read-only history loaded from 'prescriptions' collection
// All Firebase / Firestore logic is UNTOUCHED.
// ─────────────────────────────────────────────────────────────────────────────

class DoctorPatientProfileScreen extends StatefulWidget {
  final AppointmentModel appointment;
  const DoctorPatientProfileScreen({super.key, required this.appointment});

  @override
  State<DoctorPatientProfileScreen> createState() =>
      _DoctorPatientProfileScreenState();
}

class _DoctorPatientProfileScreenState
    extends State<DoctorPatientProfileScreen>
    with SingleTickerProviderStateMixin {
  // ── Design tokens ──────────────────────────────────────────────────────────
  static const Color _blue    = Color(0xFF2563EB);
  static const Color _bg      = Color(0xFFF5F7FA);
  static const Color _dark    = Color(0xFF1E293B);
  static const Color _muted   = Color(0xFF64748B);
  static const Color _border  = Color(0xFFE2E8F0);

  // ── State ──────────────────────────────────────────────────────────────────
  bool _isLoading = true;
  Map<String, dynamic>? _patientData;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadPatientData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPatientData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.appointment.patientId)
          .get();
      if (doc.exists) setState(() => _patientData = doc.data());
    } catch (e) {
      debugPrint('Error loading patient: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Vitals update (existing business logic, preserved) ────────────────────
  Future<void> _updateVitals(String field, String value) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.appointment.patientId)
          .update({field: value});
      _loadPatientData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Updated successfully')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }

  void _showEditDialog(String field, String currentVal, String title) {
    final ctrl = TextEditingController(text: currentVal);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit $title',
            style: const TextStyle(
                fontWeight: FontWeight.bold, color: _dark)),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            hintText: 'Enter $title',
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _blue, width: 2)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: TextStyle(color: _muted))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _updateVitals(field, ctrl.text.trim());
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10))),
            child: const Text('Save',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // ── Scaffold ───────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }
    if (_patientData == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: const Center(child: Text('Patient not found.')),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _dark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.appointment.patientName,
              style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: _dark),
            ),
            Text(
              'Patient Medical Record',
              style: TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(49),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: _border)),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: _blue,
              unselectedLabelColor: _muted,
              indicatorColor: _blue,
              indicatorWeight: 3,
              labelStyle: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14),
              unselectedLabelStyle:
                  const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
              dividerColor: Colors.transparent,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Prescriptions'),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _PrescriptionHistoryTab(
              patientId: widget.appointment.patientId,
              patientName: widget.appointment.patientName),
        ],
      ),
    );
  }

  // ── Overview Tab ───────────────────────────────────────────────────────────
  Widget _buildOverviewTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildPatientCard(),
        const SizedBox(height: 16),
        _buildVitalsCard(),
        const SizedBox(height: 16),
        _buildMedicalHistoryCard(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _emrCard({required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: _blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: _blue, size: 18),
                ),
                const SizedBox(width: 12),
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: _dark)),
              ],
            ),
          ),
          Divider(color: _border, height: 1),
          Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ],
      ),
    );
  }

  Widget _buildPatientCard() {
    final appt = widget.appointment;
    return _emrCard(
      title: 'Patient Information',
      icon: Icons.person_outline_rounded,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Gradient ring avatar
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [
                    _blue.withValues(alpha: 0.6),
                    _blue.withValues(alpha: 0.2),
                  ]),
                ),
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: _blue.withValues(alpha: 0.1),
                  child: Text(
                    appt.patientName.isNotEmpty
                        ? appt.patientName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.bold,
                        fontSize: 22),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appt.patientName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: _dark)),
                    const SizedBox(height: 3),
                    Text('ID: ${appt.patientId}',
                        style: TextStyle(color: _muted, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: _border, height: 1),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _infoPill('Age', '${appt.patientAge ?? "N/A"} yrs',
                  Icons.cake_outlined),
              _infoPill('Gender', appt.patientGender ?? 'N/A',
                  Icons.person_outline),
              _infoPill('Blood Group', appt.patientBloodGroup ?? 'N/A',
                  Icons.bloodtype_outlined,
                  iconColor: Colors.red),
              _infoPill('Phone', appt.patientPhone ?? 'N/A',
                  Icons.phone_outlined),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoPill(String label, String value, IconData icon,
      {Color? iconColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: _bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: iconColor ?? _muted),
          const SizedBox(width: 6),
          Text('$label: ',
              style: TextStyle(fontSize: 12, color: _muted)),
          Text(value,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _dark)),
        ],
      ),
    );
  }

  Widget _buildVitalsCard() {
    final d = _patientData!;
    return _emrCard(
      title: 'Vitals',
      icon: Icons.favorite_outline_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tap any value to update',
              style: TextStyle(
                  fontSize: 11,
                  color: _muted,
                  fontStyle: FontStyle.italic)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _vitalTile('Height',
                    d['height']?.toString() ?? 'N/A', 'height', 'cm',
                    Icons.height_rounded, Colors.teal),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _vitalTile('Weight',
                    d['weight']?.toString() ?? 'N/A', 'weight', 'kg',
                    Icons.monitor_weight_outlined, Colors.orange),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _vitalTile('Blood Pressure',
                    d['bloodPressure'] ?? 'N/A', 'bloodPressure', 'mmHg',
                    Icons.monitor_heart_outlined, Colors.red),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _vitalTile('Sugar',
                    d['bloodSugar'] ?? 'N/A', 'bloodSugar', 'mg/dL',
                    Icons.water_drop_outlined, Colors.purple),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _vitalTile(String title, String val, String field, String unit,
      IconData icon, Color color) {
    return InkWell(
      onTap: () => _showEditDialog(field, val == 'N/A' ? '' : val, title),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(val,
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: color)),
            const SizedBox(height: 2),
            Text(unit,
                style: TextStyle(color: _muted, fontSize: 10)),
            const SizedBox(height: 4),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicalHistoryCard() {
    final d = _patientData!;
    return _emrCard(
      title: 'Medical History',
      icon: Icons.history_edu_rounded,
      child: Column(
        children: [
          _historyRow('Allergies', d['allergies'], 'allergies',
              Icons.warning_amber_rounded, Colors.red),
          Divider(color: _border, height: 24),
          _historyRow('Chronic Diseases', d['chronicDiseases'],
              'chronicDiseases', Icons.local_hospital_outlined, Colors.orange),
          Divider(color: _border, height: 24),
          _historyRow('Past Operations', d['currentMedications'],
              'currentMedications', Icons.medical_services_outlined, Colors.blue),
          Divider(color: _border, height: 24),
          _historyRow('Notes', d['notes'], 'notes',
              Icons.note_alt_outlined, _muted),
        ],
      ),
    );
  }

  Widget _historyRow(String label, dynamic rawVal, String field,
      IconData icon, Color color) {
    final val = rawVal?.toString() ?? '';
    final display = val.isEmpty ? 'None recorded' : val;
    final isEmpty = val.isEmpty;
    return InkWell(
      onTap: () => _showEditDialog(field, val, label),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 3),
                  Text(display,
                      style: TextStyle(
                          color: isEmpty ? _muted : _dark,
                          fontSize: 14,
                          fontStyle: isEmpty
                              ? FontStyle.italic
                              : FontStyle.normal,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Icon(Icons.edit_outlined, size: 15, color: _muted),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Prescription History Tab (Read-Only)
// Loads from existing 'prescriptions' Firestore collection.
// No upload, no create, no delete — pure read-only EMR history.
// ═════════════════════════════════════════════════════════════════════════════

class _PrescriptionHistoryTab extends StatefulWidget {
  final String patientId;
  final String patientName;
  const _PrescriptionHistoryTab(
      {required this.patientId, required this.patientName});

  @override
  State<_PrescriptionHistoryTab> createState() =>
      _PrescriptionHistoryTabState();
}

class _PrescriptionHistoryTabState extends State<_PrescriptionHistoryTab> {
  static const Color _blue   = Color(0xFF2563EB);
  static const Color _bg     = Color(0xFFF5F7FA);
  static const Color _dark   = Color(0xFF1E293B);
  static const Color _muted  = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  String _searchQuery = '';
  String _filter = 'Newest';
  final _filters = ['Newest', 'Oldest', 'This Month', 'This Year', 'All'];

  List<PrescriptionModel> _applyFilter(List<PrescriptionModel> all) {
    final now = DateTime.now();
    List<PrescriptionModel> result;

    switch (_filter) {
      case 'This Month':
        result = all
            .where((p) =>
                p.createdAt.year == now.year &&
                p.createdAt.month == now.month)
            .toList();
        break;
      case 'This Year':
        result =
            all.where((p) => p.createdAt.year == now.year).toList();
        break;
      default:
        result = List.from(all);
    }

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((p) {
        final matchDoctor = p.doctorName.toLowerCase().contains(q);
        final matchNotes  = p.notes.toLowerCase().contains(q);
        final matchDate   = DateFormat('dd MMM yyyy')
            .format(p.createdAt)
            .toLowerCase()
            .contains(q);
        final matchMed    = p.medicines
            .any((m) => m.name.toLowerCase().contains(q));
        return matchDoctor || matchNotes || matchDate || matchMed;
      }).toList();
    }

    result.sort((a, b) => _filter == 'Oldest'
        ? a.createdAt.compareTo(b.createdAt)
        : b.createdAt.compareTo(a.createdAt));

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Toolbar: search + filter ────────────────────────────────────────
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            children: [
              // Search
              TextField(
                onChanged: (v) =>
                    setState(() => _searchQuery = v.trim()),
                decoration: InputDecoration(
                  hintText:
                      'Search by medicine, doctor, date, or diagnosis...',
                  hintStyle:
                      TextStyle(color: _muted.withValues(alpha: 0.6), fontSize: 13),
                  prefixIcon:
                      const Icon(Icons.search, color: Colors.grey, size: 20),
                  filled: true,
                  fillColor: _bg,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _border)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: _border)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: _blue, width: 2)),
                ),
              ),
              const SizedBox(height: 10),
              // Filter chips
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  children: _filters.map((f) {
                    final selected = _filter == f;
                    return FilterChip(
                      label: Text(f,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected ? _blue : _muted)),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _filter = f),
                      selectedColor: _blue.withValues(alpha: 0.1),
                      backgroundColor: _bg,
                      checkmarkColor: _blue,
                      side: BorderSide(
                          color: selected
                              ? _blue.withValues(alpha: 0.4)
                              : _border),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20)),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        Divider(color: _border, height: 1),

        // ── Prescription stream ─────────────────────────────────────────────
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('prescriptions')
                .where('patientId', isEqualTo: widget.patientId)
                .snapshots(),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(color: _blue));
              }
              if (snap.hasError) {
                return Center(
                    child: Text('Error: ${snap.error}',
                        style: const TextStyle(color: Colors.red)));
              }

              final all = (snap.data?.docs ?? [])
                  .map((d) =>
                      PrescriptionModel.fromFirestore(d))
                  .toList();
              final filtered = _applyFilter(all);

              if (filtered.isEmpty) {
                return _buildEmptyState();
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                itemBuilder: (ctx, i) =>
                    _PrescriptionCard(
                        prescription: filtered[i],
                        patientName: widget.patientName),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                  color: _blue.withValues(alpha: 0.06),
                  shape: BoxShape.circle),
              child: Icon(Icons.medication_outlined,
                  size: 64,
                  color: _blue.withValues(alpha: 0.4)),
            ),
            const SizedBox(height: 24),
            const Text(
              'No prescriptions available\nfor this patient.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: _dark,
                  height: 1.5),
            ),
            const SizedBox(height: 12),
            Text(
              'Prescriptions written during consultations\nwill appear here automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// Prescription Card  — Hospital-style EMR prescription display
// ═════════════════════════════════════════════════════════════════════════════

class _PrescriptionCard extends StatefulWidget {
  final PrescriptionModel prescription;
  final String patientName;
  const _PrescriptionCard(
      {required this.prescription, required this.patientName});

  @override
  State<_PrescriptionCard> createState() => _PrescriptionCardState();
}

class _PrescriptionCardState extends State<_PrescriptionCard> {
  static const Color _blue   = Color(0xFF2563EB);
  static const Color _green  = Color(0xFF22C55E);
  static const Color _bg     = Color(0xFFF5F7FA);
  static const Color _dark   = Color(0xFF1E293B);
  static const Color _muted  = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final rx    = widget.prescription;
    final date  = DateFormat('dd MMM yyyy').format(rx.createdAt);
    final time  = DateFormat('hh:mm a').format(rx.createdAt);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        children: [
          // ── Hospital header banner ────────────────────────────────────────
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_blue, _blue.withValues(alpha: 0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.local_hospital,
                      color: Colors.white, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Medical Prescription',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14)),
                      const SizedBox(height: 2),
                      Text('$date  •  $time',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 12)),
                    ],
                  ),
                ),
                // Completed badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: _green.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: _green.withValues(alpha: 0.4))),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 12, color: _green),
                      SizedBox(width: 4),
                      Text('Completed',
                          style: TextStyle(
                              color: _green,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Doctor + Patient row ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: _infoBlock('Prescribed By',
                      'Dr. ${rx.doctorName}',
                      Icons.medical_services_outlined, _blue),
                ),
                Container(width: 1, height: 40, color: _border),
                Expanded(
                  child: _infoBlock('Patient',
                      widget.patientName,
                      Icons.person_outline, _muted),
                ),
              ],
            ),
          ),

          // ── Diagnosis / Notes ─────────────────────────────────────────────
          if (rx.notes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Consultation Notes',
                        style: TextStyle(
                            color: Colors.orange.shade700,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text(rx.notes,
                        style: const TextStyle(
                            color: _dark, fontSize: 14, height: 1.5)),
                  ],
                ),
              ),
            ),

          // ── Medicine count chip + expand toggle ───────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                      color: _blue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.medication_outlined,
                          size: 13, color: _blue),
                      const SizedBox(width: 5),
                      Text('${rx.medicines.length} Medicine${rx.medicines.length != 1 ? "s" : ""}',
                          style: const TextStyle(
                              color: _blue,
                              fontSize: 12,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const Spacer(),
                if (rx.medicines.isNotEmpty)
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _expanded = !_expanded),
                    icon: Icon(
                        _expanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: _blue),
                    label: Text(
                        _expanded
                            ? 'Hide Medicines'
                            : 'View Medicines',
                        style: const TextStyle(
                            color: _blue,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                    style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6)),
                  ),
              ],
            ),
          ),

          // ── Expandable medicines list ─────────────────────────────────────
          if (_expanded && rx.medicines.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                  border: Border(top: BorderSide(color: _border))),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text('Prescribed Medicines',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: _muted)),
                  ),
                  ...rx.medicines.asMap().entries.map((e) {
                    final idx = e.key + 1;
                    final med = e.value;
                    return _MedicineTile(
                        index: idx, medicine: med);
                  }),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoBlock(String label, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11, color: _muted)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _dark),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Individual Medicine Tile inside expanded prescription
// ─────────────────────────────────────────────────────────────────────────────

class _MedicineTile extends StatelessWidget {
  final int index;
  final MedicineModel medicine;

  static const Color _blue   = Color(0xFF2563EB);
  static const Color _green  = Color(0xFF22C55E);
  static const Color _dark   = Color(0xFF1E293B);
  static const Color _muted  = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);

  const _MedicineTile({required this.index, required this.medicine});

  @override
  Widget build(BuildContext context) {
    final freq = [
      if (medicine.morning) 'Morning',
      if (medicine.afternoon) 'Afternoon',
      if (medicine.night) 'Night',
    ].join(' · ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Index badge
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
                color: _blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8)),
            child: Center(
              child: Text('$index',
                  style: const TextStyle(
                      color: _blue,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(medicine.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: _dark)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _pill(medicine.dosage, Colors.purple),
                    if (freq.isNotEmpty) _pill(freq, _blue),
                    _pill('${medicine.days} days', _green),
                  ],
                ),
                if (medicine.notes != null &&
                    medicine.notes!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(medicine.notes!,
                      style: TextStyle(
                          color: _muted,
                          fontSize: 12,
                          fontStyle: FontStyle.italic)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20)),
      child: Text(text,
          style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700)),
    );
  }
}
