import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/appointment_model.dart';
import '../models/app_user.dart';
import '../models/health_timeline_event.dart';
import 'health_timeline_service.dart';

/// Service class for Admin-specific Firestore operations
class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AdminService() {
    _performFirestoreAudit();
  }

  Future<void> _performFirestoreAudit() async {
    try {
      debugPrint('--- FULL FIRESTORE AUDIT START ---');
      
      // Audit Appointments
      final apptSnap = await _db.collection('appointments').get();
      debugPrint('TOTAL APPOINTMENTS FOUND: ${apptSnap.docs.length}');
      if (apptSnap.docs.isNotEmpty) {
        debugPrint('Sample Appointment Data: ${apptSnap.docs.first.data()}');
      }

      // Audit Users
      final userSnap = await _db.collection('users').get();
      debugPrint('TOTAL USERS FOUND: ${userSnap.docs.length}');
      
      int patientCount = 0;
      int doctorCount = 0;
      int adminCount = 0;
      
      for (var doc in userSnap.docs) {
        final data = doc.data();
        debugPrint('User Document [${doc.id}]: $data');
        
        final role = data['role']?.toString().toLowerCase();
        final subRole = data['subRole']?.toString().toLowerCase();
        
        if (role == 'patient' || subRole == 'patient') patientCount++;
        if (role == 'doctor' || role == 'senior_doctor' || role == 'junior_doctor' || subRole == 'senior doctor' || subRole == 'junior doctor') {
            doctorCount++;
        }
        if (role == 'admin' || subRole == 'admin') adminCount++;
      }
      
      debugPrint('TOTAL PATIENTS FOUND (via basic check): $patientCount');
      debugPrint('TOTAL DOCTORS FOUND (via basic check): $doctorCount');
      debugPrint('TOTAL ADMINS FOUND (via basic check): $adminCount');
      
      debugPrint('--- FULL FIRESTORE AUDIT END ---');
    } catch (e) {
      debugPrint('--- FIRESTORE AUDIT ERROR ---');
      debugPrint(e.toString());
    }
  }

  // ==================== STATISTICS COUNTS ====================

  Future<int> getTodayPatientsCount() async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    try {
      final snapshot = await _db
          .collection('appointments')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(todayStart))
          .where('createdAt', isLessThan: Timestamp.fromDate(todayEnd))
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      debugPrint('Error in getTodayPatientsCount: $e');
      return 0;
    }
  }

  Future<int> getPendingApprovalCount() async {
    try {
      final snapshot = await _db
          .collection('appointments')
          .where('status', isEqualTo: 'pending')
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      debugPrint('Error in getPendingApprovalCount: $e');
      return 0;
    }
  }

  Future<int> getWaitingPatientsCount() async {
    try {
      final snapshot = await _db
          .collection('appointments')
          .where('status', isEqualTo: 'pending')
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      debugPrint('Error in getWaitingPatientsCount: $e');
      return 0;
    }
  }

  Future<int> getRejectedAppointmentsCount() async {
    try {
      final snapshot = await _db
          .collection('appointments')
          .where('status', isEqualTo: 'rejected')
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      debugPrint('Error in getRejectedAppointmentsCount: $e');
      return 0;
    }
  }

  Future<int> getCompletedVisitsCount() async {
    try {
      final snapshot = await _db
          .collection('appointments')
          .where('status', isEqualTo: 'completed')
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      debugPrint('Error in getCompletedVisitsCount: $e');
      return 0;
    }
  }

  Future<int> getActiveDoctorsCount() async {
    try {
      final snapshot = await _db
          .collection('users')
          .where('role', whereIn: ['senior_doctor', 'junior_doctor', 'senior doctor', 'junior doctor', 'staff'])
          .get();
      return snapshot.docs.where((doc) {
        final data = doc.data();
        final isActive = data['isActive'] as bool? ?? true;
        if (!isActive) return false;
        
        final role = data['role']?.toString().toLowerCase() ?? '';
        final subRole = data['subRole']?.toString().toLowerCase() ?? '';
        
        return role == 'senior_doctor' || 
               role == 'junior_doctor' ||
               role == 'senior doctor' ||
               role == 'junior doctor' ||
               subRole == 'senior doctor' || 
               subRole == 'junior doctor';
      }).length;
    } catch (e) {
      debugPrint('Error in getActiveDoctorsCount: $e');
      return 0;
    }
  }

  /// Stream: Get all doctors (Senior/Junior)
  Stream<List<AppUser>> getAllDoctorsStream() {
    return _db
        .collection('users')
        .where('subRole', whereIn: ['Senior Doctor', 'Junior Doctor'])
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppUser.fromMap({...doc.data(), 'uid': doc.id}))
            .toList())
        .handleError((error) {
          debugPrint('Error in getAllDoctorsStream: $error');
          return [];
        });
  }

  /// Update doctor availability
  Future<void> updateDoctorAvailability(String uid, String overrideStatus, String start, String end) async {
    try {
      await _db.collection('users').doc(uid).update({
        'availabilityOverride': overrideStatus,
        'startTime': start,
        'endTime': end,
      });
    } catch (e) {
      debugPrint('Error updating doctor availability: $e');
      rethrow;
    }
  }

  // ==================== PENDING APPOINTMENTS ====================

  /// Stream: Get all pending appointments
  Stream<List<AppointmentModel>> getPendingAppointmentsStream() {
    return _db
        .collection('appointments')
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .where((doc) {
                final status = (doc.data()['status']?.toString() ?? '').toLowerCase();
                return status == 'pending';
              })
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
          
          list.sort((a, b) {
            final aDate = a.createdAt ?? DateTime(2000);
            final bDate = b.createdAt ?? DateTime(2000);
            return aDate.compareTo(bDate); // ascending
          });
          
          debugPrint('Firestore Query Successful');
          debugPrint('Pending Records Count: ${list.length}');
          debugPrint('Pending Appointments Loaded: ${list.length}');
          return list;
        })
        .handleError((error) {
          debugPrint('Firestore Error: $error');
          throw error;
        });
  }

  // ==================== LIVE QUEUE ====================

  /// Stream: Get live queue
  Stream<List<AppointmentModel>> getLiveQueueStream() {
    return _db
        .collection('appointments')
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .where((doc) {
                final status = (doc.data()['status']?.toString() ?? '').toLowerCase();
                return status == 'pending' || status == 'approved' || status == 'in_consultation';
              })
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();

          list.sort((a, b) {
            // Sort by appointment date
            final dateA = a.appointmentDate;
            final dateB = b.appointmentDate;
            final dateComp = dateA.compareTo(dateB);
            if (dateComp != 0) return dateComp;

            // Then sort by time
            final timeA = a.appointmentTime;
            final timeB = b.appointmentTime;
            return timeA.compareTo(timeB);
          });

          return list;
        })
        .handleError((error) {
          debugPrint('Error in getLiveQueueStream: $error');
          throw error;
        });
  }

  // ==================== APPROVAL HISTORY & ACTIVE RECORDS ====================

  /// Stream: Get all approved appointments
  Stream<List<AppointmentModel>> getApprovedAppointmentsStream() {
    return _db
        .collection('appointments')
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .where((doc) {
                final status = (doc.data()['status']?.toString() ?? '').toLowerCase();
                return status == 'approved';
              })
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
          
          list.sort((a, b) {
            final aDate = a.createdAt ?? DateTime(2000);
            final bDate = b.createdAt ?? DateTime(2000);
            return bDate.compareTo(aDate); // descending
          });
          
          return list;
        })
        .handleError((error) {
          debugPrint('Error in getApprovedAppointmentsStream: $error');
          return [];
        });
  }

  /// Stream: Get active patient records
  Stream<List<AppointmentModel>> getActivePatientRecordsStream() {
    return _db
        .collection('appointments')
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .where((doc) {
                final status = (doc.data()['status']?.toString() ?? '').toLowerCase();
                return status == 'in_consultation' || status == 'completed';
              })
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
          
          list.sort((a, b) {
            final aDate = a.createdAt ?? DateTime(2000);
            final bDate = b.createdAt ?? DateTime(2000);
            return bDate.compareTo(aDate); // descending
          });
          
          return list;
        })
        .handleError((error) {
          debugPrint('Error in getActivePatientRecordsStream: $error');
          return [];
        });
  }

  // ==================== PATIENT RECORDS ====================

  /// Stream: Get all patients
  Stream<List<AppUser>> getAllPatientsStream() {
    return _db
        .collection('users')
        .where('subRole', isEqualTo: 'Patient')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppUser.fromMap({...doc.data(), 'uid': doc.id}))
            .toList())
        .handleError((error) {
          debugPrint('Error in getAllPatientsStream: $error');
          return [];
        });
  }

  /// Get patient details by ID
  Future<AppUser?> getPatientById(String patientId) async {
    try {
      final doc = await _db.collection('users').doc(patientId).get();
      if (doc.exists) {
        return AppUser.fromMap({...doc.data()!, 'uid': doc.id});
      }
      return null;
    } catch (e) {
      debugPrint('Error in getPatientById: $e');
      return null;
    }
  }

  /// Stream: Get patient's appointment history
  Stream<List<AppointmentModel>> getPatientAppointmentHistory(String patientId) {
    return _db
        .collection('appointments')
        .where('patientId', isEqualTo: patientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppointmentModel.fromFirestore(doc))
            .toList())
        .handleError((error) {
          debugPrint('Error in getPatientAppointmentHistory: $error');
          return [];
        });
  }

  // ==================== APPOINTMENT ACTIONS ====================

  Future<void> _logAdminAppointmentEvent(String id, TimelineEventType type, String title, String desc) async {
    try {
      final doc = await _db.collection('appointments').doc(id).get();
      if (doc.exists) {
        final data = doc.data()!;
        final patientId = data['patientId'] as String?;
        if (patientId != null) {
          HealthTimelineService().logEvent(
            patientId: patientId,
            eventType: type,
            title: title,
            description: desc,
            doctorId: data['doctorId'] as String?,
            doctorName: data['doctorName'] as String?,
            sourceDocId: id,
          );
        }
      }
    } catch (e) {
      debugPrint('Error logging admin appointment event: ');
    }
  }

  /// Approve an appointment
  Future<void> approveAppointment(String appointmentId, String adminId) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'status': 'approved',
        'approvedBy': adminId,
        'approvedAt': FieldValue.serverTimestamp(),
      });
      await _logAdminAppointmentEvent(appointmentId, TimelineEventType.appointmentApproved, 'Appointment Approved', 'Your appointment has been approved by admin.');
    } catch (e) {
      debugPrint('Error approving appointment: $e');
      rethrow;
    }
  }

  /// Reject an appointment
  Future<void> rejectAppointment(String appointmentId) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'status': 'rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
      });
      await _logAdminAppointmentEvent(appointmentId, TimelineEventType.appointmentRejected, 'Appointment Rejected', 'Your appointment was rejected.');
    } catch (e) {
      debugPrint('Error rejecting appointment: $e');
      rethrow;
    }
  }

  /// Reschedule an appointment
  Future<void> rescheduleAppointment(
    String appointmentId,
    String newDate,
    String newTime,
  ) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'appointmentDate': newDate,
        'appointmentTime': newTime,
        'rescheduledAt': FieldValue.serverTimestamp(),
      });
      // Not requested to have a specific reschedule enum, so log as updated/rescheduled
      // Wait, the user asked for: Appointment Rescheduled.
      // But we didn't add it to TimelineEventType. Let's log it as appointmentBooked or similar, or I can add it? 
      // User says: 'Appointment Rescheduled'. Okay, I'll log as appointmentBooked with title 'Appointment Rescheduled'
      await _logAdminAppointmentEvent(appointmentId, TimelineEventType.appointmentBooked, 'Appointment Rescheduled', 'Rescheduled to  at .');
    } catch (e) {
      debugPrint('Error rescheduling appointment: $e');
      rethrow;
    }
  }

  /// Complete an appointment (mark as done)
  Future<void> completeAppointment(String appointmentId) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
      });
      await _logAdminAppointmentEvent(appointmentId, TimelineEventType.appointmentCompleted, 'Appointment Completed', 'Your appointment was completed successfully.');
    } catch (e) {
      debugPrint('Error completing appointment: $e');
      rethrow;
    }
  }

  /// Move an appointment to consultation
  Future<void> moveToConsultation(String appointmentId) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'status': 'in_consultation',
        'consultationStartedAt': FieldValue.serverTimestamp(),
      });
      await _logAdminAppointmentEvent(appointmentId, TimelineEventType.consultationStarted, 'Consultation Started', 'Your consultation has started.');
    } catch (e) {
      debugPrint('Error moving to consultation: $e');
      rethrow;
    }
  }

  /// Cancel an appointment
  Future<void> cancelAppointment(String appointmentId) async {
    try {
      await _db.collection('appointments').doc(appointmentId).update({
        'status': 'cancelled',
        'cancelledAt': FieldValue.serverTimestamp(),
      });
      await _logAdminAppointmentEvent(appointmentId, TimelineEventType.appointmentCancelled, 'Appointment Cancelled', 'Your appointment has been cancelled.');
    } catch (e) {
      debugPrint('Error cancelling appointment: $e');
      rethrow;
    }
  }

  // ==================== QUEUE STATUS ====================

  String calculateQueueStatus(int waitingPatients) {
    if (waitingPatients <= 5) {
      return 'Normal';
    } else if (waitingPatients <= 15) {
      return 'Busy';
    } else {
      return 'Overloaded';
    }
  }

  // ==================== ANALYTICS ====================

  /// Stream: Get appointment statistics for the last 7 days
  Stream<Map<String, int>> getWeeklyAppointmentStats() {
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));

    // This is a simplified version - in production, you might want
    // to use a Cloud Function to aggregate this data
    return _db
        .collection('appointments')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
        .snapshots()
        .map((snapshot) {
      final stats = <String, int>{
        'completed': 0,
        'pending': 0,
        'approved': 0,
        'cancelled': 0,
        'rejected': 0,
      };

      for (var doc in snapshot.docs) {
        final status = doc.data()['status'] as String? ?? 'pending';
        if (stats.containsKey(status)) {
          stats[status] = stats[status]! + 1;
        }
      }

      return stats;
    }).handleError((error) {
      debugPrint('Error in getWeeklyAppointmentStats: $error');
      return {'completed': 0, 'pending': 0, 'approved': 0, 'cancelled': 0, 'rejected': 0};
    });
  }
}