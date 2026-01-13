part of '../app.dart';

class _Product {
  const _Product({
    required this.id,
    required this.name,
    required this.category,
    this.threshold,
    this.supplier,
    this.supplierId,
  });

  final String id;
  final String name;
  final String category;
  final num? threshold;
  final String? supplier;
  final String? supplierId;
}

class _ProductInventory {
  const _ProductInventory({
    required this.productId,
    required this.barQty,
    required this.warehouseQty,
    this.thresholdBar,
    this.thresholdWarehouse,
  });

  final String productId;
  final num barQty;
  final num warehouseQty;
  final num? thresholdBar;
  final num? thresholdWarehouse;
}

// TODO: Delete legacy _Product/_ProductInventory once feature modules use models/.
