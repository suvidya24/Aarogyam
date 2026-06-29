import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/services/admin_service.dart';
import 'package:flutter/material.dart';

class DoctorAvailabilityManagementScreen extends StatefulWidget {
  const DoctorAvailabilityManagementScreen({super.key});

  @override
  State<DoctorAvailabilityManagementScreen> createState() => _DoctorAvailabilityManagementScreenState();
}

class _DoctorAvailabilityManagementScreenState extends State<DoctorAvailabilityManagementScreen> with SingleTickerProviderStateMixin {
  final AdminService _adminService = AdminService();
  
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Soft grey background
      appBar: AppBar(
        title: const Text('Doctor Management', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
      ),
      body: StreamBuilder<List<AppUser>>(
        stream: _adminService.getAllDoctorsStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState();
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: '));
          }

          final allDoctors = snapshot.data ?? [];
          
          // Filter by search query
          List<AppUser> filteredDoctors = allDoctors.where((d) {
            return d.fullName.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();

          return Column(
            children: [
              _buildSummaryCard(allDoctors.length),
              _buildSearchBar(),
              Expanded(
                child: filteredDoctors.isEmpty 
                    ? _buildEmptyState()
                    : _buildDoctorsList(filteredDoctors),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(int totalDoctors) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.people_alt_rounded, color: Colors.white, size: 40),
          ),
          const SizedBox(width: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Available Doctors',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                '$totalDoctors Doctors Registered',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by doctor name...',
            hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
            prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF64748B)),
            suffixIcon: _searchQuery.isNotEmpty 
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, color: Color(0xFF64748B)),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          ),
          onChanged: (value) => setState(() => _searchQuery = value),
        ),
      ),
    );
  }

  Widget _buildDoctorsList(List<AppUser> doctors) {
    return ListView.separated(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 32),
      itemCount: doctors.length,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        return _buildDoctorCard(doctors[index]);
      },
    );
  }

  Widget _buildDoctorCard(AppUser doctor) {
    final rawStatus = doctor.availabilityOverride;
    final isOnline = rawStatus == 'Online' || rawStatus == 'force_available';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: Color(0xFF3B82F6), width: 6)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: const Color(0xFFEFF6FF),
                      backgroundImage: doctor.profileImage != null ? NetworkImage(doctor.profileImage!) : null,
                      child: doctor.profileImage == null
                          ? Text(
                              doctor.fullName.isNotEmpty ? doctor.fullName[0].toUpperCase() : 'D',
                              style: const TextStyle(fontSize: 32, color: Color(0xFF3B82F6), fontWeight: FontWeight.bold),
                            )
                          : null,
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  doctor.fullName,
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              _buildStatusBadge(doctor, isOnline),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            doctor.department ?? doctor.subRole ?? 'General Physician',
                            style: const TextStyle(color: Color(0xFF3B82F6), fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 16,
                            runSpacing: 8,
                            children: [
                              _infoChip(Icons.email_outlined, doctor.email),
                              if (doctor.mobileNumber != null && doctor.mobileNumber!.isNotEmpty)
                                _infoChip(Icons.phone_outlined, doctor.mobileNumber!),
                              _infoChip(Icons.badge_outlined, doctor.uid),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _actionIconButton(Icons.person_outline_rounded, 'Profile', () => _showDoctorProfile(doctor, isOnline)),
                    const SizedBox(width: 12),
                    _actionIconButton(Icons.edit_outlined, 'Edit', () => _showFeatureSnackbar()),
                    const SizedBox(width: 12),
                    _actionIconButton(Icons.calendar_month_outlined, 'Schedule', () => _showFeatureSnackbar()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF64748B)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14, color: Color(0xFF475569)),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(AppUser doctor, bool isOnline) {
    return PopupMenuButton<String>(
      onSelected: (val) {
        _adminService.updateDoctorAvailability(doctor.uid, val, doctor.startTime, doctor.endTime);
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'Online', child: Text('Active')),
        PopupMenuItem(value: 'Offline', child: Text('Inactive')),
      ],
      offset: const Offset(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isOnline ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isOnline ? const Color(0xFFBBF7D0) : const Color(0xFFFECACA)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 4, backgroundColor: isOnline ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
            const SizedBox(width: 8),
            Text(
              isOnline ? 'Active' : 'Inactive',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isOnline ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.arrow_drop_down, size: 18, color: isOnline ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
          ],
        ),
      ),
    );
  }

  Widget _actionIconButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF475569)),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.local_hospital_rounded, size: 80, color: Color(0xFF94A3B8)),
          ),
          const SizedBox(height: 24),
          const Text('No Doctors Available', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 8),
          const Text('Try adjusting your search or add a new doctor.', style: TextStyle(fontSize: 16, color: Color(0xFF64748B))),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showFeatureSnackbar(),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Add Doctor', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3B82F6),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      separatorBuilder: (context, index) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        return AnimatedBuilder(
          animation: _shimmerController,
          builder: (context, child) {
            return Container(
              height: 180,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: const [Color(0xFFE2E8F0), Color(0xFFF1F5F9), Color(0xFFE2E8F0)],
                  stops: [0.0, _shimmerController.value, 1.0],
                  begin: const Alignment(-1.0, -0.3),
                  end: const Alignment(1.0, 0.3),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showFeatureSnackbar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This feature is currently in development.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF0F172A),
      ),
    );
  }

  void _showDoctorProfile(AppUser doctor, bool isOnline) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Container(
            width: 500,
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFFEFF6FF),
                  backgroundImage: doctor.profileImage != null ? NetworkImage(doctor.profileImage!) : null,
                  child: doctor.profileImage == null
                      ? Text(
                          doctor.fullName.isNotEmpty ? doctor.fullName[0].toUpperCase() : 'D',
                          style: const TextStyle(fontSize: 40, color: Color(0xFF3B82F6), fontWeight: FontWeight.bold),
                        )
                      : null,
                ),
                const SizedBox(height: 16),
                Text(doctor.fullName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(20)),
                  child: Text(doctor.department ?? doctor.subRole ?? 'Doctor', style: const TextStyle(color: Color(0xFF3B82F6), fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 32),
                _profileDetailRow(Icons.email_outlined, 'Email', doctor.email),
                const SizedBox(height: 16),
                _profileDetailRow(Icons.phone_outlined, 'Phone', doctor.mobileNumber ?? 'Not provided'),
                const SizedBox(height: 16),
                _profileDetailRow(Icons.badge_outlined, 'Hospital ID', doctor.uid),
                const SizedBox(height: 16),
                _profileDetailRow(
                  Icons.circle,
                  'Status',
                  isOnline ? 'Active' : 'Inactive',
                  iconColor: isOnline ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                  textColor: isOnline ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close Profile', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _profileDetailRow(IconData icon, String label, String value, {Color? iconColor, Color? textColor}) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: iconColor ?? const Color(0xFF64748B), size: 20),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.w600)),
            Text(value, style: TextStyle(fontSize: 15, color: textColor ?? const Color(0xFF334155), fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }
}
