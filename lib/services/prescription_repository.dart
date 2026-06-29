// Removed dart:io import
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:aarogyam/models/prescription_model.dart';
import 'package:flutter/foundation.dart';
import '../models/health_timeline_event.dart';
import 'health_timeline_service.dart';


class PrescriptionRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Stream<List<PrescriptionModel>> getPrescriptions(String role, String userId) {
    if (role == 'Admin') {
      // Admin retains global view
      return getAllPrescriptions();
    } else if (role == 'Senior Doctor' || role == 'Junior Doctor') {
      // Doctors see only prescriptions for cases they are assigned to
      return getPrescriptionsForDoctor(userId);
    } else {
      return getPrescriptionsForPatient(userId);
    }
  }

  Stream<List<PrescriptionModel>> getPrescriptionsForPatient(String patientId) {
    return _firestore
        .collection('prescriptions')
        .where('patientId', isEqualTo: patientId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => PrescriptionModel.fromFirestore(doc))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<PrescriptionModel>> getPrescriptionsForDoctor(String doctorId) {
    return _firestore
        .collection('prescriptions')
        .where('doctorId', isEqualTo: doctorId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs
              .map((doc) => PrescriptionModel.fromFirestore(doc))
              .toList();
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return list;
        });
  }

  Stream<List<PrescriptionModel>> getAllPrescriptions() {
    return _firestore
        .collection('prescriptions')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => PrescriptionModel.fromFirestore(doc))
              .toList(),
        );
  }

  Future<String?> uploadAttachment(dynamic file, String fileName, {Uint8List? fileBytes}) async {
    try {
      Reference ref = _storage.ref().child('prescriptions/$fileName');
      UploadTask uploadTask;
      if (fileBytes != null) {
        uploadTask = ref.putData(fileBytes);
      } else {
        throw Exception("No file bytes available");
      }
      TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  Future<void> savePrescription(PrescriptionModel prescription) async {
    final isNew = prescription.prescriptionId.isEmpty;
    final docRef = _firestore.collection('prescriptions').doc(isNew ? null : prescription.prescriptionId);
    
    final finalId = isNew ? docRef.id : prescription.prescriptionId;
    final data = prescription.toMap();
    if (isNew) data['prescriptionId'] = finalId;

    await docRef.set(data, SetOptions(merge: true));

    await HealthTimelineService().logEvent(
      patientId: prescription.patientId,
      eventType: isNew ? TimelineEventType.prescriptionCreated : TimelineEventType.prescriptionUpdated,
      title: isNew ? 'Prescription Added' : 'Prescription Updated',
      description: 'Prescription for ',
      doctorId: prescription.doctorId,
      doctorName: prescription.doctorName,
      sourceDocId: finalId,
    );
  }

  Future<void> deletePrescription(String id) async {
    await _firestore.collection('prescriptions').doc(id).delete();
  }
}
