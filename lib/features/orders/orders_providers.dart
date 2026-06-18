part of '../../app.dart';

final ordersStreamProvider = StreamProvider.autoDispose
    .family<List<OrderModel>, String>((ref, companyId) {
      final pageSize = ref.watch(ordersPageSizeProvider);
      return ref
          .read(ordersRepositoryProvider)
          .watchOrders(companyId, limit: pageSize);
    });

final orderDetailProvider = StreamProvider.autoDispose
    .family<OrderModel?, _OrderDetailKey>((ref, key) {
      return ref
          .read(ordersRepositoryProvider)
          .watchOrder(key.companyId, key.orderId);
    });

final orderHistoryProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, companyId) {
      return ref.read(ordersRepositoryProvider).watchOrderHistory(companyId);
    });

enum OrderSortMode { status, newest, oldest }

final orderSortModeProvider = StateProvider<OrderSortMode>(
  (ref) => OrderSortMode.status,
);
final ordersPageSizeProvider = StateProvider.autoDispose<int>((ref) => 50);
final orderSearchQueryProvider = StateProvider<String>((ref) => '');
final orderHiddenStatusesProvider = StateProvider<Set<String>>(
  (ref) => <String>{},
);

final hasOpenOrdersProvider = StreamProvider.autoDispose.family<bool, String>((
  ref,
  companyId,
) {
  return ref.read(ordersRepositoryProvider).watchHasOpenOrders(companyId);
});

final activeOrderStatusByProductProvider = Provider.autoDispose
    .family<Map<String, String>, String>((ref, companyId) {
      final ordersAsync = ref.watch(ordersStreamProvider(companyId));
      final orders = ordersAsync.valueOrNull;
      if (orders == null || orders.isEmpty) {
        return const <String, String>{};
      }

      final byProduct = <String, String>{};
      for (final order in orders) {
        final status = _normalizedStatus(order.status);
        if (status != 'added' && status != 'confirmed') {
          continue;
        }
        for (final item in order.items) {
          if (item.productId.trim().isEmpty) continue;
          final existing = byProduct[item.productId];
          if (existing == null ||
              _statusPriority(status) < _statusPriority(existing)) {
            byProduct[item.productId] = status;
          }
        }
      }
      return byProduct;
    });

class _OrderDetailKey {
  const _OrderDetailKey({required this.companyId, required this.orderId});

  final String companyId;
  final String orderId;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _OrderDetailKey &&
        other.companyId == companyId &&
        other.orderId == orderId;
  }

  @override
  int get hashCode => Object.hash(companyId, orderId);
}

class OrderActionState {
  const OrderActionState({this.isLoading = false, this.errorMessage});

  final bool isLoading;
  final String? errorMessage;

  OrderActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OrderActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final orderActionControllerProvider =
    StateNotifierProvider.autoDispose<OrderActionController, OrderActionState>(
      (ref) => OrderActionController(ref),
    );

class OrderActionController extends StateNotifier<OrderActionState> {
  OrderActionController(this.ref) : super(const OrderActionState());

  final Ref ref;

  Future<bool> markConfirmed({
    required String companyId,
    required String orderId,
  }) async {
    final canUpdateStatus = ref.read(
      permissionCheckProvider(PermissionAction.confirmOrders),
    );
    if (!canUpdateStatus) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'You do not have permission to confirm orders.',
      );
      return false;
    }
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(ordersRepositoryProvider)
          .markConfirmed(companyId: companyId, orderId: orderId);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update order: $e',
      );
      return false;
    }
  }

  Future<bool> markReceived({
    required String companyId,
    required OrderModel order,
    List<OrderMissingItemModel> missingItems = const <OrderMissingItemModel>[],
  }) async {
    final canUpdateStatus = ref.read(
      permissionCheckProvider(PermissionAction.receiveOrders),
    );
    if (!canUpdateStatus) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'You do not have permission to receive orders.',
      );
      return false;
    }
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(ordersRepositoryProvider)
          .markReceived(
            companyId: companyId,
            order: order,
            missingItems: missingItems,
          );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to receive order: $e',
      );
      return false;
    }
  }

  Future<bool> updateOrderItems({
    required String companyId,
    required String orderId,
    required List<OrderItemModel> items,
  }) async {
    final canUpdateStatus = ref.read(
      permissionCheckProvider(PermissionAction.updateOrderStatus),
    );
    if (!canUpdateStatus) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'You do not have permission to edit order quantities.',
      );
      return false;
    }
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(ordersRepositoryProvider)
          .updateOrderItems(
            companyId: companyId,
            orderId: orderId,
            items: items,
          );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to update order items: $e',
      );
      return false;
    }
  }

  Future<bool> cancelOrder({
    required String companyId,
    required OrderModel order,
  }) async {
    final canUpdateStatus = ref.read(
      permissionCheckProvider(PermissionAction.updateOrderStatus),
    );
    if (!canUpdateStatus) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'You do not have permission to cancel orders.',
      );
      return false;
    }
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(ordersRepositoryProvider)
          .cancelOrder(companyId: companyId, order: order);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to cancel order: $e',
      );
      return false;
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

class OrderFormItem {
  const OrderFormItem({
    required this.id,
    this.productId,
    this.supplierId,
    this.quantityText = '1',
  });

  final String id;
  final String? productId;
  final String? supplierId;
  final String quantityText;

  OrderFormItem copyWith({
    String? id,
    String? productId,
    String? supplierId,
    String? quantityText,
  }) {
    return OrderFormItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      supplierId: supplierId ?? this.supplierId,
      quantityText: quantityText ?? this.quantityText,
    );
  }
}

class OrderFormState {
  const OrderFormState({
    this.supplierId,
    required this.items,
    this.comment = '',
    this.initialSelectionApplied = false,
  });

  final String? supplierId;
  final List<OrderFormItem> items;
  final String comment;
  final bool initialSelectionApplied;

  factory OrderFormState.initial({
    required String firstItemId,
    String? initialProductId,
  }) {
    final trimmed = initialProductId?.trim();
    final productId = trimmed == null || trimmed.isEmpty ? null : trimmed;
    return OrderFormState(
      supplierId: null,
      items: [OrderFormItem(id: firstItemId, productId: productId)],
    );
  }

  OrderFormState copyWith({
    String? supplierId,
    List<OrderFormItem>? items,
    String? comment,
    bool? initialSelectionApplied,
    bool clearSupplier = false,
  }) {
    return OrderFormState(
      supplierId: clearSupplier ? null : supplierId ?? this.supplierId,
      items: items ?? this.items,
      comment: comment ?? this.comment,
      initialSelectionApplied:
          initialSelectionApplied ?? this.initialSelectionApplied,
    );
  }
}

final orderFormControllerProvider = StateNotifierProvider.autoDispose
    .family<OrderFormController, OrderFormState, String?>(
      (ref, initialProductId) =>
          OrderFormController(initialProductId: initialProductId),
    );

class OrderFormController extends StateNotifier<OrderFormState> {
  OrderFormController({String? initialProductId})
    : _initialProductId = initialProductId?.trim() ?? '',
      super(
        OrderFormState.initial(
          firstItemId: 'item_0',
          initialProductId: initialProductId,
        ),
      ) {
    _nextIndex = 1;
  }

  final String _initialProductId;
  int _nextIndex = 0;

  void setSupplier(String? supplierId, {bool clearItems = false}) {
    final trimmed = supplierId?.trim();
    final normalized = trimmed == null || trimmed.isEmpty ? null : trimmed;
    final items = clearItems
        ? state.items.map((item) => item.copyWith(productId: null)).toList()
        : state.items;
    state = state.copyWith(supplierId: normalized, items: items);
  }

  void addItem() {
    final id = 'item_${_nextIndex++}';
    state = state.copyWith(
      items: [
        ...state.items,
        OrderFormItem(id: id),
      ],
    );
  }

  void removeItem(String itemId) {
    if (state.items.length <= 1) {
      return;
    }
    state = state.copyWith(
      items: state.items.where((item) => item.id != itemId).toList(),
    );
  }

  void setProduct(String itemId, String? productId) {
    final trimmed = productId?.trim();
    final normalized = trimmed == null || trimmed.isEmpty ? null : trimmed;
    state = state.copyWith(
      items: state.items
          .map(
            (item) =>
                item.id == itemId ? item.copyWith(productId: normalized) : item,
          )
          .toList(),
    );
  }

  void setItemSupplier(String itemId, String? supplierId) {
    final trimmed = supplierId?.trim();
    final normalized = trimmed == null || trimmed.isEmpty ? null : trimmed;
    state = state.copyWith(
      items: state.items
          .map(
            (item) => item.id == itemId
                ? item.copyWith(supplierId: normalized)
                : item,
          )
          .toList(),
    );
  }

  void setQuantity(String itemId, String quantityText) {
    state = state.copyWith(
      items: state.items
          .map(
            (item) => item.id == itemId
                ? item.copyWith(quantityText: quantityText)
                : item,
          )
          .toList(),
    );
  }

  void setComment(String comment) {
    state = state.copyWith(comment: comment);
  }

  void _applyInitialSelection(List<ProductModel> products) {
    if (state.initialSelectionApplied) return;
    if (_initialProductId.isEmpty) {
      state = state.copyWith(initialSelectionApplied: true);
      return;
    }

    final targetProductId = _initialProductId.trim();
    final product = products.firstWhere(
      (p) => p.id.trim() == targetProductId,
      orElse: () =>
          const ProductModel(id: '', name: '', category: '', companyId: ''),
    );
    final normalizedProductId = product.id.trim();
    if (normalizedProductId.isEmpty) {
      state = state.copyWith(initialSelectionApplied: true);
      return;
    }

    final supplierId = product.supplierId?.trim();
    final updatedItems = state.items.isEmpty
        ? [
            OrderFormItem(
              id: 'item_${_nextIndex++}',
              productId: normalizedProductId,
            ),
          ]
        : state.items
              .map(
                (item) => item.id == state.items.first.id
                    ? item.copyWith(productId: normalizedProductId)
                    : item,
              )
              .toList();

    state = state.copyWith(
      supplierId: state.supplierId?.trim().isNotEmpty == true
          ? state.supplierId?.trim()
          : (supplierId == null || supplierId.isEmpty ? null : supplierId),
      items: updatedItems,
      initialSelectionApplied: true,
    );
  }
}

class OrderCreateItemInput {
  const OrderCreateItemInput({
    required this.productId,
    required this.productName,
    required this.quantity,
    this.supplierId,
  });

  final String productId;
  final String productName;
  final num quantity;
  final String? supplierId;
}

class OrderCreateState {
  const OrderCreateState({this.isLoading = false, this.errorMessage});

  final bool isLoading;
  final String? errorMessage;

  OrderCreateState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return OrderCreateState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final orderCreateControllerProvider =
    StateNotifierProvider.autoDispose<OrderCreateController, OrderCreateState>(
      (ref) => OrderCreateController(ref),
    );

class OrderCreateController extends StateNotifier<OrderCreateState> {
  OrderCreateController(this.ref) : super(const OrderCreateState());

  final Ref ref;

  Future<String?> createOrder({
    required String companyId,
    String? supplierId,
    String? supplierName,
    String? comment,
    required List<OrderCreateItemInput> items,
  }) async {
    final canCreateOrders = ref.read(
      permissionCheckProvider(PermissionAction.createOrders),
    );
    if (!canCreateOrders) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'You do not have permission to create orders.',
      );
      return null;
    }
    if (!_ensureOnline()) return null;
    state = state.copyWith(isLoading: true, clearError: true);

    final trimmedCompanyId = companyId.trim();
    if (trimmedCompanyId.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Select a company first.',
      );
      return null;
    }

    if (items.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Add at least one item.',
      );
      return null;
    }

    final seen = <String>{};
    final orderItems = <OrderItemModel>[];

    for (final item in items) {
      final productId = item.productId.trim();
      if (productId.isEmpty) continue;
      if (seen.contains(productId)) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Duplicate products are not allowed.',
        );
        return null;
      }
      seen.add(productId);
      if (item.quantity <= 0) {
        continue;
      }
      final productName = item.productName.trim().isEmpty
          ? 'Unknown'
          : item.productName.trim();
      final itemSupplierId = item.supplierId?.trim();
      orderItems.add(
        OrderItemModel(
          productId: productId,
          productName: productName,
          quantity: item.quantity,
          supplierId: itemSupplierId == null || itemSupplierId.isEmpty
              ? null
              : itemSupplierId,
        ),
      );
    }

    if (orderItems.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Add at least one item with quantity.',
      );
      return null;
    }

    final trimmedSupplierId = supplierId?.trim();
    final normalizedSupplierId = (trimmedSupplierId == null ||
            trimmedSupplierId.isEmpty)
        ? null
        : trimmedSupplierId;
    final trimmedSupplierName = supplierName?.trim();
    final normalizedSupplierName = (trimmedSupplierName == null ||
            trimmedSupplierName.isEmpty)
        ? null
        : trimmedSupplierName;
    final trimmedComment = comment?.trim();
    final normalizedComment = (trimmedComment == null || trimmedComment.isEmpty)
        ? null
        : trimmedComment;

    final order = OrderModel(
      id: '',
      companyId: trimmedCompanyId,
      status: 'added',
      supplierId: normalizedSupplierId,
      supplierName: normalizedSupplierName,
      comment: normalizedComment,
      createdAt: DateTime.now(),
      createdBy: FirebaseAuth.instance.currentUser?.uid,
      items: orderItems,
    );

    try {
      final orderId = await ref
          .read(ordersRepositoryProvider)
          .createOrder(companyId: trimmedCompanyId, order: order);
      state = state.copyWith(isLoading: false);
      return orderId;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to create order: $e',
      );
      return null;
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

// TODO: Track products "on order" to show incoming stock indicators.
