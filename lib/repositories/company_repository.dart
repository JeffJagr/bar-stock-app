import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class CompanyRepository {
  CompanyRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;
  static const int _maxBatchWrites = 450;
  static const List<String> _backupCollections = <String>[
    'products',
    'inventory',
    'orders',
    'notes',
    'suppliers',
    'users',
    'auditLogs',
    'orderHistory',
    'inventoryHistory',
  ];

  Future<CompanyCreateResult> createCompany({required String name}) async {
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
      'notificationSettings': const CompanyNotificationSettings().toJson(),
      'plan': 'full',
      'createdAt': FieldValue.serverTimestamp(),
    });

    final batch = _firestore.batch();
    batch.set(companyRef.collection('members').doc(ownerId), {
      'role': 'owner',
      'joinedAt': FieldValue.serverTimestamp(),
    });
    batch.set(companyRef.collection('counters').doc('default'), {
      'nextOrderNumber': 1,
      'createdAt': FieldValue.serverTimestamp(),
    });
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

    await _firestore.collection('users').doc(ownerId).set({
      'companyIds': FieldValue.arrayUnion([companyId]),
    }, SetOptions(merge: true));

    return CompanyCreateResult(
      companyId: companyId,
      staffPinCreated: staffPinCreated,
    );
  }

  Future<List<CompanyModel>> fetchCompaniesForOwner({
    required String uid,
    String? email,
  }) async {
    if (uid.trim().isEmpty) {
      return const [];
    }
    final results = <CompanyModel>[];
    final companyIds = <String>{};

    final userSnap = await _firestore.collection('users').doc(uid).get();
    final userData = userSnap.data();
    if (userData != null) {
      final ids = userData['companyIds'];
      if (ids is List) {
        companyIds.addAll(ids.whereType<String>());
      }
    }

    if (companyIds.isNotEmpty) {
      final snapshots = await Future.wait(
        companyIds.map(
          (companyId) => _firestore.collection('companies').doc(companyId).get(),
        ),
      );
      for (final doc in snapshots) {
        if (doc.exists) {
          results.add(CompanyModel.fromFirestore(doc));
        }
      }
    }

    final fallbackIds = <String>{};
    if (results.isEmpty) {
      final ownerSnap = await _firestore
          .collection('companies')
          .where('ownerIds', arrayContains: uid)
          .get();
      for (final doc in ownerSnap.docs) {
        fallbackIds.add(doc.id);
        results.add(CompanyModel.fromFirestore(doc));
      }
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
            fallbackIds.add(company.id);
            results.add(company);
          }
        }
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') {
          rethrow;
        }
      }
    }

    if (fallbackIds.isNotEmpty) {
      await _firestore.collection('users').doc(uid).set({
        'companyIds': FieldValue.arrayUnion(fallbackIds.toList()),
      }, SetOptions(merge: true));
      // TODO: Remove ownerIds/partnerEmails fallback once user.companyIds is canonical.
    }

    return results;
  }

  Stream<CompanyModel?> watchCompany(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(null);
    }
    return _firestore.collection('companies').doc(companyId).snapshots().map((
      doc,
    ) {
      if (!doc.exists) return null;
      return CompanyModel.fromFirestore(doc);
    });
  }

  Stream<List<Map<String, dynamic>>> watchAuditLogs(String companyId) {
    final trimmed = companyId.trim();
    if (trimmed.isEmpty) {
      return Stream.value(const <Map<String, dynamic>>[]);
    }
    return _firestore
        .collection('companies')
        .doc(trimmed)
        .collection('auditLogs')
        .orderBy('createdAt', descending: true)
        .limit(400)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return {'id': doc.id, ...doc.data()};
          }).toList();
        });
  }

  Future<void> renameCompany({
    required String companyId,
    required String name,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    return _firestore.collection('companies').doc(companyId).update({
      'name': name.trim(),
    });
  }

  Future<void> updateCompanyPlan({
    required String companyId,
    required String plan,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final normalized = plan.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw StateError('Plan is required.');
    }
    return _firestore.collection('companies').doc(companyId).update({
      'plan': normalized,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCompanyThemeSeed({
    required String companyId,
    required int themeSeed,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    return _firestore.collection('companies').doc(companyId).update({
      'themeSeed': themeSeed,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCategoryColor({
    required String companyId,
    required String category,
    int? colorValue,
  }) async {
    final trimmedCompanyId = companyId.trim();
    final trimmedCategory = category.trim();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('No active company selected.');
    }
    if (trimmedCategory.isEmpty) {
      throw StateError('Category is required.');
    }

    final companyRef = _firestore.collection('companies').doc(trimmedCompanyId);
    await _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(companyRef);
      final data = snap.data();
      final next = <String, dynamic>{};
      final current = data?['categoryColors'];
      if (current is Map) {
        for (final entry in current.entries) {
          final key = entry.key.toString().trim();
          if (key.isEmpty) continue;
          final value = entry.value;
          if (value is num) {
            next[key] = value.toInt();
          } else if (value is String) {
            final parsed = int.tryParse(value);
            if (parsed != null) {
              next[key] = parsed;
            }
          }
        }
      }

      if (colorValue == null) {
        next.remove(trimmedCategory);
      } else {
        next[trimmedCategory] = colorValue;
      }

      transaction.set(companyRef, {
        'categoryColors': next,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> updateCompanyLogoUrl({
    required String companyId,
    String? logoUrl,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final normalized = logoUrl?.trim();
    return _firestore.collection('companies').doc(companyId).update({
      'logoUrl': (normalized == null || normalized.isEmpty)
          ? FieldValue.delete()
          : normalized,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateCompanyCode({
    required String companyId,
    required String companyCode,
  }) async {
    final trimmedCompanyId = companyId.trim();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('No active company selected.');
    }
    final normalizedCode = companyCode.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{4,12}$').hasMatch(normalizedCode)) {
      throw StateError(
        'Company code must be 4-12 characters using only letters and numbers.',
      );
    }

    final companyRef = _firestore.collection('companies').doc(trimmedCompanyId);
    final companySnap = await companyRef.get();
    final currentCode = (companySnap.data()?['companyCode'] as String?)
        ?.trim()
        .toUpperCase();
    if (currentCode == normalizedCode) {
      return;
    }

    final pinRef = _firestore.collection('staffPins').doc(normalizedCode);
    final existingPin = await pinRef.get();
    final existingCompanyId = existingPin.data()?['companyId'] as String?;
    if (existingPin.exists && existingCompanyId != trimmedCompanyId) {
      throw StateError('This company code is already in use.');
    }

    final companyName = (companySnap.data()?['name'] as String?)?.trim();
    final batch = _firestore.batch();
    batch.set(companyRef, {
      'companyCode': normalizedCode,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(pinRef, {
      'companyId': trimmedCompanyId,
      'name': companyName ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (currentCode != null &&
        currentCode.isNotEmpty &&
        currentCode != normalizedCode) {
      batch.delete(_firestore.collection('staffPins').doc(currentCode));
    }
    await batch.commit();
  }

  Future<void> updateNotificationSettings({
    required String companyId,
    required CompanyNotificationSettings settings,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    return _firestore.collection('companies').doc(companyId).set({
      'notificationSettings': settings.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> invitePartner({
    required String companyId,
    required String email,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) {
      throw StateError('Partner email is required.');
    }

    final companyRef = _firestore.collection('companies').doc(companyId);
    final companySnap = await companyRef.get();
    final companyName = (companySnap.data()?['name'] as String?)?.trim();
    final inviteRef = companyRef.collection('invites').doc(normalized);
    final inviterId = _firebaseService.auth.currentUser?.uid;
    final batch = _firestore.batch();
    batch.set(companyRef, {
      'partnerEmails': FieldValue.arrayUnion([normalized]),
    }, SetOptions(merge: true));
    batch.set(inviteRef, {
      'email': normalized,
      'companyId': companyId,
      'companyName': companyName,
      'invitedBy': inviterId,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();
    try {
      final match = await _firestore
          .collection('users')
          .where('email', isEqualTo: normalized)
          .limit(1)
          .get();
      if (match.docs.isEmpty) {
        // TODO: Add pending invite flow for partners without a user profile yet.
        return;
      }
      final userId = match.docs.first.id;
      await _firestore.collection('users').doc(userId).set({
        'companyIds': FieldValue.arrayUnion([companyId]),
      }, SetOptions(merge: true));
      await inviteRef.set({
        'status': 'linked',
        'linkedUserId': userId,
        'linkedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (_) {
      // TODO: Move partner linking to a callable function with elevated privileges.
    }
  }

  Future<void> leaveCompany({
    required String companyId,
    required String userId,
    String? email,
  }) async {
    final trimmedCompanyId = companyId.trim();
    final trimmedUserId = userId.trim();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('No active company selected.');
    }
    if (trimmedUserId.isEmpty) {
      throw StateError('User is missing.');
    }

    final companyRef = _firestore.collection('companies').doc(trimmedCompanyId);
    final snapshot = await companyRef.get();
    if (!snapshot.exists) {
      throw StateError('Company not found.');
    }
    final data = snapshot.data() ?? const <String, dynamic>{};
    final ownerIds =
        (data['ownerIds'] as List?)?.whereType<String>().toList() ?? <String>[];
    final normalizedEmail = email?.trim().toLowerCase();
    final isOwner = ownerIds.contains(trimmedUserId);
    if (isOwner && ownerIds.length <= 1) {
      throw StateError('At least one owner must remain.');
    }

    final batch = _firestore.batch();
    final companyUpdates = <String, dynamic>{};
    if (isOwner) {
      companyUpdates['ownerIds'] = FieldValue.arrayRemove([trimmedUserId]);
    }
    if (normalizedEmail != null && normalizedEmail.isNotEmpty) {
      companyUpdates['partnerEmails'] = FieldValue.arrayRemove([
        normalizedEmail,
      ]);
      batch.delete(companyRef.collection('invites').doc(normalizedEmail));
    }
    if (companyUpdates.isNotEmpty) {
      batch.update(companyRef, companyUpdates);
    }
    batch.set(_firestore.collection('users').doc(trimmedUserId), {
      'companyIds': FieldValue.arrayRemove([trimmedCompanyId]),
    }, SetOptions(merge: true));
    batch.delete(companyRef.collection('members').doc(trimmedUserId));
    await batch.commit();
  }

  Future<void> requestCompanyDeletion({
    required String companyId,
    required String userId,
  }) async {
    final trimmedCompanyId = companyId.trim();
    final trimmedUserId = userId.trim();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('No active company selected.');
    }
    if (trimmedUserId.isEmpty) {
      throw StateError('User is missing.');
    }

    final companyRef = _firestore.collection('companies').doc(trimmedCompanyId);
    final snapshot = await companyRef.get();
    if (!snapshot.exists) {
      throw StateError('Company not found.');
    }
    final data = snapshot.data() ?? const <String, dynamic>{};
    final ownerIds =
        (data['ownerIds'] as List?)?.whereType<String>().toList() ?? <String>[];
    if (!ownerIds.contains(trimmedUserId)) {
      throw StateError('Only owners can delete a company.');
    }

    await companyRef.set({
      'status': 'pending_delete',
      'deletedBy': trimmedUserId,
      'deletedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    // TODO: Implement backend cleanup (Cloud Function) to delete subcollections:
    // products, inventory, orders, notes, suppliers, staff, history, counters.
    // TODO: Enforce owner-only delete in Firestore rules for companies/{companyId}.
  }

  Stream<List<CompanyInviteModel>> watchInvitesForEmail(String email) {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) {
      return Stream.value(const <CompanyInviteModel>[]);
    }
    return _firestore
        .collectionGroup('invites')
        .where('email', isEqualTo: normalized)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => CompanyInviteModel.fromFirestore(doc))
              .toList();
        });
  }

  Future<void> acceptInvite({
    required String companyId,
    required String email,
    required String userId,
  }) async {
    final trimmedCompanyId = companyId.trim();
    final trimmedUserId = userId.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (trimmedCompanyId.isEmpty || trimmedUserId.isEmpty) {
      throw StateError('Invite is missing company or user info.');
    }
    if (normalizedEmail.isEmpty) {
      throw StateError('Invite email is missing.');
    }
    final inviteRef = _firestore
        .collection('companies')
        .doc(trimmedCompanyId)
        .collection('invites')
        .doc(normalizedEmail);
    final batch = _firestore.batch();
    batch.set(_firestore.collection('users').doc(trimmedUserId), {
      'companyIds': FieldValue.arrayUnion([trimmedCompanyId]),
    }, SetOptions(merge: true));
    batch.set(inviteRef, {
      'status': 'accepted',
      'acceptedBy': trimmedUserId,
      'acceptedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await batch.commit();
    // TODO: Add accepted partner to ownerIds via privileged function.
  }

  Future<void> declineInvite({
    required String companyId,
    required String email,
    required String userId,
  }) async {
    final trimmedCompanyId = companyId.trim();
    final normalizedEmail = email.trim().toLowerCase();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('Invite is missing company info.');
    }
    if (normalizedEmail.isEmpty) {
      throw StateError('Invite email is missing.');
    }
    final inviteRef = _firestore
        .collection('companies')
        .doc(trimmedCompanyId)
        .collection('invites')
        .doc(normalizedEmail);
    await inviteRef.set({
      'status': 'declined',
      'declinedBy': userId.trim(),
      'declinedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    // TODO: Remove partnerEmails once invite decline flow is enforced server-side.
  }

  Future<void> seedCompanyData({required String companyId}) async {
    final trimmedCompanyId = companyId.trim();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('No active company selected.');
    }

    final companyRef = _firestore.collection('companies').doc(trimmedCompanyId);
    final productsRef = companyRef.collection('products');
    final existing = await productsRef.limit(1).get();
    if (existing.docs.isNotEmpty) {
      return;
    }

    final batch = _firestore.batch();
    final timestamp = FieldValue.serverTimestamp();

    final supplierRef = companyRef.collection('suppliers').doc();
    batch.set(supplierRef, {
      'companyId': trimmedCompanyId,
      'name': 'Default Supplier',
      'email': 'supplier@example.com',
      'phone': '',
      'createdAt': timestamp,
    });

    final productRef = productsRef.doc();
    batch.set(productRef, {
      'companyId': trimmedCompanyId,
      'name': 'House Lager',
      'category': 'Beer',
      'supplierId': supplierRef.id,
      'supplier': 'Default Supplier',
      'threshold': 5,
      'createdAt': timestamp,
    });

    final inventoryRef = companyRef.collection('inventory').doc(productRef.id);
    batch.set(inventoryRef, {
      'companyId': trimmedCompanyId,
      'productId': productRef.id,
      'barQty': 10,
      'warehouseQty': 24,
      'thresholdBar': 4,
      'thresholdWarehouse': 6,
      'updatedAt': timestamp,
    });

    await batch.commit();
  }

  Future<Map<String, dynamic>> exportCompanyBackup({
    required String companyId,
  }) async {
    final trimmedCompanyId = companyId.trim();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('No active company selected.');
    }
    final companyRef = _firestore.collection('companies').doc(trimmedCompanyId);
    final companySnap = await companyRef.get();
    if (!companySnap.exists) {
      throw StateError('Company not found.');
    }

    final collections = <String, List<Map<String, dynamic>>>{};
    for (final collectionName in _backupCollections) {
      final snapshot = await companyRef.collection(collectionName).get();
      collections[collectionName] = snapshot.docs.map((doc) {
        return {'id': doc.id, 'data': _encodeBackupValue(doc.data())};
      }).toList();
    }

    return {
      'schemaVersion': 1,
      'companyId': trimmedCompanyId,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'company': _encodeBackupValue(
        companySnap.data() ?? const <String, dynamic>{},
      ),
      'collections': collections,
    };
  }

  Future<void> restoreCompanyBackup({
    required String companyId,
    required Map<String, dynamic> backup,
  }) async {
    final trimmedCompanyId = companyId.trim();
    if (trimmedCompanyId.isEmpty) {
      throw StateError('No active company selected.');
    }
    final backupCompanyId = (backup['companyId'] as String?)?.trim();
    if (backupCompanyId == null || backupCompanyId.isEmpty) {
      throw StateError('Backup is missing companyId.');
    }
    if (backupCompanyId != trimmedCompanyId) {
      throw StateError(
        'Backup companyId ($backupCompanyId) does not match active company ($trimmedCompanyId).',
      );
    }

    final companyRef = _firestore.collection('companies').doc(trimmedCompanyId);
    final collectionsRaw = backup['collections'];
    if (collectionsRaw is! Map) {
      throw StateError('Backup is missing collections payload.');
    }
    final collections = collectionsRaw.cast<String, dynamic>();

    final operations = <_BatchOperation>[];
    for (final collectionName in _backupCollections) {
      final colRef = companyRef.collection(collectionName);
      final existing = await colRef.get();
      for (final doc in existing.docs) {
        operations.add(
          _BatchOperation(
            type: _BatchOperationType.delete,
            reference: colRef.doc(doc.id),
          ),
        );
      }
    }

    final companyDataRaw = backup['company'];
    final decodedCompanyData = companyDataRaw is Map
        ? _decodeBackupValue(companyDataRaw.cast<String, dynamic>())
        : const <String, dynamic>{};
    operations.add(
      _BatchOperation(
        type: _BatchOperationType.setMerge,
        reference: companyRef,
        data: {
          ...(decodedCompanyData as Map<String, dynamic>),
          'updatedAt': FieldValue.serverTimestamp(),
        },
      ),
    );

    for (final collectionName in _backupCollections) {
      final rawEntries = collections[collectionName];
      if (rawEntries is! List) continue;
      final colRef = companyRef.collection(collectionName);
      for (final rawEntry in rawEntries) {
        if (rawEntry is! Map) continue;
        final entry = rawEntry.cast<String, dynamic>();
        final id = (entry['id'] as String?)?.trim();
        final rawData = entry['data'];
        if (id == null || id.isEmpty || rawData is! Map) continue;
        final decodedData = _decodeBackupValue(rawData.cast<String, dynamic>());
        operations.add(
          _BatchOperation(
            type: _BatchOperationType.set,
            reference: colRef.doc(id),
            data: decodedData as Map<String, dynamic>,
          ),
        );
      }
    }

    await _commitOperations(operations);
  }

  String _generateCompanyCode() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final randomPart = now.toRadixString(36).toUpperCase();
    return randomPart.substring(randomPart.length - 6).padLeft(6, '0');
  }

  // TODO: Add company deletion workflow when backend support is ready.

  dynamic _encodeBackupValue(dynamic value) {
    if (value is Timestamp) {
      return {'__ts': value.millisecondsSinceEpoch};
    }
    if (value is DateTime) {
      return {'__ts': value.millisecondsSinceEpoch};
    }
    if (value is Map) {
      final result = <String, dynamic>{};
      for (final entry in value.entries) {
        final key = entry.key.toString();
        result[key] = _encodeBackupValue(entry.value);
      }
      return result;
    }
    if (value is List) {
      return value.map(_encodeBackupValue).toList();
    }
    return value;
  }

  dynamic _decodeBackupValue(dynamic value) {
    if (value is Map) {
      final map = value.cast<String, dynamic>();
      if (map.length == 1 && map.containsKey('__ts')) {
        final timestamp = map['__ts'];
        if (timestamp is int) {
          return Timestamp.fromMillisecondsSinceEpoch(timestamp);
        }
        if (timestamp is num) {
          return Timestamp.fromMillisecondsSinceEpoch(timestamp.toInt());
        }
      }
      final result = <String, dynamic>{};
      for (final entry in map.entries) {
        result[entry.key] = _decodeBackupValue(entry.value);
      }
      return result;
    }
    if (value is List) {
      return value.map(_decodeBackupValue).toList();
    }
    return value;
  }

  Future<void> _commitOperations(List<_BatchOperation> operations) async {
    if (operations.isEmpty) return;
    var index = 0;
    while (index < operations.length) {
      final batch = _firestore.batch();
      final end = (index + _maxBatchWrites) > operations.length
          ? operations.length
          : index + _maxBatchWrites;
      for (var i = index; i < end; i++) {
        final operation = operations[i];
        switch (operation.type) {
          case _BatchOperationType.set:
            batch.set(
              operation.reference,
              operation.data ?? const <String, dynamic>{},
            );
            break;
          case _BatchOperationType.setMerge:
            batch.set(
              operation.reference,
              operation.data ?? const <String, dynamic>{},
              SetOptions(merge: true),
            );
            break;
          case _BatchOperationType.delete:
            batch.delete(operation.reference);
            break;
        }
      }
      await batch.commit();
      index = end;
    }
  }
}

enum _BatchOperationType { set, setMerge, delete }

class _BatchOperation {
  const _BatchOperation({
    required this.type,
    required this.reference,
    this.data,
  });

  final _BatchOperationType type;
  final DocumentReference<Map<String, dynamic>> reference;
  final Map<String, dynamic>? data;
}

class CompanyCreateResult {
  const CompanyCreateResult({
    required this.companyId,
    required this.staffPinCreated,
  });

  final String companyId;
  final bool staffPinCreated;
}
