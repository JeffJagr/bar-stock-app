import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class SuppliersRepository {
  SuppliersRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;
  String _normalizeName(String value) => value.trim().toLowerCase();

  String _normalizeEmail(String? value) =>
      (value ?? '').trim().toLowerCase();

  String _normalizePhone(String? value) {
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return '';
    return raw.replaceAll(RegExp(r'[^0-9]'), '');
  }

  Stream<List<SupplierModel>> watchSuppliers(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <SupplierModel>[]);
    }
    final snapshots = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('suppliers')
        .orderBy('name')
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => SupplierModel.fromFirestore(doc, companyId: companyId))
            .toList();
      },
    );
    return (() async* {
      yield const <SupplierModel>[];
      yield* snapshots;
    })();
  }

  Future<void> saveSupplier({
    required String companyId,
    required SupplierModel supplier,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final data = supplier.toJson();
    final nameLower = _normalizeName(supplier.name);
    final emailLower = _normalizeEmail(supplier.email);
    final phoneNormalized = _normalizePhone(supplier.phone);
    data['nameLower'] = nameLower;
    data['emailLower'] = emailLower.isEmpty ? null : emailLower;
    data['phoneNormalized'] = phoneNormalized.isEmpty ? null : phoneNormalized;

    final suppliersRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('suppliers');
    final doc =
        supplier.id.isEmpty ? suppliersRef.doc() : suppliersRef.doc(supplier.id);
    await doc.set(data, SetOptions(merge: true));
  }

  Future<String?> findDuplicateSupplier({
    required String companyId,
    required SupplierModel supplier,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }

    final suppliersRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('suppliers');

    final nameLower = _normalizeName(supplier.name);
    if (nameLower.isNotEmpty) {
      final snapshot = await suppliersRef
          .where('nameLower', isEqualTo: nameLower)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty &&
          snapshot.docs.first.id != supplier.id) {
        return 'Supplier name already exists.';
      }
    }

    final emailLower = _normalizeEmail(supplier.email);
    if (emailLower.isNotEmpty) {
      final snapshot = await suppliersRef
          .where('emailLower', isEqualTo: emailLower)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty &&
          snapshot.docs.first.id != supplier.id) {
        return 'Supplier email already exists.';
      }
    }

    final phoneNormalized = _normalizePhone(supplier.phone);
    if (phoneNormalized.isNotEmpty) {
      final snapshot = await suppliersRef
          .where('phoneNormalized', isEqualTo: phoneNormalized)
          .limit(1)
          .get();
      if (snapshot.docs.isNotEmpty &&
          snapshot.docs.first.id != supplier.id) {
        return 'Supplier phone already exists.';
      }
    }

    return null;
  }

  Future<void> deleteSupplier({
    required String companyId,
    required String supplierId,
  }) {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('suppliers')
        .doc(supplierId)
        .delete();
  }
  // TODO: Backfill nameLower/emailLower/phoneNormalized on existing suppliers.
}
