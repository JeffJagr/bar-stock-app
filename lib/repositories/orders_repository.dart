import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/models.dart';
import '../services/services.dart';

class OrdersRepository {
  OrdersRepository(this._firebaseService);

  final FirebaseService _firebaseService;

  FirebaseFirestore get _firestore => _firebaseService.firestore;

  Stream<List<OrderModel>> watchOrders(String companyId) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map((doc) => OrderModel.fromFirestore(doc, companyId: companyId))
            .toList();
      },
    );
  }

  Stream<OrderModel?> watchOrder(String companyId, String orderId) {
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

  Future<String> createOrder({
    required String companyId,
    required OrderModel order,
  }) async {
    final ordersRef =
        _firestore.collection('companies').doc(companyId).collection('orders');
    final doc = await ordersRef.add(order.toJson());
    return doc.id;
  }

  Future<void> markConfirmed({
    required String companyId,
    required String orderId,
  }) {
    return _firestore
        .collection('companies')
        .doc(companyId)
        .collection('orders')
        .doc(orderId)
        .update({
      'status': 'confirmed',
      'confirmedAt': FieldValue.serverTimestamp(),
      'confirmedBy': FirebaseAuth.instance.currentUser?.uid,
    });
  }

  Future<void> markDelivered({
    required String companyId,
    required OrderModel order,
  }) async {
    final companyRef = _firestore.collection('companies').doc(companyId);
    final orderRef = companyRef.collection('orders').doc(order.id);

    await _firestore.runTransaction((transaction) async {
      final orderSnap = await transaction.get(orderRef);
      final data = orderSnap.data();
      if (data == null) {
        throw StateError('Order not found.');
      }
      final status = (data['status'] as String?)?.toLowerCase() ?? 'pending';
      if (status == 'delivered') return;
      if (status != 'confirmed') {
        throw StateError('Order must be confirmed before delivery.');
      }

      // TODO: Move inventory adjustments to a dedicated method to reuse in other flows.
      final itemsRaw = data['items'] as List<dynamic>? ?? [];
      for (final raw in itemsRaw) {
        final item = raw as Map<String, dynamic>? ?? {};
        final productId = item['productId'] as String?;
        final qty = (item['quantity'] as num?) ?? 0;
        if (productId == null || productId.isEmpty || qty <= 0) continue;

        final invRef = companyRef.collection('inventory').doc(productId);
        final invSnap = await transaction.get(invRef);
        final invData = invSnap.data();
        final currentWarehouse = (invData?['warehouseQty'] as num?) ?? 0;
        final currentBar = (invData?['barQty'] as num?) ?? 0;
        final newWarehouse = currentWarehouse + qty;

        if (invSnap.exists) {
          transaction.update(invRef, {
            'warehouseQty': newWarehouse,
          });
        } else {
          transaction.set(invRef, {
            'warehouseQty': newWarehouse,
            'barQty': currentBar,
          });
        }
      }

      transaction.update(orderRef, {
        'status': 'delivered',
        'deliveredAt': FieldValue.serverTimestamp(),
        'deliveredBy': FirebaseAuth.instance.currentUser?.uid,
      });
    });
  }

  // TODO: Add order cancellation policy (only pending, add audit log).
}
