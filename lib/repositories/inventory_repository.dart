import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import '../services/services.dart';

class InventoryRepository {
  InventoryRepository(this._firebaseService);

  final FirebaseService _firebaseService;
  static const int _historyStreamLimit = 400;
  static const num _criticalRatio = 0.4;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  InventoryException _mapFirebaseException(
    FirebaseException exception, {
    String? fallbackMessage,
  }) {
    switch (exception.code) {
      case 'permission-denied':
        return const InventoryPermissionDenied();
      case 'not-found':
        return const InventoryNotFound();
      case 'unavailable':
      case 'deadline-exceeded':
        return const InventoryNetworkError();
      case 'invalid-argument':
      case 'failed-precondition':
        return InventoryValidationError(
          fallbackMessage ?? 'Inventory update failed validation.',
        );
      default:
        return InventoryUnknownError(
          fallbackMessage ?? 'Inventory update failed. Please try again.',
        );
    }
  }

  CollectionReference<Map<String, dynamic>> _historyCollection(
    String companyId,
  ) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventoryHistory');
  }

  String _deriveStatus({
    required num quantity,
    required num threshold,
    required num onOrderQty,
  }) {
    final safeQty = quantity < 0 ? 0 : quantity;
    final safeThreshold = threshold < 0 ? 0 : threshold;
    final safeOnOrder = onOrderQty < 0 ? 0 : onOrderQty;
    if (safeThreshold > 0) {
      final criticalThreshold = safeThreshold * _criticalRatio;
      if (safeQty <= criticalThreshold) {
        return 'critical';
      }
      if (safeQty <= safeThreshold) {
        return 'low';
      }
      if (safeOnOrder > 0) {
        return 'ordered';
      }
      return 'ok';
    }
    if (safeQty <= 0) {
      return safeOnOrder > 0 ? 'ordered' : 'critical';
    }
    return safeOnOrder > 0 ? 'ordered' : 'ok';
  }

  int _statusPriority(String status) {
    switch (status) {
      case 'critical':
        return 0;
      case 'low':
        return 1;
      case 'ordered':
        return 2;
      case 'ok':
      default:
        return 3;
    }
  }

  String _overallStatus(String barStatus, String warehouseStatus) {
    return _statusPriority(barStatus) <= _statusPriority(warehouseStatus)
        ? barStatus
        : warehouseStatus;
  }

  Map<String, dynamic> _derivedInventoryFields({
    required num barQty,
    required num warehouseQty,
    required num onOrderQty,
    required num thresholdBar,
    required num thresholdWarehouse,
  }) {
    final safeBarQty = barQty < 0 ? 0 : barQty;
    final safeWarehouseQty = warehouseQty < 0 ? 0 : warehouseQty;
    final safeOnOrder = onOrderQty < 0 ? 0 : onOrderQty;
    final safeThresholdBar = thresholdBar < 0 ? 0 : thresholdBar;
    final safeThresholdWarehouse = thresholdWarehouse < 0
        ? 0
        : thresholdWarehouse;
    final barLow = safeThresholdBar > 0 && safeBarQty < safeThresholdBar;
    final warehouseLow =
        safeThresholdWarehouse > 0 && safeWarehouseQty < safeThresholdWarehouse;
    final barStatus = _deriveStatus(
      quantity: safeBarQty,
      threshold: safeThresholdBar,
      onOrderQty: safeOnOrder,
    );
    final warehouseStatus = _deriveStatus(
      quantity: safeWarehouseQty,
      threshold: safeThresholdWarehouse,
      onOrderQty: safeOnOrder,
    );
    return <String, dynamic>{
      'barLow': barLow,
      'warehouseLow': warehouseLow,
      'barStockStatus': barStatus,
      'warehouseStockStatus': warehouseStatus,
      'stockStatus': _overallStatus(barStatus, warehouseStatus),
      'lowThresholdBar': safeThresholdBar,
      'criticalThresholdBar': safeThresholdBar * _criticalRatio,
      'lowThresholdWarehouse': safeThresholdWarehouse,
      'criticalThresholdWarehouse': safeThresholdWarehouse * _criticalRatio,
    };
  }

  Stream<List<ProductModel>> watchProducts(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <ProductModel>[]);
    }
    final snapshots = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('products')
        .orderBy('category')
        .orderBy('name')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(
                (doc) => ProductModel.fromFirestore(doc, companyId: companyId),
              )
              .toList();
        });
    return (() async* {
      yield const <ProductModel>[];
      yield* snapshots;
    })();
  }

  Stream<Map<String, InventoryModel>> watchInventory(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <String, InventoryModel>{});
    }
    final snapshots = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .snapshots()
        .map((snapshot) {
          final map = <String, InventoryModel>{};
          for (final doc in snapshot.docs) {
            map[doc.id] = InventoryModel.fromFirestore(
              doc,
              companyId: companyId,
            );
          }
          return map;
        });
    return (() async* {
      yield const <String, InventoryModel>{};
      yield* snapshots;
    })();
  }

  Stream<List<InventoryModel>> watchInventoryByStatus({
    required String companyId,
    required bool forBar,
    bool includeOrdered = false,
  }) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <InventoryModel>[]);
    }
    final field = forBar ? 'barStockStatus' : 'warehouseStockStatus';
    final statuses = <String>[
      'critical',
      'low',
      if (includeOrdered) 'ordered',
    ];
    final snapshots = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .where(field, whereIn: statuses)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(
                (doc) => InventoryModel.fromFirestore(doc, companyId: companyId),
              )
              .toList();
        });
    return (() async* {
      yield const <InventoryModel>[];
      yield* snapshots;
    })();
  }

  Stream<List<InventoryModel>> watchInventoryMarked({
    required String companyId,
    required bool forBar,
  }) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <InventoryModel>[]);
    }
    final field = forBar ? 'barUiLevel' : 'warehouseUiLevel';
    final snapshots = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .where(field, isGreaterThan: 0)
        .orderBy(field, descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(
                (doc) => InventoryModel.fromFirestore(doc, companyId: companyId),
              )
              .toList();
        });
    return (() async* {
      yield const <InventoryModel>[];
      yield* snapshots;
    })();
  }

  Future<List<ProductModel>> fetchProductsByIds({
    required String companyId,
    required List<String> productIds,
  }) async {
    if (companyId.trim().isEmpty || productIds.isEmpty) {
      return const <ProductModel>[];
    }
    final normalizedIds = productIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (normalizedIds.isEmpty) {
      return const <ProductModel>[];
    }
    final products = <ProductModel>[];
    for (var i = 0; i < normalizedIds.length; i += 10) {
      final end = (i + 10) > normalizedIds.length ? normalizedIds.length : i + 10;
      final chunk = normalizedIds.sublist(i, end);
      final snapshot = await _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      for (final doc in snapshot.docs) {
        products.add(ProductModel.fromFirestore(doc, companyId: companyId));
      }
    }
    return products;
  }

  Stream<List<Map<String, dynamic>>> watchInventoryHistory(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <Map<String, dynamic>>[]);
    }
    return _historyCollection(companyId)
        .orderBy('createdAt', descending: true)
        .limit(_historyStreamLimit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return {'id': doc.id, ...doc.data()};
          }).toList();
        });
  }

  String newProductId(String companyId) {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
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
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (product.id.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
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

    final thresholdBar = inventory.thresholdBar ?? product.threshold ?? 0;
    final thresholdWarehouse =
        inventory.thresholdWarehouse ?? product.threshold ?? 0;
    final onOrderQty = inventory.onOrderQty ?? 0;
    final derived = _derivedInventoryFields(
      barQty: inventory.barQty,
      warehouseQty: inventory.warehouseQty,
      onOrderQty: onOrderQty,
      thresholdBar: thresholdBar,
      thresholdWarehouse: thresholdWarehouse,
    );
    final inventoryData = <String, dynamic>{
      ...inventory
          .copyWith(
            onOrderQty: onOrderQty,
            thresholdBar: thresholdBar,
            thresholdWarehouse: thresholdWarehouse,
          )
          .toJson(),
      ...derived,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final productData = <String, dynamic>{
      ...product.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (isEditing) {
      batch.update(productDoc, productData);
      batch.update(inventoryDoc, inventoryData);
    } else {
      batch.set(productDoc, productData);
      batch.set(inventoryDoc, inventoryData);
    }

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw _mapFirebaseException(
        e,
        fallbackMessage: 'Failed to save product.',
      );
    } catch (_) {
      throw InventoryUnknownError('Failed to save product.');
    }
  }

  Future<void> transferWarehouseToBar({
    required String companyId,
    required String productId,
    required num quantity,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    if (quantity <= 0) {
      throw InventoryValidationError('Enter a positive restock amount.');
    }
    final inventoryDoc = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);

    try {
      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(inventoryDoc);
        final data = snapshot.data();
        final currentBar = (data?['barQty'] as num?) ?? 0;
        final currentWarehouse = (data?['warehouseQty'] as num?) ?? 0;
        final nextBar = currentBar + quantity;
        final nextWarehouse = currentWarehouse - quantity;

        final productDoc = _firestore
            .collection('companies')
            .doc(companyId)
            .collection('products')
            .doc(productId);
        final productSnap = await transaction.get(productDoc);
        final productData = productSnap.data();
        final baseThreshold = (productData?['threshold'] as num?) ?? 0;
        final thresholdBar = (data?['thresholdBar'] as num?) ?? baseThreshold;
        final thresholdWarehouse =
            (data?['thresholdWarehouse'] as num?) ?? baseThreshold;
        final onOrderQty = (data?['onOrderQty'] as num?) ?? 0;
        final derived = _derivedInventoryFields(
          barQty: nextBar,
          warehouseQty: nextWarehouse,
          onOrderQty: onOrderQty,
          thresholdBar: thresholdBar,
          thresholdWarehouse: thresholdWarehouse,
        );

        if (quantity > currentWarehouse) {
          throw InventoryInsufficientStock(
            available: currentWarehouse,
            requested: quantity,
          );
        }

        transaction.update(inventoryDoc, {
          'barQty': nextBar,
          'warehouseQty': nextWarehouse,
          ...derived,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on InventoryException {
      rethrow;
    } on FirebaseException catch (e) {
      throw _mapFirebaseException(
        e,
        fallbackMessage: 'Failed to restock inventory.',
      );
    } catch (_) {
      throw InventoryUnknownError('Failed to restock inventory.');
    }
  }

  Future<void> logInventoryHistory({
    required String companyId,
    required String productId,
    required String action,
    num? barDelta,
    num? warehouseDelta,
    num? onOrderDelta,
    String? reason,
    Map<String, dynamic>? meta,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    final entry = <String, dynamic>{
      'companyId': companyId,
      'productId': productId,
      'action': action,
      'actorId': FirebaseAuth.instance.currentUser?.uid,
      'actorEmail': FirebaseAuth.instance.currentUser?.email,
      'actorName': FirebaseAuth.instance.currentUser?.displayName,
      'createdAt': FieldValue.serverTimestamp(),
      if (barDelta != null) 'barDelta': barDelta,
      if (warehouseDelta != null) 'warehouseDelta': warehouseDelta,
      if (onOrderDelta != null) 'onOrderDelta': onOrderDelta,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      if (meta != null && meta.isNotEmpty) 'meta': meta,
    };
    try {
      await _historyCollection(companyId).add(entry);
    } on FirebaseException catch (e) {
      throw _mapFirebaseException(
        e,
        fallbackMessage: 'Failed to log inventory history.',
      );
    } catch (_) {
      throw InventoryUnknownError('Failed to log inventory history.');
    }
  }

  Future<void> applyWarehouseDeltaTransaction({
    required Transaction transaction,
    required String companyId,
    required String productId,
    required num delta,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    if (delta == 0) return;

    final invRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);
    final invSnap = await transaction.get(invRef);
    final invData = invSnap.data();
    final currentWarehouse = (invData?['warehouseQty'] as num?) ?? 0;
    final currentBar = (invData?['barQty'] as num?) ?? 0;
    final nextWarehouseRaw = currentWarehouse + delta;
    final nextWarehouse = nextWarehouseRaw < 0 ? 0 : nextWarehouseRaw;
    final onOrderQty = (invData?['onOrderQty'] as num?) ?? 0;
    final barUiLevel = invData?['barUiLevel'] as num?;
    final warehouseUiLevel = invData?['warehouseUiLevel'] as num?;

    final productRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('products')
        .doc(productId);
    final productSnap = await transaction.get(productRef);
    final productData = productSnap.data();
    final baseThreshold = (productData?['threshold'] as num?) ?? 0;
    final thresholdBar = (invData?['thresholdBar'] as num?) ?? baseThreshold;
    final thresholdWarehouse =
        (invData?['thresholdWarehouse'] as num?) ?? baseThreshold;
    final derived = _derivedInventoryFields(
      barQty: currentBar,
      warehouseQty: nextWarehouse,
      onOrderQty: onOrderQty,
      thresholdBar: thresholdBar,
      thresholdWarehouse: thresholdWarehouse,
    );

    if (invSnap.exists) {
      transaction.update(invRef, {
        'companyId': companyId,
        'productId': productId,
        'warehouseQty': nextWarehouse,
        ...derived,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      transaction.set(invRef, {
        'companyId': companyId,
        'productId': productId,
        'warehouseQty': nextWarehouse,
        'barQty': currentBar,
        'onOrderQty': onOrderQty,
        'thresholdBar': thresholdBar > 0 ? thresholdBar : null,
        'thresholdWarehouse': thresholdWarehouse > 0
            ? thresholdWarehouse
            : null,
        if (barUiLevel != null) 'barUiLevel': barUiLevel,
        if (warehouseUiLevel != null) 'warehouseUiLevel': warehouseUiLevel,
        ...derived,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> applyWarehouseDeltasTransaction({
    required Transaction transaction,
    required String companyId,
    required Map<String, num> deltas,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (deltas.isEmpty) return;

    final normalizedDeltas = <String, num>{};
    for (final entry in deltas.entries) {
      final productId = entry.key.trim();
      if (productId.isEmpty || entry.value == 0) continue;
      normalizedDeltas[productId] = (normalizedDeltas[productId] ?? 0) + entry.value;
    }
    if (normalizedDeltas.isEmpty) return;

    final invRefByProduct = <String, DocumentReference<Map<String, dynamic>>>{};
    final invSnapByProduct = <String, DocumentSnapshot<Map<String, dynamic>>>{};
    final productSnapByProduct = <String, DocumentSnapshot<Map<String, dynamic>>>{};

    for (final productId in normalizedDeltas.keys) {
      final invRef = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('inventory')
          .doc(productId);
      final productRef = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId);
      invRefByProduct[productId] = invRef;
      invSnapByProduct[productId] = await transaction.get(invRef);
      productSnapByProduct[productId] = await transaction.get(productRef);
    }

    for (final entry in normalizedDeltas.entries) {
      final productId = entry.key;
      final delta = entry.value;
      final invRef = invRefByProduct[productId]!;
      final invSnap = invSnapByProduct[productId]!;
      final invData = invSnap.data();
      final productData = productSnapByProduct[productId]?.data();
      final currentWarehouse = (invData?['warehouseQty'] as num?) ?? 0;
      final currentBar = (invData?['barQty'] as num?) ?? 0;
      final nextWarehouseRaw = currentWarehouse + delta;
      final nextWarehouse = nextWarehouseRaw < 0 ? 0 : nextWarehouseRaw;
      final onOrderQty = (invData?['onOrderQty'] as num?) ?? 0;
      final barUiLevel = invData?['barUiLevel'] as num?;
      final warehouseUiLevel = invData?['warehouseUiLevel'] as num?;
      final baseThreshold = (productData?['threshold'] as num?) ?? 0;
      final thresholdBar = (invData?['thresholdBar'] as num?) ?? baseThreshold;
      final thresholdWarehouse =
          (invData?['thresholdWarehouse'] as num?) ?? baseThreshold;
      final derived = _derivedInventoryFields(
        barQty: currentBar,
        warehouseQty: nextWarehouse,
        onOrderQty: onOrderQty,
        thresholdBar: thresholdBar,
        thresholdWarehouse: thresholdWarehouse,
      );
      final payload = <String, dynamic>{
        'companyId': companyId,
        'productId': productId,
        'warehouseQty': nextWarehouse,
        'barQty': currentBar,
        'onOrderQty': onOrderQty,
        'thresholdBar': thresholdBar > 0 ? thresholdBar : null,
        'thresholdWarehouse': thresholdWarehouse > 0 ? thresholdWarehouse : null,
        if (barUiLevel != null) 'barUiLevel': barUiLevel,
        if (warehouseUiLevel != null) 'warehouseUiLevel': warehouseUiLevel,
        ...derived,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (invSnap.exists) {
        transaction.update(invRef, payload);
      } else {
        transaction.set(invRef, payload);
      }
    }
  }

  Future<void> applyOnOrderDeltasTransaction({
    required Transaction transaction,
    required String companyId,
    required Map<String, num> deltas,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (deltas.isEmpty) return;

    final normalizedDeltas = <String, num>{};
    for (final entry in deltas.entries) {
      final productId = entry.key.trim();
      if (productId.isEmpty || entry.value == 0) continue;
      normalizedDeltas[productId] = (normalizedDeltas[productId] ?? 0) + entry.value;
    }
    if (normalizedDeltas.isEmpty) return;

    final invRefByProduct = <String, DocumentReference<Map<String, dynamic>>>{};
    final invSnapByProduct = <String, DocumentSnapshot<Map<String, dynamic>>>{};
    final productSnapByProduct = <String, DocumentSnapshot<Map<String, dynamic>>>{};

    for (final productId in normalizedDeltas.keys) {
      final invRef = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('inventory')
          .doc(productId);
      final productRef = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId);
      invRefByProduct[productId] = invRef;
      invSnapByProduct[productId] = await transaction.get(invRef);
      productSnapByProduct[productId] = await transaction.get(productRef);
    }

    for (final entry in normalizedDeltas.entries) {
      final productId = entry.key;
      final delta = entry.value;
      final invRef = invRefByProduct[productId]!;
      final invSnap = invSnapByProduct[productId]!;
      final invData = invSnap.data();
      final productData = productSnapByProduct[productId]?.data();
      final barQty = (invData?['barQty'] as num?) ?? 0;
      final warehouseQty = (invData?['warehouseQty'] as num?) ?? 0;
      final currentOnOrder = (invData?['onOrderQty'] as num?) ?? 0;
      final nextOnOrderRaw = currentOnOrder + delta;
      final nextOnOrder = nextOnOrderRaw < 0 ? 0 : nextOnOrderRaw;
      final barUiLevel = invData?['barUiLevel'] as num?;
      final warehouseUiLevel = invData?['warehouseUiLevel'] as num?;
      final baseThreshold = (productData?['threshold'] as num?) ?? 0;
      final thresholdBar = (invData?['thresholdBar'] as num?) ?? baseThreshold;
      final thresholdWarehouse =
          (invData?['thresholdWarehouse'] as num?) ?? baseThreshold;
      final derived = _derivedInventoryFields(
        barQty: barQty,
        warehouseQty: warehouseQty,
        onOrderQty: nextOnOrder,
        thresholdBar: thresholdBar,
        thresholdWarehouse: thresholdWarehouse,
      );
      final payload = <String, dynamic>{
        'companyId': companyId,
        'productId': productId,
        'barQty': barQty,
        'warehouseQty': warehouseQty,
        'onOrderQty': nextOnOrder,
        'thresholdBar': thresholdBar > 0 ? thresholdBar : null,
        'thresholdWarehouse': thresholdWarehouse > 0 ? thresholdWarehouse : null,
        if (barUiLevel != null) 'barUiLevel': barUiLevel,
        if (warehouseUiLevel != null) 'warehouseUiLevel': warehouseUiLevel,
        ...derived,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (invSnap.exists) {
        transaction.update(invRef, payload);
      } else {
        transaction.set(invRef, payload);
      }
    }
  }

  Future<void> incrementOnOrder({
    required String companyId,
    required String productId,
    required num quantity,
  }) {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    if (quantity <= 0) return Future.value();
    final doc = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);
    return _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(doc);
      final data = snap.data();
      final productRef = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId);
      final productSnap = await transaction.get(productRef);
      final productData = productSnap.data();
      final baseThreshold = (productData?['threshold'] as num?) ?? 0;
      final barQty = (data?['barQty'] as num?) ?? 0;
      final warehouseQty = (data?['warehouseQty'] as num?) ?? 0;
      final thresholdBar = (data?['thresholdBar'] as num?) ?? baseThreshold;
      final thresholdWarehouse =
          (data?['thresholdWarehouse'] as num?) ?? baseThreshold;
      final current = (data?['onOrderQty'] as num?) ?? 0;
      final nextOnOrder = current + quantity;
      final derived = _derivedInventoryFields(
        barQty: barQty,
        warehouseQty: warehouseQty,
        onOrderQty: nextOnOrder,
        thresholdBar: thresholdBar,
        thresholdWarehouse: thresholdWarehouse,
      );
      final payload = <String, dynamic>{
        'companyId': companyId,
        'productId': productId,
        'barQty': barQty,
        'warehouseQty': warehouseQty,
        'onOrderQty': nextOnOrder,
        'thresholdBar': thresholdBar > 0 ? thresholdBar : null,
        'thresholdWarehouse': thresholdWarehouse > 0 ? thresholdWarehouse : null,
        ...derived,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (snap.exists) {
        transaction.update(doc, payload);
      } else {
        transaction.set(doc, payload);
      }
    });
  }

  Future<void> decrementOnOrder({
    required String companyId,
    required String productId,
    required num quantity,
  }) {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    if (quantity <= 0) return Future.value();
    final doc = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);
    return _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(doc);
      if (!snap.exists) return;
      final data = snap.data();
      final productRef = _firestore
          .collection('companies')
          .doc(companyId)
          .collection('products')
          .doc(productId);
      final productSnap = await transaction.get(productRef);
      final productData = productSnap.data();
      final baseThreshold = (productData?['threshold'] as num?) ?? 0;
      final barQty = (data?['barQty'] as num?) ?? 0;
      final warehouseQty = (data?['warehouseQty'] as num?) ?? 0;
      final thresholdBar = (data?['thresholdBar'] as num?) ?? baseThreshold;
      final thresholdWarehouse =
          (data?['thresholdWarehouse'] as num?) ?? baseThreshold;
      final current = (data?['onOrderQty'] as num?) ?? 0;
      final next = (current - quantity).clamp(0, double.infinity);
      final derived = _derivedInventoryFields(
        barQty: barQty,
        warehouseQty: warehouseQty,
        onOrderQty: next,
        thresholdBar: thresholdBar,
        thresholdWarehouse: thresholdWarehouse,
      );
      transaction.update(doc, {
        'onOrderQty': next,
        ...derived,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> setVisualLevel({
    required String companyId,
    required String productId,
    required bool forBar,
    required num level,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    if (level < 0) {
      throw InventoryValidationError('Marker level must be non-negative.');
    }
    final invRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);
    try {
      await _firestore.runTransaction((transaction) async {
        final invSnap = await transaction.get(invRef);
        final invData = invSnap.data();
        final productRef = _firestore
            .collection('companies')
            .doc(companyId)
            .collection('products')
            .doc(productId);
        final productSnap = await transaction.get(productRef);
        final productData = productSnap.data();
        final baseThreshold = (productData?['threshold'] as num?) ?? 0;
        final barQty = (invData?['barQty'] as num?) ?? 0;
        final warehouseQty = (invData?['warehouseQty'] as num?) ?? 0;
        final onOrderQty = (invData?['onOrderQty'] as num?) ?? 0;
        final thresholdBar = (invData?['thresholdBar'] as num?) ?? baseThreshold;
        final thresholdWarehouse =
            (invData?['thresholdWarehouse'] as num?) ?? baseThreshold;
        final barUiLevel = forBar ? level : (invData?['barUiLevel'] as num?);
        final warehouseUiLevel = forBar
            ? (invData?['warehouseUiLevel'] as num?)
            : level;
        final derived = _derivedInventoryFields(
          barQty: barQty,
          warehouseQty: warehouseQty,
          onOrderQty: onOrderQty,
          thresholdBar: thresholdBar,
          thresholdWarehouse: thresholdWarehouse,
        );
        final payload = <String, dynamic>{
          'companyId': companyId,
          'productId': productId,
          'barQty': barQty,
          'warehouseQty': warehouseQty,
          'onOrderQty': onOrderQty,
          'thresholdBar': thresholdBar > 0 ? thresholdBar : null,
          'thresholdWarehouse': thresholdWarehouse > 0
              ? thresholdWarehouse
              : null,
          if (barUiLevel != null) 'barUiLevel': barUiLevel,
          if (warehouseUiLevel != null) 'warehouseUiLevel': warehouseUiLevel,
          ...derived,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (invSnap.exists) {
          transaction.update(invRef, payload);
        } else {
          transaction.set(invRef, payload);
        }
      });
    } on FirebaseException catch (e) {
      throw _mapFirebaseException(
        e,
        fallbackMessage: 'Failed to save visual marker.',
      );
    } catch (_) {
      throw InventoryUnknownError('Failed to save visual marker.');
    }
  }

  Future<void> setQuantityForMode({
    required String companyId,
    required String productId,
    required bool forBar,
    required num quantity,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    if (quantity < 0) {
      throw InventoryValidationError('Quantity cannot be negative.');
    }
    final invRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);
    try {
      await _firestore.runTransaction((transaction) async {
        final invSnap = await transaction.get(invRef);
        final invData = invSnap.data();
        final productRef = _firestore
            .collection('companies')
            .doc(companyId)
            .collection('products')
            .doc(productId);
        final productSnap = await transaction.get(productRef);
        final productData = productSnap.data();
        final baseThreshold = (productData?['threshold'] as num?) ?? 0;
        final currentBar = (invData?['barQty'] as num?) ?? 0;
        final currentWarehouse = (invData?['warehouseQty'] as num?) ?? 0;
        final nextBar = forBar ? quantity : currentBar;
        final nextWarehouse = forBar ? currentWarehouse : quantity;
        final onOrderQty = (invData?['onOrderQty'] as num?) ?? 0;
        final thresholdBar = (invData?['thresholdBar'] as num?) ?? baseThreshold;
        final thresholdWarehouse =
            (invData?['thresholdWarehouse'] as num?) ?? baseThreshold;
        final barUiLevel = forBar ? null : (invData?['barUiLevel'] as num?);
        final warehouseUiLevel = forBar
            ? (invData?['warehouseUiLevel'] as num?)
            : null;
        final derived = _derivedInventoryFields(
          barQty: nextBar,
          warehouseQty: nextWarehouse,
          onOrderQty: onOrderQty,
          thresholdBar: thresholdBar,
          thresholdWarehouse: thresholdWarehouse,
        );
        final payload = <String, dynamic>{
          'companyId': companyId,
          'productId': productId,
          'barQty': nextBar,
          'warehouseQty': nextWarehouse,
          'onOrderQty': onOrderQty,
          'thresholdBar': thresholdBar > 0 ? thresholdBar : null,
          'thresholdWarehouse': thresholdWarehouse > 0
              ? thresholdWarehouse
              : null,
          ...derived,
          if (forBar)
            'barUiLevel': FieldValue.delete()
          else
            'warehouseUiLevel': FieldValue.delete(),
          if (!forBar && barUiLevel != null) 'barUiLevel': barUiLevel,
          if (forBar && warehouseUiLevel != null)
            'warehouseUiLevel': warehouseUiLevel,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (invSnap.exists) {
          transaction.update(invRef, payload);
        } else {
          transaction.set(invRef, payload);
        }
      });
    } on FirebaseException catch (e) {
      throw _mapFirebaseException(
        e,
        fallbackMessage: 'Failed to update quantity.',
      );
    } catch (_) {
      throw InventoryUnknownError('Failed to update quantity.');
    }
  }

  Future<void> deleteProduct({
    required String companyId,
    required String productId,
  }) async {
    if (companyId.trim().isEmpty) {
      throw InventoryValidationError('Select a company first.');
    }
    if (productId.trim().isEmpty) {
      throw InventoryValidationError('Product is missing.');
    }
    final productRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('products')
        .doc(productId);
    final inventoryRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('inventory')
        .doc(productId);
    final batch = _firestore.batch();
    batch.delete(productRef);
    batch.delete(inventoryRef);
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw _mapFirebaseException(
        e,
        fallbackMessage: 'Failed to delete product.',
      );
    } catch (_) {
      throw InventoryUnknownError('Failed to delete product.');
    }
  }

  // TODO: Add role-based restock rules at repository level.
}

sealed class InventoryException implements Exception {
  const InventoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class InventoryValidationError extends InventoryException {
  const InventoryValidationError(super.message);
}

class InventoryPermissionDenied extends InventoryException {
  const InventoryPermissionDenied()
    : super('You do not have permission to update inventory.');
}

class InventoryNotFound extends InventoryException {
  const InventoryNotFound() : super('Inventory item not found.');
}

class InventoryNetworkError extends InventoryException {
  const InventoryNetworkError()
    : super('Network unavailable. Check your connection and try again.');
}

class InventoryInsufficientStock extends InventoryException {
  InventoryInsufficientStock({required this.available, required this.requested})
    : super('Insufficient stock. Available: $available.');

  final num available;
  final num requested;
}

class InventoryUnknownError extends InventoryException {
  const InventoryUnknownError(super.message);
}
