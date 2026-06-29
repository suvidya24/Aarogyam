import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/appointment_model.dart';
import '../models/health_timeline_event.dart';
import 'health_timeline_service.dart';


class AppointmentService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String _collection = 'appointments';

  // Create Appointment
  Future<String> createAppointment(AppointmentModel appointment) async {
    final counterRef = _db.collection('appointment_counters').doc('${appointment.doctorId}_${appointment.appointmentDate}');
    
    final queueNumber = await _db.runTransaction<String>((transaction) async {
      final snapshot = await transaction.get(counterRef);
      int currentCount = 0;
      if (snapshot.exists) {
        currentCount = snapshot.data()?['count'] as int? ?? 0;
      }
      final newCount = currentCount + 1;
      transaction.set(counterRef, {'count': newCount}, SetOptions(merge: true));
      
      final qNum = '#$newCount';
      final apptData = appointment.toFirestore();
      apptData['queueNumber'] = qNum;
      
      final newApptRef = _db.collection(_collection).doc();
      transaction.set(newApptRef, apptData);
      
      return qNum;
    });

    HealthTimelineService().logEvent(
      patientId: appointment.patientId,
      eventType: TimelineEventType.appointmentBooked,
      title: 'Appointment Booked',
      description: 'Scheduled with  for ',
      doctorId: appointment.doctorId,
      doctorName: appointment.doctorName,
      sourceDocId: appointment.appointmentId,
    );
    
    return queueNumber;
  }



  // Refer Appointment
  Future<void> referAppointment({
    required String appointmentId,
    required String newDoctorId,
    required String newDoctorName,
    required String newDoctorRole,
    required String reason,
    required String currentUser,
  }) async {
    final doc = await _db.collection(_collection).doc(appointmentId).get();
    if (!doc.exists) return;
    
    final data = doc.data() as Map<String, dynamic>;
    final currentDoctorId = data['doctorId'] as String?;
    final originalDoctorId = data['originalDoctorId'] as String? ?? currentDoctorId;
    final originalDoctorName = data['originalDoctorName'] as String? ?? data['doctorName'] as String?;
    
    final referredDoctors = List<String>.from(data['referredDoctors'] ?? []);
    if (currentDoctorId != null && !referredDoctors.contains(currentDoctorId)) {
      referredDoctors.add(currentDoctorId);
    }
    
    await _db.collection(_collection).doc(appointmentId).update({
      'originalDoctorId': originalDoctorId,
      'originalDoctorName': originalDoctorName,
      'doctorId': newDoctorId,
      'doctorName': newDoctorName,
      'doctorRole': newDoctorRole,
      'referredDoctors': referredDoctors,
      'escalationStatus': 'referred',
      'lastModifiedBy': currentUser,
      'lastModifiedAt': FieldValue.serverTimestamp(),
    });
    
    await _logAppointmentEvent(appointmentId, TimelineEventType.appointmentReferred, 'Appointment Referred', 'Referred to Dr. $newDoctorName. Reason: $reason');
  }

  // Escalate Appointment
  Future<void> escalateAppointment({
    required String appointmentId,
    required String newDoctorId,
    required String newDoctorName,
    required String newDoctorRole,
    required String reason,
    required String currentUser,
  }) async {
    final doc = await _db.collection(_collection).doc(appointmentId).get();
    if (!doc.exists) return;
    
    final data = doc.data() as Map<String, dynamic>;
    final currentDoctorId = data['doctorId'] as String?;
    final originalDoctorId = data['originalDoctorId'] as String? ?? currentDoctorId;
    final originalDoctorName = data['originalDoctorName'] as String? ?? data['doctorName'] as String?;
    
    final referredDoctors = List<String>.from(data['referredDoctors'] ?? []);
    if (currentDoctorId != null && !referredDoctors.contains(currentDoctorId)) {
      referredDoctors.add(currentDoctorId);
    }
    
    await _db.collection(_collection).doc(appointmentId).update({
      'originalDoctorId': originalDoctorId,
      'originalDoctorName': originalDoctorName,
      'doctorId': newDoctorId,
      'doctorName': newDoctorName,
      'doctorRole': newDoctorRole,
      'referredDoctors': referredDoctors,
      'escalationStatus': 'escalated',
      'lastModifiedBy': currentUser,
      'lastModifiedAt': FieldValue.serverTimestamp(),
    });
    
    await _logAppointmentEvent(appointmentId, TimelineEventType.appointmentEscalated, 'Appointment Escalated', 'Escalated to Dr. $newDoctorName. Reason: $reason');
  }

  // Update Status (Approve/Cancel/Complete)
  Future<void> updateAppointmentStatus(String id, String status, {String? lastModifiedBy}) async {
    await _db.collection(_collection).doc(id).update({
      'status': status,
      if (lastModifiedBy != null) 'lastModifiedBy': lastModifiedBy,
      'lastModifiedAt': FieldValue.serverTimestamp(),
    });
  }

  // Approve Appointment
  Future<void> approveAppointment(String id, String adminId) async {
    await _db.collection(_collection).doc(id).update({
      'status': 'approved',
      'approvedBy': adminId,
      'approvedAt': FieldValue.serverTimestamp(),
    });
    await _logAppointmentEvent(id, TimelineEventType.appointmentApproved, 'Appointment Approved', 'Your appointment has been approved.');
  }

  // Reject Appointment
  Future<void> rejectAppointment(String id, {String? reason, String? rejectedBy}) async {
    await _db.collection(_collection).doc(id).update({
      'status': 'rejected',
      if (reason != null) 'rejectionReason': reason,
      if (rejectedBy != null) 'rejectedBy': rejectedBy,
      'rejectedAt': FieldValue.serverTimestamp(),
    });
    await _logAppointmentEvent(id, TimelineEventType.appointmentRejected, 'Appointment Rejected', reason != null ? 'Reason: ' : 'Your appointment was rejected.');
  }

  // Complete Appointment
  Future<void> completeAppointment(String id, {String? lastModifiedBy}) async {
    await _db.collection(_collection).doc(id).update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
      if (lastModifiedBy != null) 'lastModifiedBy': lastModifiedBy,
      'lastModifiedAt': FieldValue.serverTimestamp(),
    });
    await _logAppointmentEvent(id, TimelineEventType.appointmentCompleted, 'Appointment Completed', 'Your appointment was completed successfully.');
  }

  // Cancel Appointment
  Future<void> cancelAppointment(String id) async {
    await _db.collection(_collection).doc(id).update({
      'status': 'cancelled',
      'cancelledAt': FieldValue.serverTimestamp(),
    });
    await _logAppointmentEvent(id, TimelineEventType.appointmentCancelled, 'Appointment Cancelled', 'Your appointment has been cancelled.');
  }

  Future<void> _logAppointmentEvent(String id, TimelineEventType type, String title, String desc) async {
    final doc = await _db.collection(_collection).doc(id).get();
    if (doc.exists) {
      final appt = AppointmentModel.fromFirestore(doc);
      HealthTimelineService().logEvent(
        patientId: appt.patientId,
        eventType: type,
        title: title,
        description: desc,
        doctorId: appt.doctorId,
        doctorName: appt.doctorName,
        sourceDocId: id,
      );
    }
  }

  // Delete Appointment History
  Future<void> deleteAppointment(String id) async {
    await _db.collection(_collection).doc(id).delete();
  }

  // Future: Role-based user counts
  Future<int> getCountByRole(String role) async {
    final snapshot = await _db
        .collection('users')
        .where('subRole', isEqualTo: role)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // Future: Global prescription count
  Future<int> getPrescriptionCount() async {
    final snapshot = await _db
        .collection('prescriptions')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // Future: Today's Appointments Count
  Future<int> getTodayAppointmentCount() async {
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final snapshot = await _db
        .collection(_collection)
        .where('appointmentDate', isEqualTo: todayStr)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // Future: Pending Appointments Count
  Future<int> getPendingAppointmentCount() async {
    final snapshot = await _db
        .collection(_collection)
        .where('status', isEqualTo: 'pending')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // Future: Completed Appointments Count
  Future<int> getCompletedAppointmentCount() async {
    final snapshot = await _db
        .collection(_collection)
        .where('status', isEqualTo: 'completed')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  // Stream: Today's Appointments for specific doctor
  Stream<List<AppointmentModel>> getTodayDoctorAppointmentsStream(String doctorId) {
    final today = DateTime.now();
    final todayStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    
    return _db
        .collection(_collection)
        .where('doctorId', isEqualTo: doctorId)
        .where('appointmentDate', isEqualTo: todayStr)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppointmentModel.fromFirestore(doc))
            .toList());
  }

  // Stream: Appointments for specific doctor
  Stream<List<AppointmentModel>> getDoctorAppointments(String doctorId) {
    return _db
        .collection(_collection)
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          debugPrint(
            'DEBUG: getDoctorAppointments - Found ${snapshot.docs.length} appointments for Doctor: $doctorId',
          );
          return snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
        })
        .handleError((error) {
          debugPrint('DEBUG: Firestore Error in getDoctorAppointments: $error');
        });
  }

  // Stream: Real Doctors for Booking
  Stream<List<Map<String, dynamic>>> getDoctorsStream() {
    debugPrint(
      'DEBUG: Initializing getDoctorsStream query for roles: [Senior Doctor, Junior Doctor]',
    );
    return _db
        .collection('users')
        .where('subRole', whereIn: ['Senior Doctor', 'Junior Doctor'])
        .snapshots()
        .map((snapshot) {
          debugPrint(
            'DEBUG: getDoctorsStream - Documents returned: ${snapshot.docs.length}',
          );
          if (snapshot.docs.isEmpty) {
            debugPrint(
              'DEBUG: getDoctorsStream - No documents matched the role filter.',
            );
          }
          return snapshot.docs.map((doc) {
            final data = doc.data();
            debugPrint(
              'DEBUG: Doctor: ${data['fullName']} | Role: ${data['role']}',
            );
            data['uid'] = doc.id;
            data['qualification'] = data['qualification'] ?? 'N/A';
            data['specialization'] =
                data['specialization'] ?? 'General Physician';
            data['experience'] = data['experience'] ?? '0';
            data['profileImage'] = data['profileImage'];
            return data;
          }).toList();
        })
        .handleError((error) {
          debugPrint('DEBUG: Firestore Error in getDoctorsStream: $error');
        });
  }

  // Stream: All Appointments (Admin & Senior Doctor)
  Stream<List<AppointmentModel>> getAllAppointments() {
    return _db
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Stream: Patient Specific History
  Stream<List<AppointmentModel>> getPatientAppointments(String patientId) {
    debugPrint('DEBUG: Creating getPatientAppointments Stream for patient: $patientId');
    return _db
        .collection(_collection)
        .where('patientId', isEqualTo: patientId)
        .snapshots()
        .map((snapshot) {
          debugPrint('DEBUG: getPatientAppointments - Found ${snapshot.docs.length} documents');
          
          final appointments = <AppointmentModel>[];
          for (var doc in snapshot.docs) {
            try {
              appointments.add(AppointmentModel.fromFirestore(doc));
            } catch (e) {
              debugPrint('DEBUG: getPatientAppointments - Parsing error for doc ${doc.id}: $e');
            }
          }
          
          appointments.sort((a, b) {
            final dateA = a.createdAt ?? DateTime.now();
            final dateB = b.createdAt ?? DateTime.now();
            return dateB.compareTo(dateA);
          });
          
          return appointments;
        })
        .handleError((error) {
          debugPrint('DEBUG: Firebase Exception in getPatientAppointments: $error');
          throw error;
        });
  }

  // Stream: Approved Appointments (Junior Doctor)
  Stream<List<AppointmentModel>> getApprovedAppointments() {
    return _db
        .collection(_collection)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Stream: Pending Appointments
  Stream<List<AppointmentModel>> getPendingAppointments() {
    return _db
        .collection(_collection)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList(),
        );
  }

  // Stream: Pending Appointments for specific doctor (before admin approval)
  Stream<List<AppointmentModel>> getPendingDoctorAppointments(String doctorId) {
    return _db
        .collection(_collection)
        .where('doctorId', isEqualTo: doctorId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
          debugPrint(
            'DEBUG: getPendingDoctorAppointments - Found  pending appointments for Doctor: ',
          );
          return snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
        })
        .handleError((error) {
          debugPrint('DEBUG: Firestore Error in getPendingDoctorAppointments: ');
        });
  }

  // Stream: Approved Appointments for specific doctor (after admin approval)
  Stream<List<AppointmentModel>> getApprovedDoctorAppointments(String doctorId) {
    return _db
        .collection(_collection)
        .where('doctorId', isEqualTo: doctorId)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((snapshot) {
          debugPrint(
            'DEBUG: getApprovedDoctorAppointments - Found ${snapshot.docs.length} approved appointments for Doctor: $doctorId',
          );
          return snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
        })
        .handleError((error) {
          debugPrint('DEBUG: Firestore Error in getApprovedDoctorAppointments: $error');
        });
  }

  // Stream: All appointments (pending + approved) for specific doctor - "My Patient Requests"
  Stream<List<AppointmentModel>> getDoctorPatientRequests(String doctorId) {
    return _db
        .collection(_collection)
        .where('doctorId', isEqualTo: doctorId)
        .where('status', whereIn: ['pending', 'approved'])
        .snapshots()
        .map((snapshot) {
          debugPrint(
            'DEBUG: getDoctorPatientRequests - Found ${snapshot.docs.length} requests for Doctor: $doctorId',
          );
          return snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
        })
        .handleError((error) {
          debugPrint('DEBUG: Firestore Error in getDoctorPatientRequests: $error');
        });
  }

  // Stream: Latest Upcoming Appointment for Home Screen
  Stream<AppointmentModel?> getLatestUpcomingAppointment(String patientId) {
    return _db
        .collection(_collection)
        .where('patientId', isEqualTo: patientId)
        .where('status', whereIn: ['pending', 'approved', 'in_consultation', 'active'])
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          final appointments = snapshot.docs
              .map((doc) => AppointmentModel.fromFirestore(doc))
              .toList();
          appointments.sort((a, b) {
            final dateA = a.createdAt ?? DateTime.now();
            final dateB = b.createdAt ?? DateTime.now();
            return dateB.compareTo(dateA);
          });
          return appointments.first;
        });
  }
}
