import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/services/cloudinary_service.dart';

import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/providers/auth_provider.dart';

class JuniorProfileTheme {
  static const primary = Color(0xFFFBC02D);
  static const secondary = Color(0xFFFFE082);
  static const bgStart = Color(0xFFF5F7FA);
  static const danger = Color(0xFFEF4444);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFFFC107);
  static const border = Color(0xFFE5E7EB);
  static const textPrimary = Color(0xFF212121);
  static const textSecondary = Color(0xFF616161);
  static BorderRadius largeRadius = BorderRadius.circular(24);
  
  static const heading = TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: textPrimary);
  static const title = TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary);
  static const body = TextStyle(fontSize: 14, color: textSecondary);
  
  static final btnPrimary = primary;
  static final btnSecondary = primary.withValues(alpha: 0.2);
}

class JuniorDoctorProfileView extends StatefulWidget {
  const JuniorDoctorProfileView({super.key, required this.onLogout, required this.isWebLayout});
  final VoidCallback onLogout;
  final bool isWebLayout;

  @override
  State<JuniorDoctorProfileView> createState() => _JuniorDoctorProfileViewState();
}

class _JuniorDoctorProfileViewState extends State<JuniorDoctorProfileView> {
  bool _isUploading = false;
  bool _isEditing = false;
  
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _departmentController = TextEditingController();
  final _designationController = TextEditingController();
  final _employeeIdController = TextEditingController();
  final _licenseController = TextEditingController();
  final _qualificationController = TextEditingController();
  final _experienceController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _departmentController.dispose();
    _designationController.dispose();
    _employeeIdController.dispose();
    _licenseController.dispose();
    _qualificationController.dispose();
    _experienceController.dispose();
    super.dispose();
  }

  void _populateForm(AppUser user, Map<String, dynamic> data) {
    if (!_isEditing) {
      _nameController.text = user.fullName;
      _emailController.text = user.email;
      _phoneController.text = user.mobileNumber ?? '';
      _departmentController.text = user.department ?? 'Cardiology';
      _designationController.text = user.designation ?? 'Department Head';
      _employeeIdController.text = user.employeeId ?? 'SDR-${DateTime.now().year}-${user.uid.substring(0, 3).toUpperCase()}';
      
      _licenseController.text = data['licenseNumber'] ?? 'MED-12345';
      _qualificationController.text = data['qualification'] ?? 'MBBS, MD';
      _experienceController.text = data['experience']?.toString() ?? '15';
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    
    final auth = context.read<AppAuthProvider>();
    final userId = auth.firebaseUser?.uid;
    if (userId == null) return;

    try {
      setState(() => _isUploading = true);

      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'mobileNumber': _phoneController.text.trim(),
        'department': _departmentController.text.trim(),
        'designation': _designationController.text.trim(),
        'employeeId': _employeeIdController.text.trim(),
        'licenseNumber': _licenseController.text.trim(),
        'qualification': _qualificationController.text.trim(),
        'experience': _experienceController.text.trim(),
      });

      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile Updated Successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed To Update Profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _updateProfileImage() async {
    await CloudinaryService().pickAndUploadProfileImage(
      context: context,
      onLoading: (isLoading) {
        if (mounted) {
          setState(() => _isUploading = isLoading);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final userId = auth.firebaseUser?.uid;
    
    if (userId == null) return const Center(child: CircularProgressIndicator());

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(userId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: Text('Failed to load profile.'));
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        userData['uid'] = userId;
        final user = AppUser.fromMap(userData);
        
        _populateForm(user, userData);

        final width = MediaQuery.sizeOf(context).width;
        final isLargeScreen = width > 900;

        return SingleChildScrollView(
          child: Stack(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.isWebLayout ? 32 : 16,
                  vertical: 24,
                ),
                child: isLargeScreen
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 1,
                            child: _buildLeftColumn(context, user, userData),
                          ),
                          const SizedBox(width: 32),
                          Expanded(
                            flex: 2,
                            child: _buildRightColumn(context, user, userData),
                          ),
                        ],
                      )
                    : _buildMobileLayout(context, user, userData),
              ),
              if (_isUploading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black26,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                ),
            ],
          ),
        );
      }
    );
  }

  Widget _buildMobileLayout(BuildContext context, AppUser user, Map<String, dynamic> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProfileCard(user, data),
        const SizedBox(height: 32),
        const _InteractiveDoctorAnalytics(),
        const SizedBox(height: 40),
        _buildLogoutSection(),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildLeftColumn(BuildContext context, AppUser user, Map<String, dynamic> data) {
    return Column(
      children: [
        _buildProfileCard(user, data),
        const SizedBox(height: 24),
        _buildLogoutSection(),
      ],
    );
  }

  Widget _buildRightColumn(BuildContext context, AppUser user, Map<String, dynamic> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _InteractiveDoctorAnalytics(),
      ],
    );
  }

  Widget _buildProfileCard(AppUser user, Map<String, dynamic> data) {
    final imageUrl = user.profileImage;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: JuniorProfileTheme.largeRadius,
        border: Border.all(color: JuniorProfileTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: JuniorProfileTheme.largeRadius,
        child: Column(
          children: [
            Container(
              height: 120,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFF8DC), Color(0xFFFFD54F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -20,
                    top: -20,
                    child: Icon(Icons.medical_services_rounded, size: 100, color: JuniorProfileTheme.textPrimary.withValues(alpha: 0.05)),
                  ),
                ],
              ),
            ),
            Container(
              transform: Matrix4.translationValues(0, -50, 0),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: CircleAvatar(
                            radius: 56,
                            backgroundColor: JuniorProfileTheme.bgStart,
                            backgroundImage: (imageUrl != null && imageUrl.isNotEmpty)
                                ? NetworkImage(imageUrl) as ImageProvider<Object>
                                : null,
                            child: (imageUrl == null || imageUrl.isEmpty)
                                ? const Icon(Icons.person, size: 60, color: JuniorProfileTheme.primary)
                                : null,
                          ),
                        ).animate().scale(delay: 200.ms, duration: 400.ms, curve: Curves.easeOutBack),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _updateProfileImage,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: JuniorProfileTheme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: [BoxShadow(color: JuniorProfileTheme.primary.withValues(alpha: 0.3), blurRadius: 8)],
                              ),
                              child: const Icon(Icons.photo_camera_rounded, color: Colors.white, size: 16),
                            ),
                          ).animate().scale(delay: 400.ms),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!_isEditing) ...[
                      Text(
                        user.fullName,
                        style: JuniorProfileTheme.heading,
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        user.designation ?? 'Department Head',
                        style: JuniorProfileTheme.body.copyWith(color: JuniorProfileTheme.primary, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: JuniorProfileTheme.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 8, color: JuniorProfileTheme.success),
                            SizedBox(width: 6),
                            Text('Available', style: TextStyle(color: JuniorProfileTheme.success, fontSize: 12, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (!_isEditing)
                          ElevatedButton.icon(
                            onPressed: () => setState(() => _isEditing = true),
                            icon: const Icon(Icons.edit_rounded, size: 18),
                            label: const Text('Edit Profile'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: JuniorProfileTheme.btnPrimary,
                              foregroundColor: JuniorProfileTheme.textPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          )
                        else ...[
                          TextButton(
                            onPressed: () {
                              setState(() => _isEditing = false);
                              _populateForm(user, data);
                            },
                            style: TextButton.styleFrom(
                              backgroundColor: JuniorProfileTheme.btnSecondary,
                              foregroundColor: JuniorProfileTheme.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text('Cancel'),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _saveChanges,
                            icon: const Icon(Icons.save_rounded, size: 18),
                            label: const Text('Save Changes'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: JuniorProfileTheme.btnPrimary,
                              foregroundColor: JuniorProfileTheme.textPrimary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ]
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: JuniorProfileTheme.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: _buildInfoCard(user, data),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(AppUser user, Map<String, dynamic> data) {
    if (_isEditing) {
      return Column(
        children: [
          _buildSectionHeader('Personal Information'),
          _buildEditableField('Full Name', Icons.person_rounded, _nameController, 
              validator: (v) => v == null || v.isEmpty ? 'Name cannot be empty' : null),
          _buildEditableField('Email Address', Icons.alternate_email_rounded, _emailController),
          _buildEditableField('Phone Number', Icons.phone_android_rounded, _phoneController),
          
          _buildSectionHeader('Professional Information'),
          _buildEditableField('Medical License', Icons.verified_rounded, _licenseController),
          _buildEditableField('Qualification', Icons.school_rounded, _qualificationController),
          _buildEditableField('Years Experience', Icons.work_history_rounded, _experienceController),

          _buildSectionHeader('Hospital Authority'),
          _buildEditableField('Department', Icons.domain_rounded, _departmentController),
          _buildEditableField('Designation', Icons.work_rounded, _designationController),
          _buildEditableField('Employee ID', Icons.badge_rounded, _employeeIdController),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('Personal Information'),
          _ProfileItem(icon: Icons.alternate_email_rounded, title: 'Email Address', val: user.email),
          _ProfileItem(icon: Icons.phone_android_rounded, title: 'Phone Number', val: user.mobileNumber ?? '+91 98765 43210'),
          _ProfileItem(icon: Icons.calendar_today_rounded, title: 'Joining Date', val: '${user.createdAt.day} ${_getMonthName(user.createdAt.month)} ${user.createdAt.year}'),

          _buildSectionHeader('Professional Information'),
          _ProfileItem(icon: Icons.verified_rounded, title: 'Medical License Number', val: data['licenseNumber'] ?? 'MED-12345'),
          _ProfileItem(icon: Icons.school_rounded, title: 'Qualification', val: data['qualification'] ?? 'MBBS, MD'),
          _ProfileItem(icon: Icons.work_history_rounded, title: 'Years of Experience', val: '${data['experience'] ?? 15} Years'),

          _buildSectionHeader('Hospital Authority'),
          _ProfileItem(icon: Icons.badge_rounded, title: 'Employee ID', val: user.employeeId ?? 'SDR-${DateTime.now().year}-${user.uid.substring(0, 3).toUpperCase()}'),
          _ProfileItem(icon: Icons.domain_rounded, title: 'Department', val: user.department ?? 'Cardiology'),
          _ProfileItem(icon: Icons.work_rounded, title: 'Position', val: user.designation ?? 'Department Head'),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Row(
        children: [
          Expanded(child: Divider(color: JuniorProfileTheme.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(title.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
          ),
          Expanded(child: Divider(color: JuniorProfileTheme.border)),
        ],
      ),
    );
  }

  Widget _buildEditableField(String label, IconData icon, TextEditingController controller, {String? Function(String?)? validator}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: JuniorProfileTheme.primary),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  Widget _buildLogoutSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.red.withValues(alpha: 0.1)),
      ),
      child: ListTile(
        onTap: widget.onLogout,
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.logout_rounded, color: Colors.white),
        ),
        title: const Text('Logout Session', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
        subtitle: const Text('Sign out of your Junior Doctor portal'),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.red),
      ),
    );
  }
}

class _ProfileItem extends StatelessWidget {
  const _ProfileItem({required this.title, required this.val, required this.icon});
  final String title, val;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: JuniorProfileTheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: JuniorProfileTheme.primary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(val, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: JuniorProfileTheme.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InteractiveDoctorAnalytics extends StatefulWidget {
  const _InteractiveDoctorAnalytics();

  @override
  State<_InteractiveDoctorAnalytics> createState() => _InteractiveDoctorAnalyticsState();
}

class _InteractiveDoctorAnalyticsState extends State<_InteractiveDoctorAnalytics> {
  int _selectedIndex = 0;
  String _selectedGraphPeriod = 'Monthly';

  final List<String> _titles = [
    'Patient Treatment Trend',
    'Consultation Performance Trend',
    'Medical Reports Trend',
    'Prescription Activity Trend',
  ];

  final List<List<double>> _chartData = [
    [25, 40, 38, 55, 72, 65, 84, 92, 105, 120, 138, 150], // Patients
    [20, 35, 30, 48, 65, 60, 78, 85, 95, 110, 125, 140],  // Consultations
    [10, 15, 12, 25, 35, 30, 45, 55, 65, 80, 95, 105],    // Reports
    [22, 38, 36, 50, 68, 62, 80, 88, 100, 115, 130, 145], // Prescriptions
  ];

  Widget _buildStatCard(int index) {
    switch (index) {
      case 0:
        return _MiniStatCard(
          label: 'Patients Handled',
          val: '1,248',
          icon: Icons.people_alt_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF0D9488), Color(0xFF06B6D4)]),
          isSelected: _selectedIndex == 0,
          onTap: () => setState(() => _selectedIndex = 0),
        );
      case 1:
        return _MiniStatCard(
          label: 'Completed Consults',
          val: '856',
          icon: Icons.check_circle_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF10B981), Color(0xFF14B8A6)]),
          isSelected: _selectedIndex == 1,
          onTap: () => setState(() => _selectedIndex = 1),
        );
      case 2:
        return _MiniStatCard(
          label: 'Reports Uploaded',
          val: '342',
          icon: Icons.description_rounded,
          gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF06B6D4)]),
          isSelected: _selectedIndex == 2,
          onTap: () => setState(() => _selectedIndex = 2),
        );
      case 3:
      default:
        return _MiniStatCard(
          label: 'Prescriptions Written',
          val: '1,105',
          icon: Icons.medication_rounded,
          gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFEC4899)]),
          isSelected: _selectedIndex == 3,
          onTap: () => setState(() => _selectedIndex = 3),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1200;
    final isLaptop = width >= 900 && width < 1200;
    final isTablet = width >= 700 && width < 900;

    Widget statGrid;
    if (isDesktop) {
      statGrid = Row(
        children: [
          Expanded(child: _buildStatCard(0)),
          const SizedBox(width: 16),
          Expanded(child: _buildStatCard(1)),
          const SizedBox(width: 16),
          Expanded(child: _buildStatCard(2)),
          const SizedBox(width: 16),
          Expanded(child: _buildStatCard(3)),
        ],
      );
    } else if (isLaptop || isTablet) {
      statGrid = Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildStatCard(0)),
              const SizedBox(width: 16),
              Expanded(child: _buildStatCard(1)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildStatCard(2)),
              const SizedBox(width: 16),
              Expanded(child: _buildStatCard(3)),
            ],
          ),
        ],
      );
    } else {
      statGrid = Column(
        children: [
          _buildStatCard(0),
          const SizedBox(height: 16),
          _buildStatCard(1),
          const SizedBox(height: 16),
          _buildStatCard(2),
          const SizedBox(height: 16),
          _buildStatCard(3),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Doctor Statistics', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B))),
        const SizedBox(height: 16),
        statGrid,
        const SizedBox(height: 24),
        _buildGraph(),
        const SizedBox(height: 24),
        _SummaryRow(),
      ],
    );
  }

  Widget _buildGraph() {
    final data = _chartData[_selectedIndex];
    double maxY = data.reduce((a, b) => a > b ? a : b) + 20;

    final color = switch (_selectedIndex) {
      0 => const Color(0xFF0D9488),
      1 => const Color(0xFF10B981),
      2 => const Color(0xFF3B82F6),
      _ => const Color(0xFFF97316),
    };

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: const Color(0xFF3B82F6).withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                      child: Icon(Icons.bar_chart_rounded, color: color),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_titles[_selectedIndex], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                          const SizedBox(height: 4),
                          const Text('Monthly consultation progress', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.grey.shade200)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedGraphPeriod,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Colors.grey),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                    isDense: true,
                    items: ['Today', 'Weekly', 'Monthly', 'Yearly'].map((String value) {
                      return DropdownMenuItem<String>(value: value, child: Text(value));
                    }).toList(),
                    onChanged: (newValue) {
                      if (newValue != null) setState(() => _selectedGraphPeriod = newValue);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          SizedBox(
            height: 300,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: 20,
                  verticalInterval: 1,
                  getDrawingHorizontalLine: (value) => FlLine(color: const Color(0xFF3B82F6).withValues(alpha: 0.05), strokeWidth: 1),
                  getDrawingVerticalLine: (value) => FlLine(color: const Color(0xFF3B82F6).withValues(alpha: 0.05), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
                        if (value.toInt() < 0 || value.toInt() >= months.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(months[value.toInt()], style: const TextStyle(color: Colors.blueGrey, fontSize: 11, fontWeight: FontWeight.w600)),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 40,
                      reservedSize: 42,
                      getTitlesWidget: (value, meta) {
                        return Text(value.toInt().toString(), style: const TextStyle(color: Colors.blueGrey, fontSize: 11, fontWeight: FontWeight.w600));
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: 11,
                minY: 0,
                maxY: maxY,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (touchedSpot) => const Color(0xFF1E293B),
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        return LineTooltipItem(
                          '${spot.y.toInt()}',
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: List.generate(data.length, (index) => FlSpot(index.toDouble(), data[index])),
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: color,
                    barWidth: 4,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                        radius: 5,
                        color: Colors.white,
                        strokeWidth: 2,
                        strokeColor: color,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [color.withValues(alpha: 0.2), color.withValues(alpha: 0.0)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ).animate(key: ValueKey(_selectedIndex)).fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0, duration: 400.ms, curve: Curves.easeOutQuad),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width > 1200;
    final isTablet = width > 700;

    final cards = [
      _buildSummaryCard(Icons.people_alt_rounded, 'Total Patients This Year', '12,450', Colors.indigo),
      _buildSummaryCard(Icons.calendar_month_rounded, 'Average Per Month', '1,037', Colors.teal),
      _buildSummaryCard(Icons.trending_up_rounded, 'Highest Month', 'Oct (1,520)', Colors.orange),
      _buildSummaryCard(Icons.show_chart_rounded, 'Growth Rate', '+18.5%', Colors.green),
    ];

    if (isDesktop) {
      return Row(children: cards.map((c) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: c))).toList());
    } else if (isTablet) {
      return Column(
        children: [
          Row(children: [Expanded(child: cards[0]), const SizedBox(width: 12), Expanded(child: cards[1])]),
          const SizedBox(height: 12),
          Row(children: [Expanded(child: cards[2]), const SizedBox(width: 12), Expanded(child: cards[3])]),
        ],
      );
    } else {
      return Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 12), child: c)).toList());
    }
  }

  Widget _buildSummaryCard(IconData icon, String title, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(val, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.black87)),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatefulWidget {
  const _MiniStatCard({
    required this.label, 
    required this.val, 
    required this.gradient,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });
  
  final String label, val;
  final LinearGradient gradient;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_MiniStatCard> createState() => _MiniStatCardState();
}

class _MiniStatCardState extends State<_MiniStatCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          transform: Matrix4.translationValues(0.0, _isHovered ? -5.0 : 0.0, 0.0)
            * Matrix4.diagonal3Values(_isHovered ? 1.02 : 1.0, _isHovered ? 1.02 : 1.0, 1.0),
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.isSelected ? Colors.white : Colors.white.withValues(alpha: 0.3), 
              width: widget.isSelected ? 2 : 1
            ),
            boxShadow: [
              BoxShadow(
                color: widget.gradient.colors.first.withValues(alpha: _isHovered ? 0.3 : 0.1), 
                blurRadius: _isHovered ? 16 : 8, 
                offset: Offset(0, _isHovered ? 8 : 4),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -10,
                top: -10,
                child: AnimatedScale(
                  scale: _isHovered ? 1.1 : 1.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(widget.icon, size: 60, color: JuniorProfileTheme.textPrimary.withValues(alpha: 0.05)),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(widget.icon, color: Colors.white, size: 24),
                  ),
                  const SizedBox(height: 12),
                  Text(widget.val, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text(
                    widget.label.toUpperCase(),
                    style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600, letterSpacing: 0.5),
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
