part of '../app.dart';

// TODO: Replace private app-layer models (_Product/_Order/etc.) with models/ classes.
final productsStreamProvider =
    StreamProvider.autoDispose.family<List<_Product>, String>((ref, companyId) {
  return FirebaseFirestore.instance
      .collection('companies')
      .doc(companyId)
      .collection('products')
      .orderBy('category')
      .orderBy('name')
      .snapshots()
      .map(
    (snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return _Product(
          id: doc.id,
          name: (data['name'] as String?)?.trim() ?? 'Unnamed product',
          category: (data['category'] as String?)?.trim() ?? 'Uncategorized',
          threshold: data['threshold'] as num?,
          supplier: (data['supplier'] as String?)?.trim(),
          supplierId: (data['supplierId'] as String?)?.trim(),
        );
      }).toList();
    },
  );
});

final inventoryStreamProvider = StreamProvider.autoDispose
    .family<Map<String, _ProductInventory>, String>((ref, companyId) {
  return FirebaseFirestore.instance
      .collection('companies')
      .doc(companyId)
      .collection('inventory')
      .snapshots()
      .map(
    (snapshot) {
      final map = <String, _ProductInventory>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        map[doc.id] = _ProductInventory(
          productId: doc.id,
          barQty: (data['barQty'] as num?) ?? 0,
          warehouseQty: (data['warehouseQty'] as num?) ?? 0,
          thresholdBar: data['thresholdBar'] as num?,
          thresholdWarehouse: data['thresholdWarehouse'] as num?,
        );
      }
      return map;
    },
  );
});

final suppliersStreamProvider =
    StreamProvider.autoDispose.family<List<_Supplier>, String>((ref, companyId) {
  return FirebaseFirestore.instance
      .collection('companies')
      .doc(companyId)
      .collection('suppliers')
      .orderBy('name')
      .snapshots()
      .map(
    (snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return _Supplier(
          id: doc.id,
          name: (data['name'] as String?)?.trim() ?? 'Unnamed supplier',
          phone: (data['phone'] as String?)?.trim(),
          email: (data['email'] as String?)?.trim(),
        );
      }).toList();
    },
  );
});

final staffStreamProvider =
    StreamProvider.autoDispose.family<List<_StaffUser>, String>((ref, companyId) {
  return FirebaseFirestore.instance
      .collection('companies')
      .doc(companyId)
      .collection('users')
      .orderBy('name')
      .snapshots()
      .map(
    (snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return _StaffUser(
          id: doc.id,
          name: (data['name'] as String?)?.trim() ?? 'Unnamed',
          pin: (data['pin'] as String?)?.trim() ?? '',
          active: (data['active'] as bool?) ?? true,
        );
      }).toList();
    },
  );
});

final companyDocStreamProvider =
    StreamProvider.autoDispose.family<_CompanySummary?, String>((ref, companyId) {
  return FirebaseFirestore.instance
      .collection('companies')
      .doc(companyId)
      .snapshots()
      .map((doc) {
    if (!doc.exists) return null;
    return _CompanySummary(
      id: doc.id,
      name: (doc.data()?['name'] as String?) ?? '',
      companyCode: doc.data()?['companyCode'] as String?,
    );
  });
});

// TODO: Remove legacy ordersStreamProvider once all screens use OrdersRepository.
final legacyOrdersStreamProvider =
    StreamProvider.autoDispose.family<List<_Order>, String>((ref, companyId) {
  return FirebaseFirestore.instance
      .collection('companies')
      .doc(companyId)
      .collection('orders')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
    (snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        final items = (data['items'] as List<dynamic>? ?? [])
            .map((item) {
              final map = item as Map<String, dynamic>? ?? {};
              return _OrderItem(
                productId: map['productId'] as String? ?? '',
                productName: map['productName'] as String? ?? 'Unknown',
                quantity: (map['quantity'] as num?) ?? 0,
              );
            })
            .where((i) => i.productId.isNotEmpty)
            .toList();

        return _Order(
          id: doc.id,
          status: (data['status'] as String?)?.toLowerCase() ?? 'pending',
          createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
          createdBy: data['createdBy'] as String?,
          confirmedAt: (data['confirmedAt'] as Timestamp?)?.toDate(),
          confirmedBy: data['confirmedBy'] as String?,
          deliveredAt: (data['deliveredAt'] as Timestamp?)?.toDate(),
          deliveredBy: data['deliveredBy'] as String?,
          items: items,
        );
      }).toList();
    },
  );
});
