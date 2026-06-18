import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class StaffRepository {
  StaffRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Stream<List<StaffUserModel>> watchStaff(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <StaffUserModel>[]);
    }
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
    String role = 'staff',
    Map<String, bool>? permissions,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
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

    final effectivePermissions = permissions ??
        <String, bool>{
          'adjustQuantities': true,
          'createOrders': true,
          'confirmOrders': false,
          'receiveOrders': false,
          'editProducts': false,
          // Legacy keys kept for backward compatibility.
          'canEditInventory': true,
          'canCreateOrders': true,
          'canUpdateOrderStatus': false,
          'canEditProducts': false,
        };

    await _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .add({
      'companyId': companyId,
      'name': trimmedName,
      'pin': trimmedPin,
      'role': role.trim().isEmpty ? 'staff' : role.trim(),
      'permissions': effectivePermissions,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateStaffPermissions({
    required String companyId,
    required String staffUserId,
    required Map<String, bool> permissions,
    String? updatedByUserId,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    if (staffUserId.trim().isEmpty) {
      throw StateError('Staff user is required.');
    }
    final normalized = <String, bool>{};
    for (final entry in permissions.entries) {
      final key = entry.key.trim();
      if (key.isEmpty) continue;
      normalized[key] = entry.value == true;
    }
    final staffRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .doc(staffUserId);
    await staffRef.update({
      'companyId': companyId,
      'permissions': normalized,
      'permissionsUpdatedAt': FieldValue.serverTimestamp(),
      if (updatedByUserId != null && updatedByUserId.trim().isNotEmpty)
        'permissionsUpdatedBy': updatedByUserId.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<StaffUserModel?> watchStaffUser({
    required String companyId,
    required String staffUserId,
  }) {
    if (companyId.trim().isEmpty || staffUserId.trim().isEmpty) {
      return Stream.value(null);
    }
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .doc(staffUserId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return StaffUserModel.fromFirestore(doc, companyId: companyId);
    });
  }

  Future<void> deleteStaff({
    required String companyId,
    required String staffUserId,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .doc(staffUserId)
        .delete();
  }

  Future<void> deactivateStaff({
    required String companyId,
    required String staffUserId,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    if (staffUserId.trim().isEmpty) {
      throw StateError('Staff user is required.');
    }
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users')
        .doc(staffUserId)
        .update({
      'companyId': companyId,
      'active': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> resetStaffPin({
    required String companyId,
    required String staffUserId,
    required String newPin,
    required String resetByUserId,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    if (staffUserId.trim().isEmpty) {
      throw StateError('Staff user is required.');
    }
    final trimmedPin = newPin.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(trimmedPin)) {
      throw StateError('PIN must be a 4-digit number.');
    }
    if (resetByUserId.trim().isEmpty) {
      throw StateError('Reset user is required.');
    }

    final usersRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('users');
    final existing = await usersRef
        .where('pin', isEqualTo: trimmedPin)
        .limit(1)
        .get();
    if (existing.docs.isNotEmpty && existing.docs.first.id != staffUserId) {
      throw StateError('PIN already in use.');
    }

    final staffRef = usersRef.doc(staffUserId);
    final auditRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('staffAudit')
        .doc();
    final batch = _firestore.batch();
    batch.update(staffRef, {
      'companyId': companyId,
      'pin': trimmedPin,
      'pinUpdatedAt': FieldValue.serverTimestamp(),
      'pinUpdatedBy': resetByUserId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(auditRef, {
      'companyId': companyId,
      'action': 'pin_reset',
      'staffUserId': staffUserId,
      'resetBy': resetByUserId,
      'resetAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  // TODO: Add "force reset on next login" flow for staff PIN changes.
}
