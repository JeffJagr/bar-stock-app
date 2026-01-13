import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class SuppliersRepository {
  SuppliersRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Stream<List<SupplierModel>> watchSuppliers(String companyId) {
    return _firestore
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
  }

  Future<void> saveSupplier({
    required String companyId,
    required SupplierModel supplier,
  }) async {
    final suppliersRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('suppliers');
    final doc = supplier.id.isEmpty ? suppliersRef.doc() : suppliersRef.doc(supplier.id);
    await doc.set(supplier.toJson(), SetOptions(merge: true));
  }

  Future<void> deleteSupplier({
    required String companyId,
    required String supplierId,
  }) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('suppliers')
        .doc(supplierId)
        .delete();
  }

  // TODO: Add supplier-contact validation helpers.
}
