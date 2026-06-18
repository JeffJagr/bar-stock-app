part of '../../app.dart';

class InventoryItem {
  const InventoryItem({required this.product, required this.inventory});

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
    if (mode == InventoryViewMode.bar && inventory.barLow != null) {
      return inventory.barLow!;
    }
    if (mode == InventoryViewMode.warehouse && inventory.warehouseLow != null) {
      return inventory.warehouseLow!;
    }
    final threshold = thresholdForMode(mode);
    if (threshold <= 0) return false;
    final qty = mode == InventoryViewMode.bar
        ? inventory.barQty
        : inventory.warehouseQty;
    return qty < threshold;
  }
}

final inventoryProductsProvider = StreamProvider.autoDispose
    .family<List<ProductModel>, String>((ref, companyId) {
      return ref.read(inventoryRepositoryProvider).watchProducts(companyId);
    });

final inventoryMapProvider = StreamProvider.autoDispose
    .family<Map<String, InventoryModel>, String>((ref, companyId) {
      return ref.read(inventoryRepositoryProvider).watchInventory(companyId);
    });

final inventoryHistoryProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, companyId) {
      return ref
          .read(inventoryRepositoryProvider)
          .watchInventoryHistory(companyId);
    });

final inventorySearchQueryProvider = StateProvider<String>((ref) => '');
enum InventoryListFilter { all, lowOnly, markedOnly }

final inventoryListFilterProvider = StateProvider<InventoryListFilter>(
  (ref) => InventoryListFilter.all,
);

class _LowStatusInventoryKey {
  const _LowStatusInventoryKey({
    required this.companyId,
    required this.viewMode,
    this.includeOrdered = false,
  });

  final String companyId;
  final InventoryViewMode viewMode;
  final bool includeOrdered;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _LowStatusInventoryKey &&
        other.companyId == companyId &&
        other.viewMode == viewMode &&
        other.includeOrdered == includeOrdered;
  }

  @override
  int get hashCode => Object.hash(companyId, viewMode, includeOrdered);
}

final inventoryLowStatusItemsProvider = StreamProvider.autoDispose
    .family<List<InventoryItem>, _LowStatusInventoryKey>((ref, key) {
      final repo = ref.read(inventoryRepositoryProvider);
      return repo
          .watchInventoryByStatus(
            companyId: key.companyId,
            forBar: key.viewMode == InventoryViewMode.bar,
            includeOrdered: key.includeOrdered,
          )
          .asyncMap((inventoryRows) async {
            if (inventoryRows.isEmpty) {
              return const <InventoryItem>[];
            }
            final productIds = inventoryRows
                .map((item) => item.productId.trim())
                .where((id) => id.isNotEmpty)
                .toSet()
                .toList();
            if (productIds.isEmpty) {
              return const <InventoryItem>[];
            }
            final products = await repo.fetchProductsByIds(
              companyId: key.companyId,
              productIds: productIds,
            );
            final byId = <String, ProductModel>{
              for (final product in products) product.id.trim(): product,
            };
            final items = <InventoryItem>[];
            for (final inventory in inventoryRows) {
              final product = byId[inventory.productId.trim()];
              if (product == null) continue;
              items.add(InventoryItem(product: product, inventory: inventory));
            }
            items.sort((a, b) {
              final categoryCompare = a.product.category.compareTo(
                b.product.category,
              );
              if (categoryCompare != 0) return categoryCompare;
              return a.product.name.compareTo(b.product.name);
            });
            return items;
          });
    });

class _MarkedInventoryKey {
  const _MarkedInventoryKey({required this.companyId, required this.viewMode});

  final String companyId;
  final InventoryViewMode viewMode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _MarkedInventoryKey &&
        other.companyId == companyId &&
        other.viewMode == viewMode;
  }

  @override
  int get hashCode => Object.hash(companyId, viewMode);
}

final inventoryMarkedItemsProvider = StreamProvider.autoDispose
    .family<List<InventoryItem>, _MarkedInventoryKey>((ref, key) {
      final repo = ref.read(inventoryRepositoryProvider);
      return repo
          .watchInventoryMarked(
            companyId: key.companyId,
            forBar: key.viewMode == InventoryViewMode.bar,
          )
          .asyncMap((inventoryRows) async {
            if (inventoryRows.isEmpty) {
              return const <InventoryItem>[];
            }
            final productIds = inventoryRows
                .map((item) => item.productId.trim())
                .where((id) => id.isNotEmpty)
                .toSet()
                .toList();
            if (productIds.isEmpty) {
              return const <InventoryItem>[];
            }
            final products = await repo.fetchProductsByIds(
              companyId: key.companyId,
              productIds: productIds,
            );
            final byId = <String, ProductModel>{
              for (final product in products) product.id.trim(): product,
            };
            final items = <InventoryItem>[];
            for (final inventory in inventoryRows) {
              final product = byId[inventory.productId.trim()];
              if (product == null) continue;
              items.add(InventoryItem(product: product, inventory: inventory));
            }
            items.sort((a, b) {
              final categoryCompare = a.product.category.compareTo(
                b.product.category,
              );
              if (categoryCompare != 0) return categoryCompare;
              return a.product.name.compareTo(b.product.name);
            });
            return items;
          });
    });

final lowStockItemsProvider = Provider.autoDispose
    .family<AsyncValue<List<InventoryItem>>, String>((ref, companyId) {
      final barAsync = ref.watch(
        inventoryLowStatusItemsProvider(
          _LowStatusInventoryKey(
            companyId: companyId,
            viewMode: InventoryViewMode.bar,
            includeOrdered: false,
          ),
        ),
      );
      final warehouseAsync = ref.watch(
        inventoryLowStatusItemsProvider(
          _LowStatusInventoryKey(
            companyId: companyId,
            viewMode: InventoryViewMode.warehouse,
            includeOrdered: false,
          ),
        ),
      );

      if (barAsync.isLoading || warehouseAsync.isLoading) {
        return const AsyncLoading();
      }
      if (barAsync.hasError) {
        return AsyncError(
          barAsync.error!,
          barAsync.stackTrace ?? StackTrace.current,
        );
      }
      if (warehouseAsync.hasError) {
        return AsyncError(
          warehouseAsync.error!,
          warehouseAsync.stackTrace ?? StackTrace.current,
        );
      }

      final mergedByProduct = <String, InventoryItem>{};
      for (final item in barAsync.value ?? const <InventoryItem>[]) {
        mergedByProduct[item.product.id] = item;
      }
      for (final item in warehouseAsync.value ?? const <InventoryItem>[]) {
        mergedByProduct.putIfAbsent(item.product.id, () => item);
      }
      final items = mergedByProduct.values.toList()
        ..sort((a, b) {
          final categoryCompare = a.product.category.compareTo(
            b.product.category,
          );
          if (categoryCompare != 0) return categoryCompare;
          return a.product.name.compareTo(b.product.name);
        });
      return AsyncData(items);
    });

class RestockActionState {
  const RestockActionState({this.isLoading = false, this.errorMessage});

  final bool isLoading;
  final String? errorMessage;

  RestockActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RestockActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final restockActionControllerProvider =
    StateNotifierProvider.autoDispose<
      RestockActionController,
      RestockActionState
    >((ref) => RestockActionController(ref));

class RestockActionController extends StateNotifier<RestockActionState> {
  RestockActionController(this.ref) : super(const RestockActionState());

  final Ref ref;
  static const num _maxRestockAmount = 100000;

  Future<String?> restockFromWarehouse({
    required String companyId,
    required String productId,
    required num quantity,
  }) async {
    final canRestock = ref.read(
      permissionCheckProvider(PermissionAction.restockInventory),
    );
    if (!canRestock) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'You do not have permission to restock inventory.',
      );
      return state.errorMessage;
    }
    if (!_ensureOnline()) return state.errorMessage;
    state = state.copyWith(isLoading: true, clearError: true);

    final trimmedCompanyId = companyId.trim();
    if (trimmedCompanyId.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Select a company first.',
      );
      return state.errorMessage;
    }

    final trimmedProductId = productId.trim();
    if (trimmedProductId.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Product is missing.',
      );
      return state.errorMessage;
    }

    if (quantity <= 0) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Enter a positive restock amount.',
      );
      return state.errorMessage;
    }

    if (quantity > _maxRestockAmount) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Restock amount exceeds the allowed limit.',
      );
      return state.errorMessage;
    }

    try {
      await ref
          .read(inventoryRepositoryProvider)
          .transferWarehouseToBar(
            companyId: trimmedCompanyId,
            productId: trimmedProductId,
            quantity: quantity,
          );
      await ref
          .read(inventoryRepositoryProvider)
          .logInventoryHistory(
            companyId: trimmedCompanyId,
            productId: trimmedProductId,
            action: 'restock',
            reason: 'warehouse_to_bar',
            barDelta: quantity,
            warehouseDelta: -quantity,
          );
      state = state.copyWith(isLoading: false);
      return null;
    } on InventoryException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return state.errorMessage;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to restock: $e',
      );
      return state.errorMessage;
    }
  }

  bool _ensureOnline() {
    final isOnline = ref.read(isOnlineProvider);
    if (isOnline) return true;
    state = state.copyWith(
      isLoading: false,
      errorMessage: 'You are offline. Please reconnect and try again.',
    );
    return false;
  }
}
