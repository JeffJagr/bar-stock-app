import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/services.dart';

class StaffAuthSession {
  const StaffAuthSession({
    required this.companyId,
    required this.staffUserId,
    required this.sessionUserId,
  });

  final String companyId;
  final String staffUserId;
  final String sessionUserId;
}

class AuthRepository {
  AuthRepository(this._firebaseService, this._logger);

  final FirebaseService _firebaseService;
  final LoggerService _logger;

  FirebaseAuth get _auth => _firebaseService.auth;
  FirebaseFirestore get _firestore => _firebaseService.firestore;

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInOwner({
    required String email,
    required String password,
  }) {
    return _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<UserCredential> signUpOwner({
    required String email,
    required String password,
    String? name,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = _auth.currentUser ?? credential.user;
    if (user == null) {
      throw StateError('Unable to create user profile.');
    }
    await _firestore.collection('users').doc(user.uid).set({
      'email': user.email,
      'name': (name ?? '').trim().isEmpty ? null : name?.trim(),
      'role': 'owner',
      'companyIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
    return credential;
  }

  Future<void> signOut() => _auth.signOut();

  Future<StaffAuthSession> signInStaff({
    required String companyCode,
    required String pin,
  }) async {
    final code = companyCode.trim().toUpperCase();
    final pinValue = pin.trim();
    if (code.isEmpty || pinValue.isEmpty) {
      throw StateError('Missing company code or PIN.');
    }

    final anonCred = await _auth.signInAnonymously();
    final sessionUserId = anonCred.user?.uid;
    if (sessionUserId == null) {
      throw StateError('Unable to create staff session.');
    }

    try {
      final staffPinDoc = await _firestore
          .collection('staffPins')
          .doc(code)
          .get();
      if (!staffPinDoc.exists) {
        throw StateError('Invalid company code.');
      }
      final companyId = staffPinDoc.data()?['companyId'] as String?;
      if (companyId == null || companyId.isEmpty) {
        throw StateError('Company not found for this code.');
      }

      await _firestore.collection('staffLoginAttempts').doc(sessionUserId).set({
        'companyId': companyId,
        'companyCode': code,
        'createdAt': FieldValue.serverTimestamp(),
      });

      var staffSnap = await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('users')
          .where('pin', isEqualTo: pinValue)
          .where('active', isEqualTo: true)
          .limit(1)
          .get();
      if (staffSnap.docs.isEmpty) {
        final legacyStaffSnap = await _firestore
            .collection('companies')
            .doc(companyId)
            .collection('users')
            .where('pin', isEqualTo: pinValue)
            .limit(1)
            .get();
        if (legacyStaffSnap.docs.isNotEmpty) {
          final legacyData = legacyStaffSnap.docs.first.data();
          final isActive = legacyData['active'] as bool? ?? true;
          if (isActive) {
            staffSnap = legacyStaffSnap;
          }
        }
      }
      if (staffSnap.docs.isEmpty) {
        throw StateError('Invalid PIN.');
      }

      final staffUserId = staffSnap.docs.first.id;
      final staffName = (staffSnap.docs.first.data()['name'] as String? ?? '')
          .trim();
      final authUser = _auth.currentUser;
      if (authUser != null &&
          staffName.isNotEmpty &&
          authUser.displayName != staffName) {
        try {
          await authUser.updateDisplayName(staffName);
        } catch (_) {
          // Ignore profile update errors; session can continue without displayName.
        }
      }
      await _firestore.collection('staffSessions').doc(sessionUserId).set({
        'companyId': companyId,
        'staffUserId': staffUserId,
        if (staffName.isNotEmpty) 'staffName': staffName,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _firestore
          .collection('staffLoginAttempts')
          .doc(sessionUserId)
          .delete();

      return StaffAuthSession(
        companyId: companyId,
        staffUserId: staffUserId,
        sessionUserId: sessionUserId,
      );
    } catch (e) {
      try {
        if (sessionUserId.isNotEmpty) {
          await _firestore
              .collection('staffLoginAttempts')
              .doc(sessionUserId)
              .delete();
        }
      } catch (_) {}
      try {
        await _auth.signOut();
      } catch (_) {}
      rethrow;
    }
  }

  Future<void> signOutStaff() async {
    final sessionUserId = _auth.currentUser?.uid;
    if (sessionUserId != null && sessionUserId.isNotEmpty) {
      try {
        await _firestore
            .collection('staffSessions')
            .doc(sessionUserId)
            .delete();
      } on FirebaseException catch (e, _) {
        _logger.warn(
          'Failed to delete staff session $sessionUserId: ${e.code}',
        );
        try {
          await _firestore.collection('staffSessions').doc(sessionUserId).set({
            'active': false,
            'endedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        } catch (inner, innerStack) {
          _logger.error(
            'Failed to mark staff session inactive',
            error: inner,
            stackTrace: innerStack,
          );
        }
      }
    }
    try {
      await _auth.signOut();
    } catch (e, stackTrace) {
      _logger.error(
        'Failed to sign out staff',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
