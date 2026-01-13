import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../services/services.dart';

class InventoryRepository {
  InventoryRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Stream<List<ProductModel>> watchProducts(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('products')
        .orderBy('category')
        .orderBy('name')
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => ProductModel.fromFirestore(doc, companyId: companyId))
            .toList();
      },
    );
  }

  Stream<Map<String, InventoryModel>> watchInventory(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .snapshots()
        .map(
      (snapshot) {
        final map = <String, InventoryModel>{};
        for (final doc in snapshot.docs) {
          map[doc.id] = InventoryModel.fromFirestore(
            doc,
            companyId: companyId,
          );
        }
        return map;
      },
    );
  }

  String newProductId(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('products')
        .doc()
        .id;
  }

  Future<void> saveProduct({
    required String companyId,
    required ProductModel product,
    required InventoryModel inventory,
    required bool isEditing,
  }) async {
    final firestore = _firestore;
    final batch = firestore.batch();

    final productDoc = firestore
        .collection('companies')
        .doc(companyId)
        .collection('products')
        .doc(product.id);

    final inventoryDoc = firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(product.id);

    if (isEditing) {
      batch.update(productDoc, product.toJson());
      batch.update(inventoryDoc, inventory.toJson());
    } else {
      batch.set(productDoc, product.toJson());
      batch.set(inventoryDoc, inventory.toJson());
    }

    await batch.commit();
  }

  Future<void> transferWarehouseToBar({
    required String companyId,
    required String productId,
    required num quantity,
  }) async {
    final inventoryDoc = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(inventoryDoc);
      final data = snapshot.data();
      final currentBar = (data?['barQty'] as num?) ?? 0;
      final currentWarehouse = (data?['warehouseQty'] as num?) ?? 0;

      // TODO: Return a typed error to map to user-facing messages.
      if (quantity > currentWarehouse) {
        throw StateError('Insufficient warehouse stock.');
      }

      transaction.update(inventoryDoc, {
        'barQty': currentBar + quantity,
        'warehouseQty': currentWarehouse - quantity,
      });
    });
  }

  // TODO: Add low-stock thresholds and restock rules at repository level.
}
