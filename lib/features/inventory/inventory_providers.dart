part of '../../app.dart';

class InventoryItem {
  const InventoryItem({
    required this.product,
    required this.inventory,
  });

  final ProductModel product;
  final InventoryModel inventory;

  num thresholdForMode(InventoryViewMode mode) {
    final base = product.threshold ?? 0;
    if (mode == InventoryViewMode.bar) {
      return inventory.thresholdBar ?? base;
    }
    return inventory.thresholdWarehouse ?? base;
  }

  bool isLow(InventoryViewMode mode) {
    final threshold = thresholdForMode(mode);
    if (threshold <= 0) return false;
    final qty = mode == InventoryViewMode.bar
        ? inventory.barQty
        : inventory.warehouseQty;
    return qty < threshold;
  }
}

final inventoryProductsProvider =
    StreamProvider.autoDispose.family<List<ProductModel>, String>(
  (ref, companyId) {
    return ref.read(inventoryRepositoryProvider).watchProducts(companyId);
  },
);

final inventoryMapProvider =
    StreamProvider.autoDispose.family<Map<String, InventoryModel>, String>(
  (ref, companyId) {
    return ref.read(inventoryRepositoryProvider).watchInventory(companyId);
  },
);

// TODO: Add an InventoryHistoryRepository and expose providers for audit logs.
// TODO: Create providers for restock actions with validation/errors.
