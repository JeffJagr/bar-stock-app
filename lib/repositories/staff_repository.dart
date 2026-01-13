import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class StaffRepository {
  StaffRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Stream<List<StaffUserModel>> watchStaff(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .orderBy('name')
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => StaffUserModel.fromFirestore(doc, companyId: companyId))
            .toList();
      },
    );
  }

  Future<void> addStaff({
    required String companyId,
    required String name,
    required String pin,
  }) async {
    final trimmedName = name.trim();
    final trimmedPin = pin.trim();
    if (trimmedName.isEmpty) {
      throw StateError('Name is required.');
    }
    if (trimmedPin.isEmpty) {
      throw StateError('PIN is required.');
    }

    final existing = await _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .where('pin', isEqualTo: trimmedPin)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty) {
      throw StateError('PIN already in use.');
    }

    await _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .add({
      'name': trimmedName,
      'pin': trimmedPin,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteStaff({
    required String companyId,
    required String staffUserId,
  }) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .doc(staffUserId)
        .delete();
  }

  // TODO: Add staff PIN reset + audit trail for changes.
}
