import 'package:flutter/material.dart';
import 'package:aarogyam/widgets/patient_name_display.dart';
import 'package:aarogyam/utils/file_download_helper.dart';
import 'package:aarogyam/utils/pdf_generator.dart';
import 'package:intl/intl.dart';
import 'package:aarogyam/models/diet_wellness_plan.dart';
import 'package:aarogyam/models/app_user.dart';
import 'package:aarogyam/services/user_service.dart';
import 'package:aarogyam/services/diet_wellness_service.dart';
import 'package:aarogyam/utils/app_colors.dart';

class DietPlanScreen extends StatefulWidget {
  final String patientId;
  final String? appointmentId;
  final DietWellnessPlan? initialPlan;

  const DietPlanScreen({
    super.key,
    required this.patientId,
    this.appointmentId,
    this.initialPlan,
  });

  @override
  State<DietPlanScreen> createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends State<DietPlanScreen> {
  AppUser? _patient;
  DietWellnessPlan? _selectedPlan;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final user = await UserService().getUser(widget.patientId);
      if (mounted) {
        setState(() {
          _patient = user;
          if (widget.initialPlan != null) {
            _selectedPlan = widget.initialPlan;
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  double _calculateBMI(double? h, double? w) {
    if (h == null || w == null || h <= 0) return 0.0;
    double heightInMeters = h / 100;
    return w / (heightInMeters * heightInMeters);
  }

  void _showActionSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.primaryGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

    @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _selectedPlan == null || widget.initialPlan != null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_selectedPlan != null && widget.initialPlan == null) {
          setState(() {
            _selectedPlan = null;
          });
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundSoftWhite,
        appBar: AppBar(
          leading: (_selectedPlan != null && widget.initialPlan == null)
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    setState(() {
                      _selectedPlan = null;
                    });
                  },
                )
              : null,
          title: Text(_selectedPlan != null ? 'Diet Plan Details' : 'Diet Plan History', style: const TextStyle(fontWeight: FontWeight.bold)),
          flexibleSpace: Container(
            decoration: const BoxDecoration(gradient: AppColors.headerGradient),
          ),
          foregroundColor: Colors.white,
          elevation: 0,
          actions: _selectedPlan != null
              ? [
                  IconButton(
                    icon: const Icon(Icons.picture_as_pdf_rounded),
                    tooltip: 'Download PDF',
                    onPressed: () async {
                      _showActionSnackbar('Generating PDF...');
                      try {
                        final pdfBytes = await PdfGenerator.generateDietPlanPdf(_selectedPlan!);
                        final filename = 'DietPlan.pdf';
                        final savedPath = await FileDownloadHelper.savePdf(pdfBytes, filename);
                        if (savedPath != null) {
                          _showActionSnackbar('Saved to ');
                        } else {
                          _showActionSnackbar('Failed to save PDF');
                        }
                      } catch (e) {
                         _showActionSnackbar('Error generating PDF');
                      }
                    },
                  ),
                ]
              : null,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen))
            : (_selectedPlan != null)
                ? _buildDoctorPlan()
                : _buildHistoryList(),
      ),
    );
  }

  Widget _buildHistoryList() {
    return StreamBuilder<List<DietWellnessPlan>>(
      stream: widget.appointmentId != null
          ? DietWellnessService().getPlansByAppointmentStream(widget.appointmentId!)
          : DietWellnessService().getAllPlansStream(widget.patientId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primaryGreen));
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error loading diet plans: '));
        }
        final plans = snapshot.data ?? [];
        if (plans.isEmpty) {
          return _buildEmptyState();
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: plans.length,
          itemBuilder: (context, index) {
            final plan = plans[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  backgroundColor: AppColors.primaryGreen.withValues(alpha: 0.1),
                  child: const Icon(Icons.restaurant_menu_rounded, color: AppColors.primaryGreen),
                ),
                title: PatientNameDisplay(
                  patientId: plan.patientId,
                  initialName: plan.patientName,
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text('Prepared By: ${plan.creatorName} (${plan.creatorRole})', style: const TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: 4),
                    Text(
                      'Duration: ${DateFormat('dd MMM').format(plan.startDate)} - ${DateFormat('dd MMM').format(plan.endDate)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.primaryGreen),
                onTap: () {
                  setState(() {
                    _selectedPlan = plan;
                  });
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDoctorPlan() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          _buildPatientHeader(),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDoctorInfoCard(),
                const SizedBox(height: 16),
                _buildDietDurationCard(),
                const SizedBox(height: 24),
                const Text('Prescribed Meal Plan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                const SizedBox(height: 12),
                _buildMealPlanSection(),
                const SizedBox(height: 24),
                const Text('Doctor Remarks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark)),
                const SizedBox(height: 12),
                _buildDoctorRemarksCard(),
                const SizedBox(height: 24),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientHeader() {
    double bmi = _calculateBMI(_patient?.height, _patient?.weight);
    Color bmiColor = Colors.grey;
    
    if (bmi > 0) {
      if (bmi < 18.5) {
        bmiColor = Colors.orange;
      } else if (bmi >= 18.5 && bmi <= 24.9) {
        bmiColor = Colors.green;
      } else if (bmi >= 25 && bmi <= 29.9) {
        bmiColor = Colors.orange;
      } else {
        bmiColor = Colors.red;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.primaryGreen.withValues(alpha: 0.1),
                backgroundImage: _patient?.profileImage != null ? NetworkImage(_patient!.profileImage!) : null,
                child: _patient?.profileImage == null
                    ? const Icon(Icons.person, color: AppColors.primaryGreen, size: 30)
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _patient?.fullName ?? 'Unknown',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
                    ),
                    
                    Text(
                      ' yrs |   | Blood: ',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _infoChip('Height', ' cm', Icons.height),
              _infoChip('Weight', ' kg', Icons.monitor_weight_outlined),
              _infoChip('BMI', bmi > 0 ? bmi.toStringAsFixed(1) : '--', Icons.calculate_outlined, valueColor: bmiColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoChip(String label, String value, IconData icon, {Color? valueColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundSoftWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primaryGreen),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              Text(
                value,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: valueColor ?? AppColors.textDark),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorInfoCard() {
    final plan = _selectedPlan!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primaryGreen.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primaryGreen.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primaryGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.medical_services_rounded, color: AppColors.primaryGreen, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plan.doctorName.isNotEmpty ? plan.doctorName : 'Doctor', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textDark)),
                const SizedBox(height: 4),
                Text('Dietetics | ', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 12, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text('Prescribed: ', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDietDurationCard() {
    final plan = _selectedPlan!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _durationItem('Start Date', DateFormat('dd MMM').format(plan.startDate), Icons.play_circle_fill_rounded, Colors.green),
          Container(height: 30, width: 1, color: Colors.grey.withValues(alpha: 0.2)),
          _durationItem('End Date', DateFormat('dd MMM').format(plan.endDate), Icons.stop_circle_rounded, Colors.orange),
          Container(height: 30, width: 1, color: Colors.grey.withValues(alpha: 0.2)),
          _durationItem('Follow-up', plan.followUpDate != null ? DateFormat('dd MMM').format(plan.followUpDate!) : '--', Icons.event_available_rounded, Colors.blue),
        ],
      ),
    );
  }

  Widget _durationItem(String label, String date, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 4),
        Text(date, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark)),
      ],
    );
  }

  Widget _buildMealPlanSection() {
    final plan = _selectedPlan!;
    return Column(
      children: [
        if (plan.breakfast.isNotEmpty) ...[
          _buildMealCard('Breakfast', plan.breakfast, Icons.free_breakfast_rounded, Colors.orange),
          const SizedBox(height: 12),
        ],
        if (plan.lunch.isNotEmpty) ...[
          _buildMealCard('Lunch', plan.lunch, Icons.lunch_dining_rounded, Colors.green),
          const SizedBox(height: 12),
        ],
        if (plan.snack.isNotEmpty) ...[
          _buildMealCard('Evening Snack', plan.snack, Icons.apple_rounded, Colors.redAccent),
          const SizedBox(height: 12),
        ],
        if (plan.dinner.isNotEmpty) ...[
          _buildMealCard('Dinner', plan.dinner, Icons.dinner_dining_rounded, Colors.indigo),
          const SizedBox(height: 12),
        ],
        if (plan.waterIntake.isNotEmpty) ...[
          _buildMealCard('Water Intake', plan.waterIntake, Icons.water_drop_rounded, Colors.blue),
          const SizedBox(height: 16),
        ],
        
        if (plan.specialInstructions.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.amber, size: 18),
                    SizedBox(width: 8),
                    Text('Special Instructions', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(plan.specialInstructions, style: const TextStyle(color: AppColors.textDark, fontSize: 13)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMealCard(String title, String desc, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppColors.textDark)),
                const SizedBox(height: 6),
                Text(desc, style: const TextStyle(color: AppColors.textSecondary, height: 1.4, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorRemarksCard() {
    final remarks = _selectedPlan!.doctorNotes.split('\\n').where((s) => s.trim().isNotEmpty).toList();
    if (remarks.isEmpty) {
      return const Text('No additional remarks.', style: TextStyle(color: AppColors.textSecondary));
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: remarks.map((remark) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check_circle_outline_rounded, color: AppColors.primaryGreen, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(remark.trim(), style: const TextStyle(color: AppColors.textDark, fontSize: 14))),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }


  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.primaryGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  color: AppColors.primaryGreen,
                  size: 64,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'No Diet Plan Has Been Assigned Yet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Please consult your doctor to receive your personalized diet plan.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
