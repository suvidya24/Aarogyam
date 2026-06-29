import 'package:aarogyam/screens/dashboard/doctor_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/providers/auth_provider.dart';
import 'package:intl/intl.dart';

class HospitalManagementScreen extends StatefulWidget {
  const HospitalManagementScreen({super.key});

  @override
  State<HospitalManagementScreen> createState() => _HospitalManagementScreenState();
}

class _HospitalManagementScreenState extends State<HospitalManagementScreen> {
  String _searchQuery = '';
  String _selectedFilter = 'All Staff';
  List<AppUser> _allStaff = [];
  bool _isLoading = true;

  final List<String> _filters = [
    'All Staff',
    'Admins',
    'Senior Doctors',
    'Junior Doctors',
    'Active',
    'Blocked',
    'Online',
    'Offline'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AppAuthProvider>().appUser;
      if (user != null && user.subRole == 'Junior Doctor') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You do not have permission to access Hospital Staff.')),
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DoctorDashboard()),
          (route) => false,
        );
      }
    });
    _fetchStaff();
  }

  Future<void> _fetchStaff() async {
    setState(() => _isLoading = true);
    try {
      // Fetch all non-patient users from Firestore
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isNotEqualTo: 'patient')
          .get();

      final staff = snapshot.docs.map((doc) {
        final data = doc.data();
        data['uid'] = doc.id;
        return AppUser.fromMap(data);
      }).where((user) => user.role != 'patient').toList(); // Filter out 'Patient' (case-insensitive) locally

      setState(() {
        _allStaff = staff;
      });
    } catch (e) {
      debugPrint('Error fetching staff: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _logActivity(String action, String targetName, String targetRole) async {
    final currentUser = context.read<AppAuthProvider>().appUser;
    if (currentUser == null) return;
    
    try {
      await FirebaseFirestore.instance.collection('staff_activities').add({
        'action': action,
        'targetName': targetName,
        'targetRole': targetRole,
        'performedBy': currentUser.fullName,
        'performedById': currentUser.uid,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Error logging activity: $e');
    }
  }

  Future<void> _blockAdmin(AppUser admin) async {
    final currentUser = context.read<AppAuthProvider>().appUser;
    try {
      await FirebaseFirestore.instance.collection('users').doc(admin.uid).update({
        'adminStatus': 'blocked',
        'isBlocked': true,
        'blockedBy': currentUser?.fullName ?? 'Senior Doctor',
        'blockedAt': FieldValue.serverTimestamp(),
        'blockReason': 'Suspended by Senior Doctor',
      });
      await _logActivity('Blocked', admin.fullName, admin.subRole ?? 'Admin');
      _fetchStaff();
    } catch (e) {
      debugPrint('Error blocking admin: $e');
    }
  }

  Future<void> _unblockAdmin(AppUser admin) async {
    final currentUser = context.read<AppAuthProvider>().appUser;
    try {
      await FirebaseFirestore.instance.collection('users').doc(admin.uid).update({
        'adminStatus': 'active',
        'isBlocked': false,
        'unblockedBy': currentUser?.fullName ?? 'Senior Doctor',
        'unblockedAt': FieldValue.serverTimestamp(),
      });
      await _logActivity('Restored', admin.fullName, admin.subRole ?? 'Admin');
      _fetchStaff();
    } catch (e) {
      debugPrint('Error unblocking admin: $e');
    }
  }

  Future<void> _deleteAdmin(AppUser admin) async {
    try {
      // Delete from Firestore
      await FirebaseFirestore.instance.collection('users').doc(admin.uid).delete();
      
      // Try to delete profile image if exists
      if (admin.profileImage != null && admin.profileImage!.isNotEmpty) {
        try {
          await FirebaseStorage.instance.refFromURL(admin.profileImage!).delete();
        } catch (_) {}
      }
      
      await _logActivity('Deleted', admin.fullName, admin.subRole ?? 'Admin');
      _fetchStaff();
    } catch (e) {
      debugPrint('Error deleting admin: $e');
    }
  }

  List<AppUser> get _filteredStaff {
    return _allStaff.where((user) {
      final matchesSearch = user.fullName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (user.employeeId?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          user.email.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (user.mobileNumber?.contains(_searchQuery) ?? false);
          
      if (!matchesSearch) return false;

      switch (_selectedFilter) {
        case 'Admins':
          return user.subRole == 'Admin';
        case 'Senior Doctors':
          return user.subRole == 'Senior Doctor';
        case 'Junior Doctors':
          return user.subRole == 'Junior Doctor';
        case 'Active':
          return user.adminStatus == 'active';
        case 'Blocked':
          return user.adminStatus == 'blocked';
        case 'Online':
          return user.dynamicAvailabilityStatus == 'Available';
        case 'Offline':
          return user.dynamicAvailabilityStatus != 'Available';
        case 'All Staff':
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1400;
    final isLaptop = width >= 1000 && width < 1400;
    final isTablet = width >= 700 && width < 1000;
    final isMobile = width < 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F9FF),
      appBar: AppBar(
        title: const Text('Hospital Staff Management', style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E293B),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _fetchStaff,
            tooltip: 'Refresh Staff',
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(isDesktop ? 24 : (isTablet ? 20 : 16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryDashboard(isDesktop, isLaptop, isTablet, isMobile),
                  const SizedBox(height: 32),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildFiltersAndSearch(),
                            const SizedBox(height: 24),
                            _buildStaffGrid(isDesktop, isLaptop, isTablet, isMobile),
                          ],
                        ),
                      ),

                    ],
                  ),

                ],
              ),
            ),
    );
  }

  Widget _buildSummaryDashboard(bool isDesktop, bool isLaptop, bool isTablet, bool isMobile) {
    int total = _allStaff.length;
    int admins = _allStaff.where((u) => u.subRole == 'Admin').length;
    int snrDocs = _allStaff.where((u) => u.subRole == 'Senior Doctor').length;
    int jnrDocs = _allStaff.where((u) => u.subRole == 'Junior Doctor').length;
    int blocked = _allStaff.where((u) => u.adminStatus == 'blocked').length;
    int online = _allStaff.where((u) => u.dynamicAvailabilityStatus == 'Available').length;

    int crossAxisCount = (isDesktop || isLaptop) ? 6 : (isTablet ? 3 : 2);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _SummaryCard(
          title: 'Total Staff',
          count: total,
          gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF60A5FA)]),
          icon: Icons.groups_rounded,
        ),
        _SummaryCard(
          title: 'Admins',
          count: admins,
          gradient: const LinearGradient(colors: [Color(0xFFA855F7), Color(0xFFC084FC)]),
          icon: Icons.admin_panel_settings_rounded,
        ),
        _SummaryCard(
          title: 'Senior Docs',
          count: snrDocs,
          gradient: const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)]),
          icon: Icons.workspace_premium_rounded,
        ),
        _SummaryCard(
          title: 'Junior Docs',
          count: jnrDocs,
          gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF34D399)]),
          icon: Icons.medical_services_rounded,
        ),
        _SummaryCard(
          title: 'Online',
          count: online,
          gradient: const LinearGradient(colors: [Color(0xFF14B8A6), Color(0xFF2DD4BF)]),
          icon: Icons.wifi_rounded,
        ),
        _SummaryCard(
          title: 'Blocked',
          count: blocked,
          gradient: const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFF87171)]),
          icon: Icons.block_rounded,
        ),
      ],
    );
  }

  Widget _buildFiltersAndSearch() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by name, employee ID, email, phone...',
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6366F1)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            ),
            onChanged: (val) => setState(() => _searchQuery = val),
          ),
        ),
        const SizedBox(height: 24),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: _filters.map((filter) {
              final isSelected = _selectedFilter == filter;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: InkWell(
                  onTap: () => setState(() => _selectedFilter = filter),
                  borderRadius: BorderRadius.circular(30),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF818CF8)])
                          : null,
                      color: isSelected ? null : Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ]
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 5,
                                offset: const Offset(0, 2),
                              )
                            ],
                      border: Border.all(
                        color: isSelected ? Colors.transparent : Colors.grey.shade200,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          const Icon(Icons.check_circle_rounded, color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                        ],
                        Text(
                          filter,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.blueGrey,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildStaffGrid(bool isDesktop, bool isLaptop, bool isTablet, bool isMobile) {
    final staffList = _filteredStaff;
    if (staffList.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(Icons.search_off_rounded, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text('No staff members found', style: TextStyle(fontSize: 18, color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    int crossAxisCount = isDesktop ? 4 : (isLaptop ? 3 : (isTablet ? 2 : 1));
    double mainAxisExtent;
    if (isDesktop) {
      mainAxisExtent = 380;
    } else if (isLaptop) {
      mainAxisExtent = 390;
    } else if (isTablet) {
      mainAxisExtent = 400;
    } else {
      mainAxisExtent = 420;
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 24,
        mainAxisSpacing: 24,
        mainAxisExtent: mainAxisExtent,
      ),
      itemCount: staffList.length,
      itemBuilder: (context, index) {
        return _StaffCardWidget(
          user: staffList[index],
          onBlock: () => _confirmBlock(staffList[index]),
          onUnblock: () => _confirmUnblock(staffList[index]),
          onDelete: () => _confirmDelete(staffList[index]),
          onViewProfile: () => _showProfileDialog(staffList[index]),
        );
      },
    );
  }

  void _confirmBlock(AppUser admin) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.block_rounded, color: Colors.red),
            SizedBox(width: 12),
            Text('Block Doctor Account'),
          ],
        ),
        content: const Text(
            'You are about to block this doctor.\n\nWhile blocked:\n• The doctor cannot log in.\n• The doctor cannot access the dashboard.\n• The doctor cannot receive new appointments.\n• Existing medical records remain unchanged.\n• Existing appointments remain stored.\n• Patient history remains available.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(context);
              _blockAdmin(admin);
            },
            child: const Text('Block Doctor'),
          ),
        ],
      ),
    );
  }

  void _confirmUnblock(AppUser admin) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.green),
            SizedBox(width: 12),
            Text('Unblock Doctor Account'),
          ],
        ),
        content: const Text('This doctor will regain access to the Aarogyam Hospital System.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(context);
              _unblockAdmin(admin);
            },
            child: const Text('Unblock'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(AppUser admin) {
    final controller = TextEditingController();
    bool isEnabled = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 32),
              SizedBox(width: 12),
              Text('Delete Administrator', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This action cannot be undone.\nAll administrator data will be permanently removed.',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 20),
              const Text('Type DELETE to confirm:'),
              const SizedBox(height: 8),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red, width: 2),
                  ),
                ),
                onChanged: (val) {
                  setState(() => isEnabled = val == 'DELETE');
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isEnabled ? Colors.red : Colors.red.shade200,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              onPressed: isEnabled
                  ? () {
                      Navigator.pop(context);
                      _deleteAdmin(admin);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Administrator successfully deleted')),
                      );
                    }
                  : null,
              child: const Text('Permanently Delete'),
            ),
          ],
        ),
      ),
    );
  }

  void _showProfileDialog(AppUser user) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          width: 450,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: Colors.indigo.withValues(alpha: 0.1),
                backgroundImage: (user.profileImage != null && user.profileImage!.isNotEmpty)
                    ? NetworkImage(user.profileImage!)
                    : null,
                child: (user.profileImage == null || user.profileImage!.isEmpty)
                    ? Text(user.fullName[0].toUpperCase(), style: const TextStyle(fontSize: 32, color: Colors.indigo))
                    : null,
              ),
              const SizedBox(height: 16),
              Text(user.fullName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text(user.subRole ?? 'Staff', style: const TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              _ProfileDetailRow(icon: Icons.badge_rounded, label: 'Employee ID', value: user.employeeId ?? 'N/A'),
              _ProfileDetailRow(icon: Icons.email_rounded, label: 'Email', value: user.email),
              _ProfileDetailRow(icon: Icons.phone_rounded, label: 'Phone', value: user.mobileNumber ?? 'N/A'),
              _ProfileDetailRow(icon: Icons.business_rounded, label: 'Department', value: user.department ?? 'N/A'),
              _ProfileDetailRow(
                icon: Icons.calendar_today_rounded,
                label: 'Created On',
                value: DateFormat('MMM dd, yyyy').format(user.createdAt),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProfileDetailRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.blueGrey.shade50, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: Colors.blueGrey, size: 20),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          )
        ],
      ),
    );
  }
}

class _SummaryCard extends StatefulWidget {
  final String title;
  final int count;
  final LinearGradient gradient;
  final IconData icon;

  const _SummaryCard({required this.title, required this.count, required this.gradient, required this.icon});

  @override
  State<_SummaryCard> createState() => _SummaryCardState();
}

class _SummaryCardState extends State<_SummaryCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(20),
        transform: Matrix4.translationValues(0.0, _isHovered ? -4.0 : 0.0, 0.0),
        decoration: BoxDecoration(
          gradient: widget.gradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: widget.gradient.colors.first.withValues(alpha: _isHovered ? 0.4 : 0.2),
              blurRadius: _isHovered ? 20 : 10,
              offset: Offset(0, _isHovered ? 10 : 5),
            )
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              right: -20,
              top: -20,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(widget.icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(widget.count.toString(), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(widget.title, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StaffCardWidget extends StatefulWidget {
  final AppUser user;
  final VoidCallback onBlock;
  final VoidCallback onUnblock;
  final VoidCallback onDelete;
  final VoidCallback onViewProfile;

  const _StaffCardWidget({
    required this.user,
    required this.onBlock,
    required this.onUnblock,
    required this.onDelete,
    required this.onViewProfile,
  });

  @override
  State<_StaffCardWidget> createState() => _StaffCardWidgetState();
}

class _StaffCardWidgetState extends State<_StaffCardWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final isBlocked = user.isBlocked || user.adminStatus == 'blocked';
    final isOnline = user.dynamicAvailabilityStatus == 'Available';
    final isAdmin = user.subRole == 'Admin';
    final isCurrentUser = context.read<AppAuthProvider>().appUser?.uid == user.uid;

    LinearGradient gradient;
    if (isBlocked) {
      gradient = const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFB91C1C)], begin: Alignment.topLeft, end: Alignment.bottomRight);
    } else if (!isOnline) {
      gradient = const LinearGradient(colors: [Color(0xFF94A3B8), Color(0xFF64748B)], begin: Alignment.topLeft, end: Alignment.bottomRight);
    } else if (user.subRole == 'Admin') {
      gradient = const LinearGradient(colors: [Color(0xFFA855F7), Color(0xFF6366F1)], begin: Alignment.topLeft, end: Alignment.bottomRight);
    } else if (user.subRole == 'Senior Doctor') {
      gradient = const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFFA855F7)], begin: Alignment.topLeft, end: Alignment.bottomRight);
    } else if (user.subRole == 'Junior Doctor') {
      gradient = const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF059669)], begin: Alignment.topLeft, end: Alignment.bottomRight);
    } else {
      gradient = const LinearGradient(colors: [Color(0xFF6366F1), Color(0xFF4F46E5)], begin: Alignment.topLeft, end: Alignment.bottomRight);
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0.0, _isHovered ? -6.0 : 0.0, 0.0)
          // ignore: deprecated_member_use
          ..scale(_isHovered ? 1.02 : 1.0),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withValues(alpha: _isHovered ? 0.5 : 0.2),
              blurRadius: _isHovered ? 24 : 12,
              offset: Offset(0, _isHovered ? 12 : 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -30,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Column(
                children: [
                  if (isBlocked)
                    Container(
                      width: double.infinity,
                      color: Colors.red.withValues(alpha: 0.8),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      alignment: Alignment.center,
                      child: const Text('🔴 Blocked', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    )
                  else
                    Container(
                      width: double.infinity,
                      color: Colors.green.withValues(alpha: 0.8),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      alignment: Alignment.center,
                      child: const Text('🟢 Active', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Stack(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _isHovered ? Colors.white : Colors.white.withValues(alpha: 0.5),
                                    width: 2,
                                  ),
                                  boxShadow: _isHovered
                                      ? [BoxShadow(color: Colors.white.withValues(alpha: 0.5), blurRadius: 10)]
                                      : [],
                                ),
                                child: CircleAvatar(
                                  radius: 36,
                                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                                  backgroundImage: (user.profileImage != null && user.profileImage!.isNotEmpty)
                                      ? NetworkImage(user.profileImage!)
                                      : null,
                                  child: (user.profileImage == null || user.profileImage!.isEmpty)
                                      ? Text(user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?', style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold))
                                      : null,
                                ),
                              ),
                              Positioned(
                                bottom: 4,
                                right: 4,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: isBlocked ? Colors.redAccent : (isOnline ? Colors.greenAccent : Colors.grey.shade400),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            user.fullName,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              user.subRole ?? 'Staff',
                              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (user.designation != null && user.designation!.isNotEmpty)
                            Text(
                              user.designation!,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w500),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          const Spacer(),
                          if (user.employeeId != null && user.employeeId!.isNotEmpty)
                            _CardDetailRow(icon: Icons.badge_outlined, text: user.employeeId!),
                          if (user.department != null && user.department!.isNotEmpty)
                            _CardDetailRow(icon: Icons.business_outlined, text: user.department!),
                          _CardDetailRow(icon: Icons.email_outlined, text: user.email),
                          const Spacer(),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: widget.onViewProfile,
                                  icon: const Icon(Icons.person_rounded, size: 18),
                                  label: const Text('View Profile'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: gradient.colors.first,
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    elevation: _isHovered ? 4 : 0,
                                  ),
                                ),
                              ),
                              if (isAdmin && !isCurrentUser) ...[
                                const SizedBox(width: 8),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  color: Colors.white,
                                  onSelected: (val) {
                                    if (val == 'block') widget.onBlock();
                                    if (val == 'unblock') widget.onUnblock();
                                    if (val == 'delete') widget.onDelete();
                                  },
                                  itemBuilder: (context) => [
                                    if (!isBlocked)
                                      const PopupMenuItem(value: 'block', child: Row(children: [Icon(Icons.block, color: Colors.orange, size: 20), SizedBox(width: 12), Text('Block Doctor')]))
                                    else
                                      const PopupMenuItem(value: 'unblock', child: Row(children: [Icon(Icons.check_circle, color: Colors.green, size: 20), SizedBox(width: 12), Text('Unblock Doctor')])),
                                  ],
                                ),
                              ]
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardDetailRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _CardDetailRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.7)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.left,
            ),
          ),
        ],
      ),
    );
  }
}
