import 'package:aarogyam/providers/auth_provider.dart';
import 'package:aarogyam/providers/report_provider.dart';
import 'package:aarogyam/providers/medical_report_model.dart';
import 'package:aarogyam/providers/report_repository.dart';
import 'package:aarogyam/screens/dashboard/report_preview_screen.dart';
import 'package:aarogyam/utils/download_manager.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:aarogyam/theme/patient_theme.dart';
import 'package:aarogyam/utils/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter/foundation.dart';

class MedicalReportsScreen extends StatefulWidget {
  final String? patientId; // Optional - if null, uses current user's ID
  final String? patientName; // Optional - if null, uses current user's name
  final String? appointmentId;
  final String? doctorId;
  final String? doctorName;
  final bool isDoctorView; // Whether this is being viewed by a doctor

  const MedicalReportsScreen({
    super.key,
    this.patientId,
    this.patientName,
    this.appointmentId,
    this.doctorId,
    this.doctorName,
    this.isDoctorView = false,
  });

  @override
  State<MedicalReportsScreen> createState() => _MedicalReportsScreenState();
}

class _MedicalReportsScreenState extends State<MedicalReportsScreen> {
  final ReportRepository _reportRepo = ReportRepository();
  late Stream<List<MedicalReportModel>> _reportsStream;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final authUser = context.read<AppAuthProvider>().appUser;
    final uid = widget.patientId ?? authUser?.uid ?? '';
    _reportsStream = _reportRepo.getReportsStream(uid);
  }

  String _selectedCategory = 'All';
  String _sortOption = 'Newest First';

  final List<String> _categories = [
    'All', 'Blood Report', 'Lab Report', 'Prescription', 'X-Ray', 'MRI',
    'CT Scan', 'ECG', 'Ultrasound', 'Discharge Summary',
    'Medical Certificate', 'Insurance', 'Other'
  ];

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Blood Report': return Icons.bloodtype_rounded;
      case 'Lab Report': return Icons.science_rounded;
      case 'Prescription': return Icons.medical_information_rounded;
      case 'X-Ray': return Icons.masks_rounded;
      case 'MRI': return Icons.scanner_rounded;
      case 'CT Scan': return Icons.settings_backup_restore_rounded;
      case 'ECG': return Icons.monitor_heart_rounded;
      case 'Ultrasound': return Icons.waves_rounded;
      case 'Discharge Summary': return Icons.exit_to_app_rounded;
      case 'Medical Certificate': return Icons.verified_user_rounded;
      case 'Insurance': return Icons.health_and_safety_rounded;
      default: return Icons.description_rounded;
    }
  }

  String _formatFileSize(int? bytes) {
    if (bytes == null) return 'Unknown size';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  bool _isNetworkError(Object? error) {
    if (error == null) return false;
    final msg = error.toString().toLowerCase();
    return msg.contains('network') || msg.contains('socket') || msg.contains('internet');
  }

  @override
  Widget build(BuildContext context) {
    final authUser = context.watch<AppAuthProvider>().appUser;
    final uid = widget.patientId ?? authUser?.uid ?? '';
    final patientName = widget.patientName ?? authUser?.fullName ?? 'Patient';

    return Scaffold(
      backgroundColor: PatientTheme.pageBg,
      appBar: AppBar(
        title: const Text(
          'Medical Reports',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: PatientTheme.primaryGradient),
        ),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          _buildSearchAndFilterHeader(),
          Expanded(
            child: StreamBuilder<List<MedicalReportModel>>(
              stream: _reportsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off_rounded, size: 64, color: Colors.redAccent),
                        const SizedBox(height: 16),
                        const Text('Failed to load reports', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(height: 8),
                        Text(
                          kDebugMode
                              ? snapshot.error.toString()
                              : (_isNetworkError(snapshot.error)
                                  ? 'No Internet Connection.'
                                  : 'An error occurred. Please try again.'),
                          style: const TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => setState(() {}),
                          style: ElevatedButton.styleFrom(backgroundColor: PatientTheme.primaryTealStart),
                          child: const Text('Retry', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                }
                
                var reports = snapshot.data ?? [];
                
                if (_selectedCategory != 'All') {
                  reports = reports.where((r) => r.category == _selectedCategory).toList();
                }

                if (_searchQuery.isNotEmpty) {
                  final sq = _searchQuery.toLowerCase();
                  reports = reports.where((r) {
                    final titleMatch = r.title.toLowerCase().contains(sq);
                    final doctorMatch = (r.doctorName?.toLowerCase().contains(sq) ?? false);
                    final categoryMatch = r.category.toLowerCase().contains(sq);
                    return titleMatch || doctorMatch || categoryMatch;
                  }).toList();
                }

                reports.sort((a, b) {
                  if (_sortOption == 'Newest First') return b.date.compareTo(a.date);
                  if (_sortOption == 'Oldest First') return a.date.compareTo(b.date);
                  if (_sortOption == 'Category') return a.category.compareTo(b.category);
                  if (_sortOption == 'Doctor') return (a.doctorName ?? '').compareTo(b.doctorName ?? '');
                  return 0;
                });

                if (reports.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.folder_open_rounded, size: 80, color: PatientTheme.primaryTealStart.withValues(alpha: 0.5)),
                        const SizedBox(height: 16),
                        const Text(
                          'No Medical Reports Available',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        const SizedBox(height: 8),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 40),
                          child: Text(
                            'Reports uploaded by you or your doctors will automatically appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: reports.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _buildReportCard(reports[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showUploadDialog(context, uid, patientName, widget.appointmentId, widget.doctorId, widget.doctorName),
        backgroundColor: PatientTheme.primaryTealStart,
        icon: const Icon(Icons.upload_file_rounded, color: Colors.white),
        label: const Text(
          'Upload New',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search by title, category or doctor...',
                    hintStyle: const TextStyle(fontSize: 14),
                    prefixIcon: const Icon(Icons.search_rounded, color: PatientTheme.primaryTealStart),
                    filled: true,
                    fillColor: Colors.grey.withValues(alpha: 0.05),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _sortOption,
                    icon: const Icon(Icons.sort_rounded, color: PatientTheme.primaryTealStart),
                    style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 13),
                    items: ['Newest First', 'Oldest First', 'Category', 'Doctor']
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _sortOption = val);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category;
                return ChoiceChip(
                  label: Text(category, style: TextStyle(color: isSelected ? Colors.white : Colors.black87)),
                  selected: isSelected,
                  selectedColor: PatientTheme.primaryTealStart,
                  backgroundColor: Colors.grey.withValues(alpha: 0.1),
                  showCheckmark: false,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: BorderSide.none,
                  onSelected: (selected) {
                    if (selected) setState(() => _selectedCategory = category);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(MedicalReportModel report) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.mintHighlight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(
                    _getCategoryIcon(report.category),
                    size: 32,
                    color: PatientTheme.primaryTealStart,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              report.title,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Available',
                              style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Uploaded by: ${report.uploaderRole == "Senior Doctor" || report.uploaderRole == "Junior Doctor" ? "Dr. ${report.doctorName}" : "Patient"}',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('dd MMM yyyy, hh:mm a').format(report.date),
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          _buildMetadataBadge(report.category),
                          _buildMetadataBadge(report.fileType.toUpperCase()),
                          _buildMetadataBadge(_formatFileSize(report.fileSize)),
                          if (report.appointmentId != null && report.appointmentId!.isNotEmpty)
                            _buildMetadataBadge('Appt: ${report.appointmentId!.substring(0, 5)}...'),
                        ],
                      ),
                    ],
                  ),
                ),
                if (context.read<AppAuthProvider>().appUser?.role == 'Admin' || 
                    context.read<AppAuthProvider>().appUser?.uid == report.uploaderId)
                  PopupMenuButton(
                    icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline_rounded, color: Colors.red, size: 20),
                            SizedBox(width: 8),
                            Text('Delete', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                    onSelected: (val) {
                      if (val == 'delete') _deleteReport(report.id);
                    },
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.03),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ReportPreviewScreen(
                            title: report.title,
                            url: report.fileUrl,
                            format: report.fileType,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Preview'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PatientTheme.primaryTealStart,
                      side: const BorderSide(color: PatientTheme.primaryTealStart),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      DownloadManager.downloadFile(context, report.fileUrl, report.fileName);
                    },
                    icon: const Icon(Icons.download_rounded, size: 18, color: Colors.white),
                    label: const Text('Download', style: TextStyle(color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PatientTheme.primaryTealStart,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetadataBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 10, color: Colors.black54, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _showUploadDialog(BuildContext context, String patientId, String patientName, String? appointmentId, String? doctorId, String? doctorName) {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    String selectedCategory = 'Blood Report';
    final categories = _categories.where((c) => c != 'All').toList();
    
    FilePickerResult? selectedFileResult; // ignore: unused_local_variable
    Uint8List? fileBytes;
    String fileName = '';
    String fileType = 'pdf';
    bool isUploading = false;
    double uploadProgress = 0.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (stateContext, setStateModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Upload New Report',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: 'Report Title',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (val) => setStateModal(() => selectedCategory = val!),
                decoration: InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descController,
                decoration: InputDecoration(
                  labelText: 'Description (Optional)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  final result = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['pdf', 'jpg', 'png', 'jpeg', 'webp'],
                    withData: true,
                  );
                  if (result != null && result.files.single.bytes != null) {
                    setStateModal(() {
                      selectedFileResult = result;
                      fileBytes = result.files.single.bytes;
                      fileName = result.files.single.name;
                      fileType = result.files.single.extension ?? 'pdf';
                    });
                  }
                },
                icon: const Icon(Icons.attach_file, color: Colors.white),
                label: Text(
                  fileBytes != null ? 'File Selected: $fileName' : 'Select File from Downloads',
                  style: const TextStyle(color: Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
              ),
              const SizedBox(height: 24),
              isUploading
                  ? Column(
                      children: [
                        LinearProgressIndicator(value: uploadProgress),
                        const SizedBox(height: 8),
                        Text('${(uploadProgress * 100).toStringAsFixed(1)}% Uploaded'),
                      ],
                    )
                  : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PatientTheme.primaryTealStart,
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      onPressed: () async {
                        if (titleController.text.isNotEmpty && fileBytes != null) {
                          setStateModal(() => isUploading = true);
                          try {
                            final authUser = stateContext.read<AppAuthProvider>().appUser;
                            final provider = stateContext.read<ReportProvider>();
                            
                            final success = await provider.uploadNewReport(
                              patientId: patientId,
                              patientName: patientName,
                              appointmentId: appointmentId,
                              doctorId: doctorId ?? authUser?.uid,
                              doctorName: doctorName ?? authUser?.fullName,
                              uploaderId: authUser?.uid,
                              uploaderRole: authUser?.role,
                              title: titleController.text.trim(),
                              category: selectedCategory,
                              description: descController.text.trim(),
                              fileBytes: fileBytes,
                              fileName: fileName,
                              fileType: fileType,
                              reportDate: DateTime.now(),
                              onProgress: (progress) {
                                setStateModal(() {
                                  uploadProgress = progress;
                                });
                              },
                            );
                            
                            if (sheetContext.mounted) {
                               if (success) {
                                 Navigator.pop(sheetContext);
                                 ScaffoldMessenger.of(sheetContext).showSnackBar(const SnackBar(content: Text('Report Uploaded Successfully')));
                               } else {
                                 ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(content: Text(provider.errorMessage ?? 'Upload failed')));
                                 setStateModal(() => isUploading = false);
                               }
                            }
                          } catch (e) {
                            if (sheetContext.mounted) {
                               ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(content: Text('Failed to upload: $e')));
                            }
                            setStateModal(() => isUploading = false);
                          }
                        } else {
                           ScaffoldMessenger.of(sheetContext).showSnackBar(const SnackBar(content: Text('Please select a file and enter a title.')));
                        }
                      },
                      child: const Text(
                        'Save Report',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteReport(String reportId) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Report'),
        content: const Text('Are you sure you want to delete this report?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await context.read<ReportProvider>().deleteReport(reportId);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
