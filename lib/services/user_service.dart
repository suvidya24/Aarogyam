import 'package:aarogyam/models/app_user.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  UserService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Future<void> createOrUpdateUser({
    required String uid,
    required String fullName,
    required String email,
    required String role,
    String? subRole,
    String? profileImage,
  }) async {
    final userRef = _users.doc(uid);
    final existing = await userRef.get();

    if (!existing.exists && role == 'patient') {
      final counterRef = _firestore.collection('system').doc('counters');

      await _firestore.runTransaction((transaction) async {
        final counterSnap = await transaction.get(counterRef);
        int currentCount = 0;

        if (counterSnap.exists) {
          final data = counterSnap.data();
          if (data != null && data.containsKey('patientCount')) {
            currentCount = data['patientCount'] as int;
          }
        }

        final nextCount = currentCount + 1;
        transaction.set(counterRef, {'patientCount': nextCount}, SetOptions(merge: true));

        final generatedId = 'PAT-${nextCount.toString().padLeft(6, '0')}';

        final data = <String, dynamic>{
          'uid': uid,
          'fullName': fullName,
          'email': email,
          'role': role,
          if (subRole != null) 'subRole': subRole,
          'isActive': true,
          'profileImage': profileImage,
          'patientId': generatedId,
          'createdAt': FieldValue.serverTimestamp(),
        };

        transaction.set(userRef, data, SetOptions(merge: true));
      });
    } else {
      final data = <String, dynamic>{
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'role': role,
        if (subRole != null) 'subRole': subRole,
        'isActive': true,
        'profileImage': profileImage,
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
      };
      await userRef.set(data, SetOptions(merge: true));
    }
  }


  Stream<AppUser?> getUserStream(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AppUser.fromMap({...doc.data()!, 'uid': doc.id});
    });
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUser.fromMap({...doc.data()!, 'uid': doc.id});
  }

  Future<AppUser?> getUserByEmail(String email) async {
    try {
      final query = await _users
          .where('email', isEqualTo: email)
          .limit(1)
          .get(const GetOptions(source: Source.server));
      if (query.docs.isEmpty) return null;
      return AppUser.fromMap({...query.docs.first.data(), 'uid': query.docs.first.id});
    } catch (e) {
      final query = await _users
          .where('email', isEqualTo: email)
          .limit(1)
          .get(const GetOptions(source: Source.cache));
      if (query.docs.isEmpty) return null;
      return AppUser.fromMap({...query.docs.first.data(), 'uid': query.docs.first.id});
    }
  }

  Future<String?> assignMissingPatientId(String uid) async {
    final userRef = _users.doc(uid);
    final existing = await userRef.get();

    if (existing.exists &&
        existing.data()!['role'] == 'patient' &&
        existing.data()!['patientId'] == null) {
      final counterRef = _firestore.collection('system').doc('counters');

      return await _firestore.runTransaction((transaction) async {
        final counterSnap = await transaction.get(counterRef);
        int currentCount = 0;

        if (counterSnap.exists) {
          final data = counterSnap.data();
          if (data != null && data.containsKey('patientCount')) {
            currentCount = data['patientCount'] as int;
          }
        }

        final nextCount = currentCount + 1;
        transaction.set(counterRef, {'patientCount': nextCount}, SetOptions(merge: true));

        final generatedId = 'PAT-${nextCount.toString().padLeft(6, '0')}';

        transaction.set(userRef, {'patientId': generatedId}, SetOptions(merge: true));
        return generatedId;
      });
    }
    return existing.data()?['patientId'] as String?;
  }
}
