import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.isActive,
    this.patientId,
    this.profileImage,
    this.subRole,
    this.availabilityOverride = 'auto',
    this.startTime = '09:00 AM',
    this.endTime = '05:00 PM',
    this.mobileNumber,
    this.gender,
    this.dateOfBirth,
    this.age,
    this.bloodGroup,
    this.height,
    this.weight,
    this.address,
    // Emergency Contact
    this.emergencyContactName,
    this.emergencyContactNumber,
    this.relationship,
    // Health Information
    this.allergies,
    this.chronicDiseases,
    this.currentMedications,
    // Medical Alerts (list of strings)
    this.medicalAlerts = const [],
    // Family Medical History (list of strings)
    this.familyMedicalHistory = const [],
    // Admin / Staff details
    this.department,
    this.designation,
    this.employeeId,
    // Admin Management Status
    this.adminStatus = 'active',
    this.blockedBy,
    this.blockedAt,
    this.blockReason,
    this.unblockedBy,
    this.unblockedAt,
    this.isBlocked = false,
  });

  final String uid;
  final String fullName;
  final String email;
  final String role;
  final String? subRole;
  final String? patientId;
  final DateTime createdAt;
  final String? profileImage;
  final bool isActive;
  final String availabilityOverride;
  final String startTime;
  final String endTime;

  // Personal Details fields
  final String? mobileNumber;
  final String? gender;
  final String? dateOfBirth;
  final int? age;
  final String? bloodGroup;
  final double? height;
  final double? weight;
  final String? address;

  // Emergency Contact fields
  final String? emergencyContactName;
  final String? emergencyContactNumber;
  final String? relationship;

  // Health Information fields
  final String? allergies;
  final String? chronicDiseases;
  final String? currentMedications;

  // Medical Alerts (multi-select)
  final List<String> medicalAlerts;

  // Family Medical History (multi-select)
  final List<String> familyMedicalHistory;

  // Admin / Staff Details
  final String? department;
  final String? designation;
  final String? employeeId;

  // Admin Management fields
  final String adminStatus;
  final String? blockedBy;
  final DateTime? blockedAt;
  final String? blockReason;
  final String? unblockedBy;
  final DateTime? unblockedAt;
  final bool isBlocked;

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final roleValue = map['role'] as String? ?? 'patient';
    String normalizedRole = 'patient';
    String? resolvedSubRole = map['subRole'] as String?;

    final String r = roleValue.trim().toLowerCase();

    if (r == 'patient') {
      normalizedRole = 'patient';
      resolvedSubRole ??= 'Patient';
    } else if (r == 'admin' ||
        r == 'senior_doctor' ||
        r == 'senior doctor' ||
        r == 'junior_doctor' ||
        r == 'junior doctor' ||
        r == 'staff') {
      normalizedRole = 'staff';
      if (resolvedSubRole == null) {
        if (r == 'admin') {
          resolvedSubRole = 'Admin';
        } else if (r == 'senior_doctor' || r == 'senior doctor') {
          resolvedSubRole = 'Senior Doctor';
        } else if (r == 'junior_doctor' || r == 'junior doctor') {
          resolvedSubRole = 'Junior Doctor';
        } else {
          resolvedSubRole = 'Senior Doctor';
        }
      }
    } else {
      normalizedRole = roleValue;
      resolvedSubRole ??= roleValue;
    }

    // Helper to parse List<String> from Firestore
    List<String> parseStringList(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw.map((e) => e.toString()).toList();
      return [];
    }

    // Helper to safely parse dates
    DateTime parseDate(dynamic val, {DateTime? fallback}) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? fallback ?? DateTime.now();
      return fallback ?? DateTime.now();
    }

    return AppUser(
      uid: map['uid']?.toString() ?? '',
      fullName: map['fullName']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      role: normalizedRole,
      subRole: resolvedSubRole,
      patientId: map['patientId']?.toString(),
      createdAt: parseDate(map['createdAt']),
      profileImage: map['profileImageUrl']?.toString() ?? map['profileImage']?.toString(),
      isActive: map['isActive'] == null ? true : (map['isActive'] == true || map['isActive'] == 'true'),
      availabilityOverride: map['availabilityOverride']?.toString() ?? 'auto',
      startTime: map['startTime']?.toString() ?? '09:00 AM',
      endTime: map['endTime']?.toString() ?? '05:00 PM',
      mobileNumber: map['mobileNumber']?.toString(),
      gender: map['gender']?.toString(),
      dateOfBirth: map['dateOfBirth']?.toString(),
      age: map['age'] is int ? map['age'] : int.tryParse(map['age']?.toString() ?? ''),
      bloodGroup: map['bloodGroup']?.toString(),
      height: map['height'] is num ? (map['height'] as num).toDouble() : double.tryParse(map['height']?.toString() ?? ''),
      weight: map['weight'] is num ? (map['weight'] as num).toDouble() : double.tryParse(map['weight']?.toString() ?? ''),
      address: map['address']?.toString(),
      // Emergency Contact
      emergencyContactName: map['emergencyContactName']?.toString(),
      emergencyContactNumber: map['emergencyContactNumber']?.toString(),
      relationship: map['relationship']?.toString(),
      // Health Information
      allergies: map['allergies']?.toString(),
      chronicDiseases: map['chronicDiseases']?.toString(),
      currentMedications: map['currentMedications']?.toString(),
      // Lists
      medicalAlerts: parseStringList(map['medicalAlerts']),
      familyMedicalHistory: parseStringList(map['familyMedicalHistory']),
      // Admin Details
      department: map['department']?.toString(),
      designation: map['designation']?.toString(),
      employeeId: map['employeeId']?.toString(),
      adminStatus: map['adminStatus']?.toString() ?? 'active',
      isBlocked: map['isBlocked'] == true || map['isBlocked'] == 'true',
      blockedBy: map['blockedBy']?.toString(),
      blockedAt: map['blockedAt'] != null ? parseDate(map['blockedAt']) : null,
      blockReason: map['blockReason']?.toString(),
      unblockedBy: map['unblockedBy']?.toString(),
      unblockedAt: map['unblockedAt'] != null ? parseDate(map['unblockedAt']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'role': role,
      'subRole': subRole,
      if (patientId != null) 'patientId': patientId,
      'createdAt': Timestamp.fromDate(createdAt),
      'profileImage': profileImage,
      'isActive': isActive,
      'availabilityOverride': availabilityOverride,
      'startTime': startTime,
      'endTime': endTime,
      if (mobileNumber != null) 'mobileNumber': mobileNumber,
      if (gender != null) 'gender': gender,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
      if (age != null) 'age': age,
      if (bloodGroup != null) 'bloodGroup': bloodGroup,
      if (height != null) 'height': height,
      if (weight != null) 'weight': weight,
      if (address != null) 'address': address,
      if (emergencyContactName != null) 'emergencyContactName': emergencyContactName,
      if (emergencyContactNumber != null) 'emergencyContactNumber': emergencyContactNumber,
      if (relationship != null) 'relationship': relationship,
      if (allergies != null) 'allergies': allergies,
      if (chronicDiseases != null) 'chronicDiseases': chronicDiseases,
      if (currentMedications != null) 'currentMedications': currentMedications,
      'medicalAlerts': medicalAlerts,
      'familyMedicalHistory': familyMedicalHistory,
      if (department != null) 'department': department,
      if (designation != null) 'designation': designation,
      if (employeeId != null) 'employeeId': employeeId,
      if (profileImage != null) 'profileImageUrl': profileImage,
      'adminStatus': adminStatus,
      if (blockedBy != null) 'blockedBy': blockedBy,
      if (blockedAt != null) 'blockedAt': Timestamp.fromDate(blockedAt!),
      if (blockReason != null) 'blockReason': blockReason,
      if (unblockedBy != null) 'unblockedBy': unblockedBy,
      if (unblockedAt != null) 'unblockedAt': Timestamp.fromDate(unblockedAt!),
      'isBlocked': isBlocked,
    };
  }

  String get dynamicAvailabilityStatus {
    if (isBlocked) return 'Offline';
    if (availabilityOverride == 'force_available' || availabilityOverride == 'Online') return 'Available';
    if (availabilityOverride == 'force_offline' || availabilityOverride == 'Offline') return 'Offline';

    final now = DateTime.now();
    final start = _parseTime(startTime, now);
    final end = _parseTime(endTime, now);

    if (now.isBefore(start)) {
      return 'Offline';
    }

    final bookingCutoff = end.subtract(const Duration(minutes: 10));

    if (now.isAfter(end) || now.isAtSameMomentAs(end)) {
      return 'Offline';
    }

    if (now.isAfter(bookingCutoff) || now.isAtSameMomentAs(bookingCutoff)) {
      return 'Booking Closed';
    }

    return 'Available';
  }

  DateTime _parseTime(String timeString, DateTime now) {
    try {
      final parts = timeString.split(' ');
      final timeParts = parts[0].split(':');
      int hour = int.parse(timeParts[0]);
      int minute = int.parse(timeParts[1]);
      if (parts.length > 1) {
        if (parts[1].toUpperCase() == 'PM' && hour < 12) hour += 12;
        if (parts[1].toUpperCase() == 'AM' && hour == 12) hour = 0;
      }
      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (e) {
      return DateTime(now.year, now.month, now.day, 9, 0);
    }
  }
}
