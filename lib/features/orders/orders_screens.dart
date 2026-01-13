// ignore_for_file: deprecated_member_use

part of '../../app.dart';

// TODO: Wire order creation flow to OrderCreateController once added.

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({
    super.key,
    this.allowCreate = true,
    this.allowStatusChanges = true,
  });

  static const String routeName = '/orders';

  final bool allowCreate;
  final bool allowStatusChanges;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyId = ref.watch(activeCompanyIdProvider);
    if (companyId == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.info_outline, size: 48),
            const SizedBox(height: 12),
            const Text('Select a company to view orders'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  context.pushNamed(CompanySelectionScreen.routeName),
              child: const Text('Choose Company'),
            ),
          ],
        ),
      );
    }

    final ordersAsync = ref.watch(ordersStreamProvider(companyId));

    return Scaffold(
      body: SafeArea(
        child: ordersAsync.when(
          data: (orders) {
            if (orders.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inventory_2, size: 48),
                      const SizedBox(height: 12),
                      const Text('No orders yet. Create a new order.'),
                      if (allowCreate) ...[
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: () =>
                              context.pushNamed(OrderCreateScreen.routeName),
                          icon: const Icon(Icons.add),
                          label: const Text('New Order'),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }

            final pendingConfirmed = orders
                .where((o) => o.status == 'pending' || o.status == 'confirmed')
                .toList();
            final delivered =
                orders.where((o) => o.status == 'delivered').toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
              children: [
                if (pendingConfirmed.isNotEmpty)
                  ...pendingConfirmed.map(
                    (order) => _OrderTile(
                      order: order,
                      onTap: () => context.pushNamed(
                        OrderDetailScreen.routeName,
                        extra: _OrderDetailArgs(
                          orderId: order.id,
                          allowStatusChanges: allowStatusChanges,
                        ),
                      ),
                    ),
                  ),
                if (delivered.isNotEmpty) ...[
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Text(
                      'Delivered',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  ...delivered.map(
                    (order) => _OrderTile(
                      order: order,
                      onTap: () => context.pushNamed(
                        OrderDetailScreen.routeName,
                        extra: _OrderDetailArgs(
                          orderId: order.id,
                          allowStatusChanges: allowStatusChanges,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: Colors.redAccent, size: 40),
                  const SizedBox(height: 12),
                  Text('Failed to load orders.\n$e'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () => ref.refresh(ordersStreamProvider(companyId)),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: allowCreate
          ? FloatingActionButton(
              onPressed: () => context.pushNamed(OrderCreateScreen.routeName),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

class _OrderDetailArgs {
  const _OrderDetailArgs({
    required this.orderId,
    required this.allowStatusChanges,
  });

  final String orderId;
  final bool allowStatusChanges;
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({
    required this.order,
    required this.onTap,
  });

  final OrderModel order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(order.status);
    final created =
        order.createdAt != null ? _formatDate(order.createdAt!) : 'Unknown date';
    final itemSummary = order.items.isEmpty
        ? 'No items'
        : '${order.items.length} item${order.items.length == 1 ? '' : 's'}';

    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: statusColor.withOpacity(0.15),
          child: Icon(
            Icons.local_shipping,
            color: statusColor,
          ),
        ),
        title: Text('Order ${order.id}'),
        subtitle: Text('$created | $itemSummary'),
        trailing: Chip(
          label: Text(order.status.toUpperCase()),
          backgroundColor: statusColor.withOpacity(0.15),
          labelStyle: TextStyle(color: statusColor),
        ),
      ),
    );
  }
}

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({
    super.key,
    this.orderId,
    this.allowStatusChanges = true,
  });

  static const String routeName = '/order-detail';
  final String? orderId;
  final bool allowStatusChanges;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyId = ref.watch(activeCompanyIdProvider);
    if (companyId == null || orderId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: const Center(child: Text('No order selected.')),
      );
    }

    ref.listen<OrderActionState>(
      orderActionControllerProvider,
      (previous, next) {
        final message = next.errorMessage;
        if (message != null && message != previous?.errorMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
      },
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Order Details')),
      body: Consumer(
        builder: (context, ref, _) {
          final orderAsync = ref.watch(
            orderDetailProvider(
              _OrderDetailKey(companyId: companyId, orderId: orderId!),
            ),
          );
          return orderAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Failed to load order: $e')),
            data: (order) {
              if (order == null) {
                return const Center(child: Text('Order not found.'));
              }

              final statusColor = _statusColor(order.status);
              return Column(
                children: [
                  ListTile(
                    title: Text('Order ${order.id}'),
                    subtitle: Text(
                      'Status: ${order.status.toUpperCase()}\nCreated: ${order.createdAt != null ? _formatDate(order.createdAt!) : 'Unknown'}',
                    ),
                    trailing: Chip(
                      label: Text(order.status.toUpperCase()),
                      backgroundColor: statusColor.withOpacity(0.15),
                      labelStyle: TextStyle(color: statusColor),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      itemCount: order.items.length,
                      itemBuilder: (context, index) {
                        final item = order.items[index];
                        return ListTile(
                          leading: const Icon(Icons.inventory_2),
                          title: Text(item.productName),
                          trailing: Text('x${item.quantity}'),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      children: [
                        if (allowStatusChanges && order.status == 'pending')
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _markConfirmed(
                                context,
                                ref,
                                companyId,
                                order.id,
                              ),
                              child: const Text('Mark as Confirmed'),
                            ),
                          ),
                        if (allowStatusChanges && order.status == 'pending')
                          const SizedBox(width: 12),
                        if (allowStatusChanges && order.status == 'confirmed')
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _confirmDelivery(
                                context,
                                ref,
                                companyId,
                                order,
                              ),
                              child: const Text('Mark as Delivered'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _markConfirmed(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    String orderId,
  ) async {
    final success =
        await ref.read(orderActionControllerProvider.notifier).markConfirmed(
              companyId: companyId,
              orderId: orderId,
            );
    if (!context.mounted) return;
    if (success) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order confirmed')),
      );
    }
  }

  Future<void> _confirmDelivery(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    OrderModel order,
  ) async {
    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Mark as Delivered'),
            content: const Text(
              'Mark this order as delivered and update warehouse stock?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) return;

    final success =
        await ref.read(orderActionControllerProvider.notifier).markDelivered(
              companyId: companyId,
              order: order,
            );
    if (!context.mounted) return;
    if (success) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order marked as delivered')),
      );
      Navigator.pop(context);
    }
  }
}

class _OrderCreateItem {
  _OrderCreateItem({this.productId, String? qty}) {
    qtyController = TextEditingController(text: qty ?? '1');
  }
  String? productId;
  late TextEditingController qtyController;
}

// TODO: Move OrderCreateScreen form state into a Riverpod controller.
// TODO: Use OrdersRepository to create orders and log history entries.

class OrderCreateScreen extends ConsumerStatefulWidget {
  const OrderCreateScreen({super.key, this.initialProductId});

  static const String routeName = '/order-create';
  final String? initialProductId;

  @override
  ConsumerState<OrderCreateScreen> createState() => _OrderCreateScreenState();
}

class _OrderCreateScreenState extends ConsumerState<OrderCreateScreen> {
  String? _selectedSupplierId;
  final List<_OrderCreateItem> _items = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialProductId != null) {
      _items.add(_OrderCreateItem(
        productId: widget.initialProductId,
        qty: '1',
      ));
    } else {
      _items.add(_OrderCreateItem(qty: '1'));
    }
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.qtyController.dispose();
    }
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _items.add(_OrderCreateItem(qty: '1'));
    });
  }

  void _removeItem(int index) {
    if (_items.length == 1) return;
    setState(() {
      _items.removeAt(index).qtyController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final companyId = ref.watch(activeCompanyIdProvider);
    if (companyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('New Order')),
        body: const Center(child: Text('Select a company first.')),
      );
    }

    final suppliersAsync = ref.watch(suppliersStreamProvider(companyId));
    final productsAsync = ref.watch(productsStreamProvider(companyId));

    return Scaffold(
      appBar: AppBar(title: const Text('New Order')),
      body: suppliersAsync.when(
        data: (suppliers) {
          return productsAsync.when(
            data: (products) {
              final filteredProducts = _selectedSupplierId == null
                  ? products
                  : products
                      .where(
                        (p) =>
                            p.supplierId != null &&
                            p.supplierId == _selectedSupplierId,
                      )
                      .toList();

              if (_selectedSupplierId == null &&
                  widget.initialProductId != null) {
                final p = products.firstWhere(
                  (e) => e.id == widget.initialProductId,
                  orElse: () => _Product(id: '', name: '', category: ''),
                );
                if (p.id.isNotEmpty && p.supplierId != null) {
                  _selectedSupplierId = p.supplierId;
                }
              }

              return SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SupplierDropdown(
                      companyId: companyId,
                      selectedSupplierId: _selectedSupplierId,
                      onChanged: (value) {
                        setState(() {
                          _selectedSupplierId = value;
                          for (final item in _items) {
                            item.productId = null;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: DropdownButtonFormField<String?>(
                                        value: item.productId,
                                        items: [
                                          const DropdownMenuItem<String?>(
                                            value: null,
                                            child: Text('Select product'),
                                          ),
                                          ...filteredProducts.map(
                                            (p) => DropdownMenuItem<String?>(
                                              value: p.id,
                                              child: Text(p.name),
                                            ),
                                          ),
                                        ],
                                        onChanged: (value) {
                                          setState(() {
                                            item.productId = value;
                                          });
                                        },
                                        decoration: const InputDecoration(
                                          labelText: 'Product',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 100,
                                      child: TextFormField(
                                        controller: item.qtyController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Qty',
                                          border: OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: _items.length == 1
                                          ? null
                                          : () => _removeItem(index),
                                      icon: const Icon(Icons.delete),
                                      tooltip: 'Remove item',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      onPressed: _addItem,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Item'),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: _isSaving
                          ? null
                          : () => _saveOrder(
                                context,
                                companyId,
                                suppliers,
                                products,
                              ),
                      icon: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(_isSaving ? 'Creating...' : 'Create Order'),
                    ),
                    TextButton(
                      onPressed: _isSaving ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Failed to load products: $e')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load suppliers: $e')),
      ),
    );
  }

  Future<void> _saveOrder(
    BuildContext context,
    String companyId,
    List<_Supplier> suppliers,
    List<_Product> products,
  ) async {
    final supplier = suppliers.firstWhere(
      (s) => s.id == _selectedSupplierId,
      orElse: () => _Supplier(id: '', name: ''),
    );
    if (_selectedSupplierId == null || supplier.id.isEmpty) {
      _showError(context, 'Select a supplier.');
      return;
    }

    final productMap = {for (final p in products) p.id: p};
    final List<Map<String, dynamic>> itemsData = [];
    final seen = <String>{};
    for (final item in _items) {
      final pid = item.productId;
      if (pid == null || pid.isEmpty) continue;
      if (seen.contains(pid)) {
        _showError(context, 'Duplicate products are not allowed.');
        return;
      }
      seen.add(pid);
      final qty = num.tryParse(item.qtyController.text.trim()) ?? 0;
      if (qty <= 0) continue;
      final product = productMap[pid];
      itemsData.add({
        'productId': pid,
        'productName': product?.name ?? 'Unknown',
        'quantity': qty,
      });
    }

    if (itemsData.isEmpty) {
      _showError(context, 'Add at least one item with quantity.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final ordersRef = FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .collection('orders');

      await ordersRef.add({
        'supplierId': supplier.id,
        'supplierName': supplier.name,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': FirebaseAuth.instance.currentUser?.uid,
        'items': itemsData,
      });

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order created')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!context.mounted) return;
      _showError(context, 'Failed to create order: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
