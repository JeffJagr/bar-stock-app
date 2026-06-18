import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import '../services/services.dart';
import 'inventory_repository.dart';

class OrdersRepository {
  OrdersRepository(
    this._firebaseService, {
    InventoryRepository? inventoryRepository,
  }) : _inventoryRepository =
           inventoryRepository ?? InventoryRepository(_firebaseService);

  final FirebaseService _firebaseService;
  final InventoryRepository _inventoryRepository;
  static const int _defaultOrdersStreamLimit = 50;
  static const int _maxOrdersStreamLimit = 300;
  static const int _historyStreamLimit = 300;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  CollectionReference<Map<String, dynamic>> _historyCollection(
    String companyId,
  ) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orderHistory');
  }

  String _normalizeStatus(Object? rawStatus) {
    final value = (rawStatus as String? ?? 'added').trim().toLowerCase();
    if (value == 'pending') return 'added';
    if (value == 'delivered') return 'received';
    return value;
  }

  List<OrderItemModel> _parseOrderItems(List<dynamic> rawItems) {
    return rawItems
        .map(
          (item) => OrderItemModel.fromJson(
            (item as Map?)?.cast<String, dynamic>() ?? const {},
          ),
        )
        .where((item) => item.productId.isNotEmpty)
        .toList();
  }

  Future<void> logOrderHistory({
    required String companyId,
    required String orderId,
    required String action,
    Map<String, dynamic>? meta,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    if (orderId.trim().isEmpty) {
      throw StateError('Order is missing.');
    }
    final entry = <String, dynamic>{
      'companyId': companyId,
      'orderId': orderId,
      'action': action,
      'actorId': FirebaseAuth.instance.currentUser?.uid,
      'actorEmail': FirebaseAuth.instance.currentUser?.email,
      'actorName': FirebaseAuth.instance.currentUser?.displayName,
      'createdAt': FieldValue.serverTimestamp(),
      if (meta != null) 'meta': meta,
    };
    await _historyCollection(companyId).add(entry);
  }

  Stream<List<Map<String, dynamic>>> watchOrderHistory(String companyId) {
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

  Stream<List<OrderModel>> watchOrders(String companyId, {int? limit}) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <OrderModel>[]);
    }
    final requestedLimit = limit ?? _defaultOrdersStreamLimit;
    final effectiveLimit = requestedLimit <= 0
        ? _defaultOrdersStreamLimit
        : (requestedLimit > _maxOrdersStreamLimit
              ? _maxOrdersStreamLimit
              : requestedLimit);
    final snapshots = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .limit(effectiveLimit)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => OrderModel.fromFirestore(doc, companyId: companyId))
              .toList();
        });
    return (() async* {
      yield const <OrderModel>[];
      yield* snapshots;
    })();
  }

  Stream<OrderModel?> watchOrder(String companyId, String orderId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(null);
    }
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .map((doc) {
          if (!doc.exists) return null;
          return OrderModel.fromFirestore(doc, companyId: companyId);
        });
  }

  Stream<bool> watchHasOpenOrders(String companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(false);
    }
    final snapshots = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .where('status', whereIn: const ['added', 'confirmed', 'pending'])
        .limit(1)
        .snapshots()
        .map((snapshot) => snapshot.docs.isNotEmpty);
    return (() async* {
      yield false;
      yield* snapshots;
    })();
  }

  Future<String> createOrder({
    required String companyId,
    required OrderModel order,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final companyRef = _firestore.collection('companies').doc(companyId);
    final ordersRef = companyRef.collection('orders');
    final counterRef = companyRef.collection('counters').doc('default');
    final normalizedOrder = order.copyWith(
      status: _normalizeStatus(order.status.isEmpty ? 'added' : order.status),
    );
    final actor = FirebaseAuth.instance.currentUser;
    final actorLabel = (actor?.displayName ?? actor?.email ?? '').trim();
    final orderRef = ordersRef.doc();
    final supplierId = normalizedOrder.supplierId?.trim();
    final supplierName = normalizedOrder.supplierName?.trim();
    final comment = normalizedOrder.comment?.trim();
    var assignedOrderNumber = 0;
    await _firestore.runTransaction((transaction) async {
      final counterSnap = await transaction.get(counterRef);
      final counterData = counterSnap.data();
      final nextOrderNumber =
          (counterData?['nextOrderNumber'] as num?)?.toInt() ?? 1;
      assignedOrderNumber = nextOrderNumber;
      final orderData = <String, dynamic>{
        ...normalizedOrder.copyWith(orderNumber: nextOrderNumber).toJson(),
        'createdBy': normalizedOrder.createdBy ?? actor?.uid,
        if (actorLabel.isNotEmpty) 'createdByName': actorLabel,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (supplierId == null || supplierId.isEmpty) {
        orderData.remove('supplierId');
      } else {
        orderData['supplierId'] = supplierId;
      }
      if (supplierName == null || supplierName.isEmpty) {
        orderData.remove('supplierName');
      } else {
        orderData['supplierName'] = supplierName;
      }
      if (comment == null || comment.isEmpty) {
        orderData.remove('comment');
      } else {
        orderData['comment'] = comment;
      }
      transaction.set(orderRef, orderData);
      transaction.set(counterRef, {
        'nextOrderNumber': nextOrderNumber + 1,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!counterSnap.exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    await _updateOnOrderCounts(
      companyId: companyId,
      items: normalizedOrder.items,
      increment: true,
    );
    await logOrderHistory(
      companyId: companyId,
      orderId: orderRef.id,
      action: 'created',
      meta: {
        'status': normalizedOrder.status,
        'orderNumber': assignedOrderNumber,
        'itemCount': normalizedOrder.items.length,
        if (supplierId != null && supplierId.isNotEmpty) 'supplierId': supplierId,
        if (supplierName != null && supplierName.isNotEmpty)
          'supplierName': supplierName,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      },
    );
    return orderRef.id;
  }

  Future<void> markConfirmed({
    required String companyId,
    required String orderId,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final actor = FirebaseAuth.instance.currentUser;
    final actorLabel = (actor?.displayName ?? actor?.email ?? '').trim();
    final orderRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .doc(orderId);
    await _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(orderRef);
      final data = snap.data();
      if (data == null) {
        throw StateError('Order not found.');
      }
      final status = _normalizeStatus(data['status']);
      if (status == 'confirmed') return;
      if (status != 'added') {
        throw StateError('Only added orders can be confirmed.');
      }
      transaction.update(orderRef, {
        'companyId': companyId,
        'status': 'confirmed',
        'confirmedAt': FieldValue.serverTimestamp(),
        'confirmedBy': actor?.uid,
        if (actorLabel.isNotEmpty) 'confirmedByName': actorLabel,
      });
    });
    await logOrderHistory(
      companyId: companyId,
      orderId: orderId,
      action: 'confirmed',
    );
  }

  Future<void> cancelOrder({
    required String companyId,
    required OrderModel order,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final actor = FirebaseAuth.instance.currentUser;
    final actorLabel = (actor?.displayName ?? actor?.email ?? '').trim();
    final orderRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .doc(order.id);
    final snap = await orderRef.get();
    final data = snap.data();
    if (data == null) {
      throw StateError('Order not found.');
    }
    final status = _normalizeStatus(data['status']);
    if (status == 'received') {
      throw StateError('Received orders cannot be canceled.');
    }
    if (status == 'canceled') {
      return;
    }
    await orderRef.update({
      'companyId': companyId,
      'status': 'canceled',
      'canceledAt': FieldValue.serverTimestamp(),
      'canceledBy': actor?.uid,
      if (actorLabel.isNotEmpty) 'canceledByName': actorLabel,
    });
    await _updateOnOrderCounts(
      companyId: companyId,
      items: order.items,
      increment: false,
    );
    await logOrderHistory(
      companyId: companyId,
      orderId: order.id,
      action: 'canceled',
    );
  }

  Future<void> markDelivered({
    required String companyId,
    required OrderModel order,
    List<OrderMissingItemModel> missingItems = const <OrderMissingItemModel>[],
  }) async {
    await markReceived(
      companyId: companyId,
      order: order,
      missingItems: missingItems,
    );
  }

  Future<void> markReceived({
    required String companyId,
    required OrderModel order,
    List<OrderMissingItemModel> missingItems = const <OrderMissingItemModel>[],
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    final actor = FirebaseAuth.instance.currentUser;
    final actorLabel = (actor?.displayName ?? actor?.email ?? '').trim();
    final companyRef = _firestore.collection('companies').doc(companyId);
    final orderRef = companyRef.collection('orders').doc(order.id);

    var orderedItems = <OrderItemModel>[];
    var receivedItems = <OrderItemModel>[];
    var sanitizedMissing = <OrderMissingItemModel>[];
    await _firestore.runTransaction((transaction) async {
      final orderSnap = await transaction.get(orderRef);
      final data = orderSnap.data();
      if (data == null) {
        throw StateError('Order not found.');
      }
      final status = _normalizeStatus(data['status']);
      if (status == 'received') return;
      if (status != 'confirmed') {
        throw StateError('Order must be confirmed before receiving.');
      }

      final itemsRaw = data['items'] as List<dynamic>? ?? const [];
      orderedItems = _parseOrderItems(itemsRaw);
      final orderItemById = <String, OrderItemModel>{
        for (final item in orderedItems) item.productId: item,
      };
      final missingByProduct = <String, OrderMissingItemModel>{};
      for (final missing in missingItems) {
        final productId = missing.productId.trim();
        if (productId.isEmpty || missing.missingQuantity <= 0) {
          continue;
        }
        final orderedItem = orderItemById[productId];
        if (orderedItem == null) continue;
        final safeMissing = missing.missingQuantity > orderedItem.quantity
            ? orderedItem.quantity
            : missing.missingQuantity;
        final reason = missing.reason.trim().isEmpty
            ? 'unspecified'
            : missing.reason.trim();
        missingByProduct[productId] = missing.copyWith(
          productName: orderedItem.productName,
          missingQuantity: safeMissing,
          reason: reason,
        );
      }
      sanitizedMissing = missingByProduct.values.toList();
      receivedItems = <OrderItemModel>[];
      final warehouseDeltas = <String, num>{};

      for (final orderedItem in orderedItems) {
        final productId = orderedItem.productId;
        final missingQty = missingByProduct[productId]?.missingQuantity ?? 0;
        final receivedQty = orderedItem.quantity - missingQty;
        final safeReceivedQty = receivedQty < 0 ? 0 : receivedQty;
        if (safeReceivedQty <= 0) {
          receivedItems.add(orderedItem.copyWith(quantity: 0));
          continue;
        }
        warehouseDeltas[productId] =
            (warehouseDeltas[productId] ?? 0) + safeReceivedQty;
        receivedItems.add(orderedItem.copyWith(quantity: safeReceivedQty));
      }
      if (warehouseDeltas.isNotEmpty) {
        await _inventoryRepository.applyWarehouseDeltasTransaction(
          transaction: transaction,
          companyId: companyId,
          deltas: warehouseDeltas,
        );
      }

      transaction.update(orderRef, {
        'companyId': companyId,
        'status': 'received',
        'receivedAt': FieldValue.serverTimestamp(),
        'receivedBy': actor?.uid,
        if (actorLabel.isNotEmpty) 'receivedByName': actorLabel,
        // Keep legacy fields populated for old analytics/queries.
        'deliveredAt': FieldValue.serverTimestamp(),
        'deliveredBy': actor?.uid,
        if (actorLabel.isNotEmpty) 'deliveredByName': actorLabel,
        'missingItems': sanitizedMissing.map((item) => item.toJson()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    await _updateOnOrderCounts(
      companyId: companyId,
      items: orderedItems,
      increment: false,
    );
    final historyFutures = <Future<void>>[];
    for (final item in receivedItems) {
      if (item.quantity <= 0) continue;
      historyFutures.add(
        _inventoryRepository.logInventoryHistory(
          companyId: companyId,
          productId: item.productId,
          action: 'order_received',
          reason: 'supplier_order',
          warehouseDelta: item.quantity,
          meta: {'orderId': order.id, 'productName': item.productName},
        ),
      );
    }
    for (final missing in sanitizedMissing) {
      historyFutures.add(
        _inventoryRepository.logInventoryHistory(
          companyId: companyId,
          productId: missing.productId,
          action: 'order_missing',
          reason: missing.reason,
          warehouseDelta: 0,
          meta: {
            'orderId': order.id,
            'productName': missing.productName,
            'missingQuantity': missing.missingQuantity,
          },
        ),
      );
    }
    if (historyFutures.isNotEmpty) {
      await Future.wait(historyFutures);
    }
    await logOrderHistory(
      companyId: companyId,
      orderId: order.id,
      action: 'received',
      meta: {
        'itemCount': orderedItems.length,
        'missingCount': sanitizedMissing.length,
      },
    );
  }

  Future<void> updateOrderItems({
    required String companyId,
    required String orderId,
    required List<OrderItemModel> items,
  }) async {
    if (companyId.trim().isEmpty) {
      throw StateError('No active company selected.');
    }
    if (orderId.trim().isEmpty) {
      throw StateError('Order is missing.');
    }
    if (items.isEmpty) {
      throw StateError('Order requires at least one item.');
    }
    final sanitizedItems = items
        .where((item) => item.productId.trim().isNotEmpty && item.quantity > 0)
        .map(
          (item) => OrderItemModel(
            productId: item.productId.trim(),
            productName: item.productName.trim().isEmpty
                ? 'Unknown'
                : item.productName.trim(),
            quantity: item.quantity,
            supplierId: (item.supplierId ?? '').trim().isEmpty
                ? null
                : item.supplierId!.trim(),
          ),
        )
        .toList();
    if (sanitizedItems.isEmpty) {
      throw StateError('Order requires at least one valid item.');
    }

    final orderRef = _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .doc(orderId);
    await _firestore.runTransaction((transaction) async {
      final snap = await transaction.get(orderRef);
      final data = snap.data();
      if (data == null) {
        throw StateError('Order not found.');
      }
      final status = _normalizeStatus(data['status']);
      if (status != 'confirmed' && status != 'received') {
        throw StateError('Only confirmed or received orders can be edited.');
      }

      final previousItems = _parseOrderItems(
        data['items'] as List<dynamic>? ?? const [],
      );
      final previousByProduct = <String, num>{};
      for (final item in previousItems) {
        previousByProduct[item.productId] =
            (previousByProduct[item.productId] ?? 0) + item.quantity;
      }
      final nextByProduct = <String, num>{};
      for (final item in sanitizedItems) {
        nextByProduct[item.productId] =
            (nextByProduct[item.productId] ?? 0) + item.quantity;
      }
      final productIds = <String>{}
        ..addAll(previousByProduct.keys)
        ..addAll(nextByProduct.keys);

      if (status == 'confirmed') {
        final onOrderDeltas = <String, num>{};
        for (final productId in productIds) {
          final previousQty = previousByProduct[productId] ?? 0;
          final nextQty = nextByProduct[productId] ?? 0;
          final delta = nextQty - previousQty;
          if (delta == 0) continue;
          onOrderDeltas[productId] = (onOrderDeltas[productId] ?? 0) + delta;
        }
        if (onOrderDeltas.isNotEmpty) {
          await _inventoryRepository.applyOnOrderDeltasTransaction(
            transaction: transaction,
            companyId: companyId,
            deltas: onOrderDeltas,
          );
        }
      } else {
        final missingItems =
            (data['missingItems'] as List<dynamic>? ?? const [])
                .map(
                  (item) => OrderMissingItemModel.fromJson(
                    (item as Map?)?.cast<String, dynamic>() ?? const {},
                  ),
                )
                .toList();
        final missingByProduct = <String, num>{
          for (final item in missingItems) item.productId: item.missingQuantity,
        };
        final warehouseDeltas = <String, num>{};
        for (final productId in productIds) {
          final previousOrderedQty = previousByProduct[productId] ?? 0;
          final nextOrderedQty = nextByProduct[productId] ?? 0;
          final previousReceived =
              previousOrderedQty - (missingByProduct[productId] ?? 0);
          final nextReceived =
              nextOrderedQty - (missingByProduct[productId] ?? 0);
          final delta = nextReceived - previousReceived;
          if (delta == 0) continue;
          warehouseDeltas[productId] = (warehouseDeltas[productId] ?? 0) + delta;
        }
        if (warehouseDeltas.isNotEmpty) {
          await _inventoryRepository.applyWarehouseDeltasTransaction(
            transaction: transaction,
            companyId: companyId,
            deltas: warehouseDeltas,
          );
        }
      }

      transaction.update(orderRef, {
        'companyId': companyId,
        'items': sanitizedItems.map((item) => item.toJson()).toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    await logOrderHistory(
      companyId: companyId,
      orderId: orderId,
      action: 'items_updated',
      meta: {'itemCount': sanitizedItems.length},
    );
  }

  Future<void> _updateOnOrderCounts({
    required String companyId,
    required List<OrderItemModel> items,
    required bool increment,
  }) async {
    if (items.isEmpty) return;
    final quantityByProduct = <String, num>{};
    for (final item in items) {
      final productId = item.productId.trim();
      if (productId.isEmpty || item.quantity <= 0) continue;
      quantityByProduct[productId] =
          (quantityByProduct[productId] ?? 0) + item.quantity;
    }
    if (quantityByProduct.isEmpty) return;
    for (final entry in quantityByProduct.entries) {
      if (increment) {
        await _inventoryRepository.incrementOnOrder(
          companyId: companyId,
          productId: entry.key,
          quantity: entry.value,
        );
      } else {
        await _inventoryRepository.decrementOnOrder(
          companyId: companyId,
          productId: entry.key,
          quantity: entry.value,
        );
      }
    }
  }

  // TODO: Consider a time window for cancellation once subscription rules are defined.
}
