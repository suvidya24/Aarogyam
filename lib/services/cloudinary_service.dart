import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:aarogyam/providers/auth_provider.dart';

class CloudinaryService {
  static const String cloudName = 'dr01miut9';
  static const String uploadPreset = 'aarogyam_profile_upload';

  static String _getFolderForRole(String role) {
    final r = role.toLowerCase().replaceAll(' ', '_');
    if (r == 'patient') return 'patients';
    if (r == 'senior_doctor') return 'senior_doctors';
    if (r == 'junior_doctor') return 'junior_doctors';
    if (r == 'admin') return 'admins';
    if (r == 'doctor') return 'senior_doctors'; // fallback
    return 'others';
  }

  /// Shared core upload method to ensure consistency
  static Future<http.StreamedResponse> _uploadFileToCloudinary({
    required Uint8List bytes,
    required String fileName,
    required String folder,
    required String uploadPreset,
    String resourceType = 'auto',
  }) async {
    final url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload');
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = folder
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: fileName,
        ),
      );
    return await request.send().timeout(const Duration(seconds: 45));
  }

  /// Centralized method for picking an image, compressing it, uploading it to Cloudinary,
  /// updating Firestore, and refreshing the UI.
  Future<void> pickAndUploadProfileImage({
    required BuildContext context,
    required Function(bool) onLoading,
  }) async {
    final authProvider = context.read<AppAuthProvider>();
    final user = authProvider.appUser;
    
    if (user == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User not logged in'), backgroundColor: Color(0xFFEF4444)),
        );
      }
      return;
    }

    final picker = ImagePicker();
    XFile? pickedFile;

    if (kIsWeb) {
      pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 800,
      );
    } else {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (context) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 24),
              const Text('Update Profile Image', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: Color(0xFF0D9488)),
                title: const Text('Take Photo', style: TextStyle(color: Color(0xFF1E293B))),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: Color(0xFF0D9488)),
                title: const Text('Choose from Gallery', style: TextStyle(color: Color(0xFF1E293B))),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.close_rounded, color: Color(0xFFEF4444)),
                title: const Text('Cancel', style: TextStyle(color: Color(0xFFEF4444))),
                onTap: () => Navigator.pop(context, null),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      );

      if (source == null) return;
      pickedFile = await picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 800,
      );
    }

    if (pickedFile == null) return;

    try {
      final bytes = await pickedFile.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image is too large. Maximum size is 5 MB.'), backgroundColor: Color(0xFFEF4444)),
        );
        return;
      }

      onLoading(true);

      // Upload to Cloudinary
      final folder = 'aarogyam/profile_images/${_getFolderForRole(user.role)}/${user.uid}';
      
      final response = await _uploadFileToCloudinary(
        bytes: bytes,
        fileName: pickedFile.name,
        folder: folder,
        uploadPreset: uploadPreset,
        resourceType: 'image',
      );
      if (response.statusCode != 200) {
        final respStr = await response.stream.bytesToString();
        debugPrint('Cloudinary Upload Failed: $respStr');
        throw Exception('Cloudinary upload failed: ${response.statusCode}');
      }

      final responseData = await response.stream.bytesToString();
      final jsonData = jsonDecode(responseData);
      final downloadUrl = jsonData['secure_url'] as String;

      // Update Firestore
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'profileImageUrl': downloadUrl,
        'profileImage': downloadUrl, 
      });

      await authProvider.refreshUser();

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile image updated successfully!'), backgroundColor: Color(0xFF16A34A)),
      );
    } catch (e) {
      debugPrint('Error uploading profile image: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to upload profile image. Please try again.'), backgroundColor: Color(0xFFEF4444)),
      );
    } finally {
      if (context.mounted) {
        onLoading(false);
      }
    }
  }

  /// Uploads a report document (PDF, Image, etc.) to Cloudinary.
  /// Returns a map with 'url', 'public_id', 'format' on success, or null on failure.
  static Future<Map<String, dynamic>?> uploadReportDocument({
    required Uint8List fileBytes,
    required String fileName,
    required String category,
    required String patientId,
    String? appointmentId,
    Function(double)? onProgress,
  }) async {
    try {
      final formattedCategory = category.toLowerCase().replaceAll(' ', '_');
      String folder = 'aarogyam/medical_reports/$formattedCategory/$patientId';
      if (appointmentId != null && appointmentId.isNotEmpty) {
        folder += '/$appointmentId';
      }
      
      if (onProgress != null) onProgress(0.5); // Faked intermediate progress
      
      final response = await _uploadFileToCloudinary(
        bytes: fileBytes,
        fileName: fileName,
        folder: folder,
        uploadPreset: 'aarogyam_reports_upload',
        resourceType: 'auto',
      );
      
      if (onProgress != null) onProgress(1.0);
      if (response.statusCode != 200) {
        final respStr = await response.stream.bytesToString();
        debugPrint('Cloudinary Report Upload Failed: $respStr');
        return null;
      }

      final responseData = await response.stream.bytesToString();
      final jsonData = jsonDecode(responseData);
      
      return {
        'url': jsonData['secure_url'],
        'public_id': jsonData['public_id'],
        'format': jsonData['format'],
        'bytes': jsonData['bytes'],
      };
    } catch (e) {
      debugPrint('Error uploading report document: $e');
      return null;
    }
  }
}
