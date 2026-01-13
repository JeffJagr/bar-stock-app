import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class CompanyRepository {
  CompanyRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Future<CompanyCreateResult> createCompany({
    required String name,
  }) async {
    final companyName = name.trim();
    if (companyName.isEmpty) {
      throw StateError('Company name is required.');
    }

    final ownerId = _firebaseService.auth.currentUser?.uid;
    if (ownerId == null || ownerId.isEmpty) {
      throw StateError('Owner must be signed in to create a company.');
    }

    final companyCode = _generateCompanyCode();
    final companyRef = _firestore.collection('companies').doc();
    final companyId = companyRef.id;
    await companyRef.set({
      'name': companyName,
      'ownerIds': [ownerId],
      'companyCode': companyCode,
      'plan': 'full',
      'createdAt': FieldValue.serverTimestamp(),
    });

    final batch = _firestore.batch();
    batch.set(
      companyRef.collection('members').doc(ownerId),
      {
        'role': 'owner',
        'joinedAt': FieldValue.serverTimestamp(),
      },
    );
    batch.set(
      companyRef.collection('counters').doc('default'),
      {
        'nextOrderNumber': 1,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
    await batch.commit();

    var staffPinCreated = true;
    try {
      await _firestore.collection('staffPins').doc(companyCode).set({
        'companyId': companyId,
        'name': companyName,
      });
    } on FirebaseException catch (_) {
      // Ignore staff pin creation failures so owners can still proceed.
      staffPinCreated = false;
    }

    return CompanyCreateResult(
      companyId: companyId,
      staffPinCreated: staffPinCreated,
    );
  }

  Future<List<CompanyModel>> fetchCompaniesForOwner({
    required String uid,
    String? email,
  }) async {
    final results = <CompanyModel>[];

    final ownerSnap = await _firestore
        .collection('companies')
        .where('ownerIds', arrayContains: uid)
        .get();
    for (final doc in ownerSnap.docs) {
      results.add(CompanyModel.fromFirestore(doc));
    }

    final normalizedEmail = email?.trim();
    if (normalizedEmail != null && normalizedEmail.isNotEmpty) {
      try {
        final partnerSnap = await _firestore
            .collection('companies')
            .where('partnerEmails', arrayContains: normalizedEmail)
            .get();
        for (final doc in partnerSnap.docs) {
          final company = CompanyModel.fromFirestore(doc);
          if (!results.any((c) => c.id == company.id)) {
            results.add(company);
          }
        }
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') {
          rethrow;
        }
      }
    }

    return results;
  }

  Stream<CompanyModel?> watchCompany(String companyId) {
    return _firestore.collection('companies').doc(companyId).snapshots().map(
      (doc) {
        if (!doc.exists) return null;
        return CompanyModel.fromFirestore(doc);
      },
    );
  }

  Future<void> renameCompany({
    required String companyId,
    required String name,
  }) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .update({'name': name.trim()});
  }

  Future<void> invitePartner({
    required String companyId,
    required String email,
  }) {
    final normalized = email.trim().toLowerCase();
    return _firestore.collection('companies').doc(companyId).update({
      'partnerEmails': FieldValue.arrayUnion([normalized]),
    });
  }

  String _generateCompanyCode() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final randomPart = now.toRadixString(36).toUpperCase();
    return randomPart.substring(randomPart.length - 6).padLeft(6, '0');
  }

  // TODO: Add company deletion workflow when backend support is ready.
}

class CompanyCreateResult {
  const CompanyCreateResult({
    required this.companyId,
    required this.staffPinCreated,
  });

  final String companyId;
  final bool staffPinCreated;
}
