part of '../../app.dart';

final ordersStreamProvider =
    StreamProvider.autoDispose.family<List<OrderModel>, String>(
  (ref, companyId) {
    return ref.read(ordersRepositoryProvider).watchOrders(companyId);
  },
);

final orderDetailProvider =
    StreamProvider.autoDispose.family<OrderModel?, _OrderDetailKey>(
  (ref, key) {
    return ref.read(ordersRepositoryProvider).watchOrder(
          key.companyId,
          key.orderId,
        );
  },
);

class _OrderDetailKey {
  const _OrderDetailKey({
    required this.companyId,
    required this.orderId,
  });

  final String companyId;
  final String orderId;
}

class OrderActionState {
  const OrderActionState({
    this.isLoading = false,
    this.errorMessage,
  });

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
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(ordersRepositoryProvider).markConfirmed(
            companyId: companyId,
            orderId: orderId,
          );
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

  Future<bool> markDelivered({
    required String companyId,
    required OrderModel order,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(ordersRepositoryProvider).markDelivered(
            companyId: companyId,
            order: order,
          );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to deliver order: $e',
      );
      return false;
    }
  }
}

// TODO: Add order creation provider for multi-line items with validation.
// TODO: Add order history logging provider (created/confirmed/delivered).
// TODO: Track products "on order" to show incoming stock indicators.
// TODO: Wire OrderCreateScreen to an OrderCreateController that calls OrdersRepository.
