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
    final sortMode = ref.watch(orderSortModeProvider);
    final pageSize = ref.watch(ordersPageSizeProvider);
    final searchQuery = ref.watch(orderSearchQueryProvider).trim().toLowerCase();
    final hiddenStatuses = ref.watch(orderHiddenStatusesProvider);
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

            final searchedOrders = searchQuery.isEmpty
                ? orders
                : orders.where((order) {
                    final supplier =
                        (order.supplierName ?? '').trim().toLowerCase();
                    final comment = (order.comment ?? '').trim().toLowerCase();
                    final numberText = order.orderNumber?.toString() ?? '';
                    if (supplier.contains(searchQuery) ||
                        comment.contains(searchQuery) ||
                        numberText.contains(searchQuery) ||
                        '#$numberText'.contains(searchQuery)) {
                      return true;
                    }
                    return order.items.any(
                      (item) =>
                          item.productName.toLowerCase().contains(searchQuery),
                    );
                  }).toList();
            final visibleOrders = searchedOrders.where((order) {
              final status = _normalizedStatus(order.status);
              return !hiddenStatuses.contains(status);
            }).toList();
            if (visibleOrders.isEmpty) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: TextField(
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText:
                              'Search by #number, comment, supplier, or product',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onChanged: (value) => ref
                            .read(orderSearchQueryProvider.notifier)
                            .state = value,
                      ),
                    ),
                  ),
                  _OrderStatusFilterCard(hiddenStatuses: hiddenStatuses),
                  const SizedBox(height: 16),
                  const Center(
                    child: Text('No orders match current search/filter settings.'),
                  ),
                ],
              );
            }

            final sortedOrders = _sortOrders(visibleOrders, sortMode);
            final canLoadMore = searchQuery.isEmpty && orders.length >= pageSize;

            return ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText:
                            'Search by #number, comment, supplier, or product',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (value) => ref
                          .read(orderSearchQueryProvider.notifier)
                          .state = value,
                    ),
                  ),
                ),
                _OrderStatusFilterCard(hiddenStatuses: hiddenStatuses),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.sort),
                    title: Text('Sort: ${_sortModeLabel(sortMode)}'),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        PopupMenuButton<OrderSortMode>(
                          tooltip: 'Change sort mode',
                          icon: const Icon(Icons.tune),
                          onSelected: (value) => ref
                              .read(orderSortModeProvider.notifier)
                              .state = value,
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: OrderSortMode.status,
                              child: Text('Status then newest'),
                            ),
                            PopupMenuItem(
                              value: OrderSortMode.newest,
                              child: Text('Newest first'),
                            ),
                            PopupMenuItem(
                              value: OrderSortMode.oldest,
                              child: Text('Oldest first'),
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: 'Export / Print / Email',
                          icon: const Icon(Icons.ios_share_outlined),
                          onPressed: () => _exportOrdersSnapshot(
                            context: context,
                            companyId: companyId,
                            orders: sortedOrders,
                            sortMode: sortMode,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ...sortedOrders.map(
                  (order) => _OrderTile(
                    order: order,
                    onTap: () => context.pushNamed(
                      OrderDetailScreen.routeName,
                      pathParameters: {'orderId': order.id},
                      extra: _OrderDetailArgs(
                        orderId: order.id,
                        allowStatusChanges: allowStatusChanges,
                      ),
                    ),
                  ),
                ),
                if (canLoadMore)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: OutlinedButton.icon(
                      onPressed: () => ref
                          .read(ordersPageSizeProvider.notifier)
                          .state += 50,
                      icon: const Icon(Icons.expand_more),
                      label: Text('Load more (showing ${orders.length})'),
                    ),
                  ),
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
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text('Failed to load orders.\n$e'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () =>
                        ref.invalidate(ordersStreamProvider(companyId)),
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
              heroTag: null,
              onPressed: () => context.pushNamed(OrderCreateScreen.routeName),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  List<OrderModel> _sortOrders(List<OrderModel> orders, OrderSortMode mode) {
    final sorted = [...orders];
    sorted.sort((a, b) {
      final aCreated = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bCreated = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      switch (mode) {
        case OrderSortMode.status:
          final priorityCompare = _statusPriority(
            a.status,
          ).compareTo(_statusPriority(b.status));
          if (priorityCompare != 0) return priorityCompare;
          return bCreated.compareTo(aCreated);
        case OrderSortMode.oldest:
          return aCreated.compareTo(bCreated);
        case OrderSortMode.newest:
          return bCreated.compareTo(aCreated);
      }
    });
    return sorted;
  }

  String _sortModeLabel(OrderSortMode mode) {
    switch (mode) {
      case OrderSortMode.status:
        return 'Status then newest';
      case OrderSortMode.newest:
        return 'Newest first';
      case OrderSortMode.oldest:
        return 'Oldest first';
    }
  }

  Future<void> _exportOrdersSnapshot({
    required BuildContext context,
    required String companyId,
    required List<OrderModel> orders,
    required OrderSortMode sortMode,
  }) async {
    if (orders.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nothing to export.')),
      );
      return;
    }

    final buffer = StringBuffer()
      ..write(
        _buildExportHeader(
          title: 'Orders Snapshot',
          companyId: companyId,
          details: 'Sort: ${_sortModeLabel(sortMode)} | Orders: ${orders.length}',
        ),
      );

    for (final order in orders) {
      final created = order.createdAt != null
          ? _formatDate(order.createdAt!)
          : 'Unknown';
      final supplier = (order.supplierName ?? '').trim().isEmpty
          ? 'No supplier'
          : order.supplierName!.trim();
      final orderLabel = order.orderNumber != null
          ? '#${order.orderNumber}'
          : order.id;
      final comment = (order.comment ?? '').trim();
      final createdBy = _displayActor(order.createdByName, order.createdBy);
      final confirmedBy = _displayActor(order.confirmedByName, order.confirmedBy);
      final receivedBy = _displayActor(order.receivedByName, order.receivedBy);
      final canceledBy = _displayActor(order.canceledByName, order.canceledBy);
      buffer
        ..writeln(
          'Order $orderLabel | ${_statusLabel(order.status).toUpperCase()} | '
          'Created: $created | Supplier: $supplier',
        )
        ..writeln(
          'Added by: $createdBy'
          '${order.confirmedAt == null ? '' : ' | Confirmed by: $confirmedBy'}'
          '${order.receivedAt == null ? '' : ' | Received by: $receivedBy'}'
          '${order.canceledAt == null ? '' : ' | Canceled by: $canceledBy'}',
        )
        ..writeln('Comment: ${comment.isEmpty ? '-' : comment}')
        ..writeln('Items:');
      for (final item in order.items) {
        buffer.writeln('- ${item.productName} x${item.quantity}');
      }
      if (order.missingItems.isNotEmpty) {
        buffer.writeln('Missing:');
        for (final missing in order.missingItems) {
          buffer.writeln(
            '- ${missing.productName}: ${missing.missingQuantity} (${missing.reason})',
          );
        }
      }
      buffer.writeln('---');
    }

    await _openExportActions(
      context,
      title: 'Orders Snapshot',
      text: buffer.toString(),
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
  const _OrderTile({required this.order, required this.onTap});

  final OrderModel order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(order.status);
    final statusLabel = _statusLabel(order.status);
    final created = order.createdAt != null
        ? _formatDate(order.createdAt!)
        : 'Unknown date';
    final itemSummary = order.items.isEmpty
        ? 'No items'
        : '${order.items.length} item${order.items.length == 1 ? '' : 's'}';
    final supplierSummary = (order.supplierName ?? '').trim().isEmpty
        ? 'No supplier'
        : order.supplierName!.trim();
    final comment = (order.comment ?? '').trim();
    final orderLabel = order.orderNumber != null
        ? '#${order.orderNumber}'
        : order.id;
    final createdBy = _displayActor(order.createdByName, order.createdBy);

    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.15),
          child: Icon(Icons.local_shipping, color: statusColor),
        ),
        title: Text(
          'Order $orderLabel',
          style: order.status == 'canceled'
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: Text(
          '$created | $itemSummary | $supplierSummary'
          '\nAdded by: $createdBy'
          '${comment.isEmpty ? '' : '\n$comment'}',
        ),
        trailing: Chip(
          label: Text(statusLabel.toUpperCase()),
          backgroundColor: statusColor.withValues(alpha: 0.15),
          labelStyle: TextStyle(color: statusColor),
        ),
      ),
    );
  }
}

class _OrderStatusFilterCard extends ConsumerWidget {
  const _OrderStatusFilterCard({required this.hiddenStatuses});

  final Set<String> hiddenStatuses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    FilterChip buildChip({
      required String status,
      required String label,
      required IconData icon,
    }) {
      final isVisible = !hiddenStatuses.contains(status);
      return FilterChip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        selected: isVisible,
        onSelected: (selected) {
          final next = <String>{...hiddenStatuses};
          if (selected) {
            next.remove(status);
          } else {
            next.add(status);
          }
          ref.read(orderHiddenStatusesProvider.notifier).state = next;
        },
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.filter_list, size: 18),
                const SizedBox(width: 8),
                const Expanded(child: Text('Visible statuses')),
                if (hiddenStatuses.isNotEmpty)
                  TextButton(
                    onPressed: () => ref
                        .read(orderHiddenStatusesProvider.notifier)
                        .state = <String>{},
                    child: const Text('Show all'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                buildChip(
                  status: 'added',
                  label: 'Added',
                  icon: Icons.playlist_add_circle_outlined,
                ),
                buildChip(
                  status: 'confirmed',
                  label: 'Confirmed',
                  icon: Icons.verified_outlined,
                ),
                buildChip(
                  status: 'received',
                  label: 'Received',
                  icon: Icons.done_all,
                ),
                buildChip(
                  status: 'canceled',
                  label: 'Canceled',
                  icon: Icons.cancel_outlined,
                ),
              ],
            ),
          ],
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

  static const String routeName = '/orders/:orderId';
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

    ref.listen<OrderActionState>(orderActionControllerProvider, (
      previous,
      next,
    ) {
      final message = next.errorMessage;
      if (message != null && message != previous?.errorMessage) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    });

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
              final normalizedStatus = _normalizedStatus(order.status);
              final canConfirm = allowStatusChanges &&
                  ref.watch(
                    permissionCheckProvider(PermissionAction.confirmOrders),
                  );
              final canReceive = allowStatusChanges &&
                  ref.watch(
                    permissionCheckProvider(PermissionAction.receiveOrders),
                  );
              final canEditItems =
                  (canConfirm || canReceive) &&
                  (normalizedStatus == 'confirmed' ||
                      normalizedStatus == 'received');
              return Column(
                children: [
                  Builder(
                    builder: (context) {
                      final createdBy = _displayActor(
                        order.createdByName,
                        order.createdBy,
                      );
                      final confirmedBy = _displayActor(
                        order.confirmedByName,
                        order.confirmedBy,
                      );
                      final receivedBy = _displayActor(
                        order.receivedByName,
                        order.receivedBy,
                      );
                      final canceledBy = _displayActor(
                        order.canceledByName,
                        order.canceledBy,
                      );
                      return ListTile(
                        title: Text(
                          order.orderNumber != null
                              ? 'Order #${order.orderNumber}'
                              : 'Order ${order.id}',
                        ),
                        subtitle: Text(
                          'Status: ${_statusLabel(order.status).toUpperCase()}\n'
                          'Created: ${order.createdAt != null ? _formatDate(order.createdAt!) : 'Unknown'}\n'
                          'Supplier: ${(order.supplierName ?? '').trim().isEmpty ? 'No supplier' : order.supplierName!.trim()}\n'
                          'Added by: $createdBy'
                          '${order.confirmedAt == null ? '' : '\nConfirmed by: $confirmedBy'}'
                          '${order.receivedAt == null ? '' : '\nReceived by: $receivedBy'}'
                          '${order.canceledAt == null ? '' : '\nCanceled by: $canceledBy'}'
                          '${(order.comment ?? '').trim().isEmpty ? '' : '\nComment: ${order.comment!.trim()}'}',
                        ),
                        trailing: Chip(
                          label: Text(_statusLabel(order.status).toUpperCase()),
                          backgroundColor: statusColor.withValues(alpha: 0.15),
                          labelStyle: TextStyle(color: statusColor),
                        ),
                      );
                    },
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final item in order.items)
                          ListTile(
                            leading: const Icon(Icons.inventory_2),
                            title: Text(item.productName),
                            trailing: Text('x${item.quantity}'),
                          ),
                        if (order.missingItems.isNotEmpty) ...[
                          const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: Text(
                              'Missing Items',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          for (final missing in order.missingItems)
                            ListTile(
                              leading: const Icon(
                                Icons.report_problem_outlined,
                                color: Colors.orange,
                              ),
                              title: Text(missing.productName),
                              subtitle: Text('Reason: ${missing.reason}'),
                              trailing: Text('-${missing.missingQuantity}'),
                            ),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        if (canConfirm && normalizedStatus == 'added')
                          SizedBox(
                            width: double.infinity,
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
                        if (canReceive && normalizedStatus == 'confirmed') ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: () => _confirmReceive(
                                context,
                                ref,
                                companyId,
                                order,
                              ),
                              child: const Text('Mark as Received'),
                            ),
                          ),
                        ],
                        if (canEditItems) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => _editOrderItems(
                                context,
                                ref,
                                companyId,
                                order,
                              ),
                              child: const Text('Edit Item Quantities'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if ((canConfirm || canReceive) &&
                      (normalizedStatus == 'added' ||
                          normalizedStatus == 'confirmed'))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () =>
                              _confirmCancel(context, ref, companyId, order),
                          child: const Text('Cancel Order'),
                        ),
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
    final success = await ref
        .read(orderActionControllerProvider.notifier)
        .markConfirmed(companyId: companyId, orderId: orderId);
    if (!context.mounted) return;
    if (success) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Order confirmed')));
    }
  }

  Future<void> _confirmReceive(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    OrderModel order,
  ) async {
    final everythingArrived =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Receive Order'),
            content: const Text('Did everything arrive?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('No'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Yes'),
              ),
            ],
          ),
        ) ??
        false;
    List<OrderMissingItemModel> missingItems = const <OrderMissingItemModel>[];
    if (!everythingArrived) {
      if (!context.mounted) return;
      final details = await _collectMissingItems(context, order);
      if (details == null) {
        return;
      }
      missingItems = details;
    }

    final success = await ref
        .read(orderActionControllerProvider.notifier)
        .markReceived(
          companyId: companyId,
          order: order,
          missingItems: missingItems,
        );
    if (!context.mounted) return;
    if (success) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            missingItems.isEmpty
                ? 'Order marked as received'
                : 'Order received with missing items logged',
          ),
        ),
      );
      Navigator.pop(context);
    }
  }

  Future<List<OrderMissingItemModel>?> _collectMissingItems(
    BuildContext context,
    OrderModel order,
  ) async {
    final qtyControllers = List<TextEditingController>.generate(
      order.items.length,
      (_) => TextEditingController(text: '0'),
    );
    final reasonControllers = List<TextEditingController>.generate(
      order.items.length,
      (_) => TextEditingController(),
    );
    final result = await showDialog<List<OrderMissingItemModel>?>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Missing Items'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Enter missing quantity and reason for each affected product.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (var index = 0; index < order.items.length; index++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(order.items[index].productName),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 100,
                                    child: TextField(
                                      controller: qtyControllers[index],
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: const InputDecoration(
                                        labelText: 'Missing',
                                        border: OutlineInputBorder(),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              TextField(
                                controller: reasonControllers[index],
                                decoration: const InputDecoration(
                                  labelText: 'Reason (optional)',
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (errorText != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            errorText!,
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final result = <OrderMissingItemModel>[];
                    for (var index = 0; index < order.items.length; index++) {
                      final item = order.items[index];
                      final rawQty = qtyControllers[index].text.trim();
                      final missingQty = num.tryParse(rawQty) ?? 0;
                      if (missingQty <= 0) {
                        continue;
                      }
                      if (missingQty > item.quantity) {
                        setState(() {
                          errorText =
                              'Missing quantity for ${item.productName} exceeds ordered quantity.';
                        });
                        return;
                      }
                      final reason = reasonControllers[index].text.trim();
                      result.add(
                        OrderMissingItemModel(
                          productId: item.productId,
                          productName: item.productName,
                          missingQuantity: missingQty,
                          reason: reason,
                        ),
                      );
                    }
                    Navigator.pop(dialogContext, result);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    disposeControllersLater(qtyControllers);
    disposeControllersLater(reasonControllers);
    return result;
  }

  Future<void> _editOrderItems(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    OrderModel order,
  ) async {
    final qtyControllers = List<TextEditingController>.generate(
      order.items.length,
      (index) => TextEditingController(
        text: order.items[index].quantity.toString(),
      ),
    );
    final updated = await showDialog<List<OrderItemModel>?>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Edit Quantities'),
              content: SizedBox(
                width: 380,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var index = 0; index < order.items.length; index++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(order.items[index].productName),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                width: 120,
                                child: TextField(
                                  controller: qtyControllers[index],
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
                            ],
                          ),
                        ),
                      if (errorText != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            errorText!,
                            style: const TextStyle(color: Colors.redAccent),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final result = <OrderItemModel>[];
                    for (var index = 0; index < order.items.length; index++) {
                      final item = order.items[index];
                      final rawQty = qtyControllers[index].text.trim();
                      final qty = num.tryParse(rawQty) ?? 0;
                      if (qty <= 0) continue;
                      result.add(item.copyWith(quantity: qty));
                    }
                    if (result.isEmpty) {
                      setState(() {
                        errorText =
                            'At least one item must have quantity greater than 0.';
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, result);
                  },
                  child: const Text('Update'),
                ),
              ],
            );
          },
        );
      },
    );
    disposeControllersLater(qtyControllers);
    if (updated == null || updated.isEmpty) return;

    final success = await ref
        .read(orderActionControllerProvider.notifier)
        .updateOrderItems(
          companyId: companyId,
          orderId: order.id,
          items: updated,
        );
    if (!context.mounted) return;
    if (!success) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Order quantities updated')));
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    OrderModel order,
  ) async {
    final confirm =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cancel Order'),
            content: const Text('Cancel this order? This cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Cancel Order'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm) return;
    final success = await ref
        .read(orderActionControllerProvider.notifier)
        .cancelOrder(companyId: companyId, order: order);
    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Order canceled')));
      Navigator.pop(context);
    }
  }
}

class OrderCreateScreen extends ConsumerStatefulWidget {
  const OrderCreateScreen({super.key, this.initialProductId});

  static const String routeName = '/order-create';
  final String? initialProductId;

  @override
  ConsumerState<OrderCreateScreen> createState() => _OrderCreateScreenState();
}

class _OrderCreateScreenState extends ConsumerState<OrderCreateScreen> {
  late final TextEditingController _commentController;
  bool _initialSelectionScheduled = false;

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _addItem() {
    ref
        .read(orderFormControllerProvider(widget.initialProductId).notifier)
        .addItem();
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

    final formState = ref.watch(
      orderFormControllerProvider(widget.initialProductId),
    );
    if (_commentController.text != formState.comment) {
      _commentController.value = TextEditingValue(
        text: formState.comment,
        selection: TextSelection.collapsed(offset: formState.comment.length),
      );
    }
    final formController = ref.read(
      orderFormControllerProvider(widget.initialProductId).notifier,
    );
    final suppliersAsync = ref.watch(suppliersStreamProvider(companyId));
    final productsAsync = ref.watch(inventoryProductsProvider(companyId));
    final submitState = ref.watch(orderCreateControllerProvider);
    ref.listen<OrderCreateState>(orderCreateControllerProvider, (
      previous,
      next,
    ) {
      final message = next.errorMessage;
      if (message != null && message != previous?.errorMessage) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('New Order')),
      body: suppliersAsync.when(
        data: (suppliers) {
          return productsAsync.when(
            data: (products) {
              if (!formState.initialSelectionApplied &&
                  !_initialSelectionScheduled) {
                _initialSelectionScheduled = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  ref
                      .read(
                        orderFormControllerProvider(widget.initialProductId)
                            .notifier,
                      )
                      ._applyInitialSelection(products);
                  _initialSelectionScheduled = false;
                });
              } else if (formState.initialSelectionApplied) {
                _initialSelectionScheduled = false;
              }
              final productNameById = <String, String>{};
              for (final product in products) {
                final id = product.id.trim();
                if (id.isEmpty) continue;
                productNameById[id] = product.name;
              }
              final dropdownProductIds = productNameById.keys.toList(
                growable: false,
              );
              final dropdownSuppliers =
                  <String, SupplierModel>{
                        for (final supplier in suppliers)
                          if (supplier.id.trim().isNotEmpty)
                            supplier.id.trim(): supplier,
                      }
                      .values
                      .toList(growable: false);
              final validSupplierIds = dropdownSuppliers
                  .map((s) => s.id.trim())
                  .where((id) => id.isNotEmpty)
                  .toSet();

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SupplierDropdown(
                      companyId: companyId,
                      selectedSupplierId: formState.supplierId,
                      onChanged: (value) {
                        formController.setSupplier(value);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _commentController,
                      decoration: const InputDecoration(
                        labelText: 'Order comment (optional)',
                        hintText: 'Delivery notes, shift context, etc.',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                      onChanged: formController.setComment,
                    ),
                    const SizedBox(height: 16),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: formState.items.length,
                      itemBuilder: (context, index) {
                        final item = formState.items[index];
                        final selectedProductId = item.productId?.trim();
                        final selectedProductValue =
                            selectedProductId != null &&
                                dropdownProductIds.contains(selectedProductId)
                            ? selectedProductId
                            : null;
                        final itemSupplierId = item.supplierId?.trim();
                        return Card(
                          key: ValueKey(item.id),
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
                                        value: selectedProductValue,
                                        items: [
                                          const DropdownMenuItem<String?>(
                                            value: null,
                                            child: Text('Select product'),
                                          ),
                                          ...dropdownProductIds.map(
                                            (productId) => DropdownMenuItem<
                                              String?
                                            >(
                                              value: productId,
                                              child: Text(
                                                productNameById[productId] ?? '',
                                              ),
                                            ),
                                          ),
                                        ],
                                        onChanged: (value) {
                                          formController.setProduct(
                                            item.id,
                                            value,
                                          );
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
                                        key: ValueKey('qty-${item.id}'),
                                        initialValue: item.quantityText,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: const InputDecoration(
                                          labelText: 'Qty',
                                          border: OutlineInputBorder(),
                                        ),
                                        onChanged: (value) => formController
                                            .setQuantity(item.id, value),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed:
                                          formState.items.length == 1 ||
                                              submitState.isLoading
                                          ? null
                                          : () => formController.removeItem(
                                              item.id,
                                            ),
                                      icon: const Icon(Icons.delete),
                                      tooltip: 'Remove item',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                DropdownButtonFormField<String?>(
                                  value:
                                      itemSupplierId != null &&
                                          validSupplierIds.contains(
                                            itemSupplierId,
                                          )
                                      ? itemSupplierId
                                      : null,
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('Default supplier (optional)'),
                                    ),
                                    ...dropdownSuppliers.map(
                                      (supplier) => DropdownMenuItem<String?>(
                                        value: supplier.id.trim(),
                                        child: Text(supplier.name),
                                      ),
                                    ),
                                  ],
                                  onChanged: (value) => formController
                                      .setItemSupplier(item.id, value),
                                  decoration: const InputDecoration(
                                    labelText: 'Item supplier override',
                                    border: OutlineInputBorder(),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    OutlinedButton.icon(
                      onPressed: submitState.isLoading ? null : _addItem,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Item'),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: submitState.isLoading
                          ? null
                          : () => _saveOrder(
                              context,
                              companyId,
                              dropdownSuppliers,
                              products,
                            ),
                      icon: submitState.isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        submitState.isLoading ? 'Creating...' : 'Create Order',
                      ),
                    ),
                    TextButton(
                      onPressed: submitState.isLoading
                          ? null
                          : () => Navigator.pop(context),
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
    List<SupplierModel> suppliers,
    List<ProductModel> products,
  ) async {
    final formState = ref.read(
      orderFormControllerProvider(widget.initialProductId),
    );
    SupplierModel? supplier;
    final formSupplierId = formState.supplierId?.trim();
    for (final item in suppliers) {
      if (item.id.trim() == formSupplierId) {
        supplier = item;
        break;
      }
    }
    final productNames = {
      for (final product in products)
        if (product.id.trim().isNotEmpty) product.id.trim(): product.name,
    };
    final inputs = formState.items.map((item) {
      final id = item.productId?.trim() ?? '';
      return OrderCreateItemInput(
        productId: id,
        productName: productNames[id] ?? '',
        quantity: num.tryParse(item.quantityText.trim()) ?? 0,
        supplierId: item.supplierId?.trim(),
      );
    }).toList();

    final orderId = await ref
        .read(orderCreateControllerProvider.notifier)
        .createOrder(
          companyId: companyId,
          supplierId: supplier?.id.trim(),
          supplierName: supplier?.name,
          comment: formState.comment,
          items: inputs,
        );
    if (orderId == null || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Order created')));
    Navigator.pop(context);
  }

}

String _displayActor(String? actorName, String? actorId) {
  final normalizedName = (actorName ?? '').trim();
  if (normalizedName.isNotEmpty) {
    return normalizedName;
  }
  final normalizedId = (actorId ?? '').trim();
  if (normalizedId.isNotEmpty) {
    return normalizedId;
  }
  return 'Unknown';
}
