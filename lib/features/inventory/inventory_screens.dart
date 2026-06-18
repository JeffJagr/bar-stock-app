// ignore_for_file: library_private_types_in_public_api

part of '../../app.dart';

// TODO: Move AddEditProductScreen form state into Riverpod for consistency.

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({
    super.key,
    this.allowEdit = true,
    this.allowOrder = true,
    this.allowProductEdit = true,
  });

  static const String routeName = '/inventory';

  final bool allowEdit;
  final bool allowOrder;
  final bool allowProductEdit;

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
            const Text('Select a company to view inventory'),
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

    final viewMode = ref.watch(inventoryViewProvider);
    final listFilter = ref.watch(inventoryListFilterProvider);
    final searchQuery = ref
        .watch(inventorySearchQueryProvider)
        .trim()
        .toLowerCase();
    final canRestockPermission = ref.watch(
      permissionCheckProvider(PermissionAction.restockInventory),
    );
    final activeOrderStatusByProduct = ref.watch(
      activeOrderStatusByProductProvider(companyId),
    );
    final companyAsync = ref.watch(companyStreamProvider(companyId));
    final categoryColors = companyAsync.maybeWhen(
      data: (company) => company?.categoryColors ?? const <String, int>{},
      orElse: () => const <String, int>{},
    );
    final showLowOnly = listFilter == InventoryListFilter.lowOnly;
    final showMarkedOnly = listFilter == InventoryListFilter.markedOnly;
    final lowOnlyAsync = showLowOnly
        ? ref.watch(
            inventoryLowStatusItemsProvider(
              _LowStatusInventoryKey(
                companyId: companyId,
                viewMode: viewMode,
                includeOrdered: false,
              ),
            ),
          )
        : const AsyncData<List<InventoryItem>>(<InventoryItem>[]);
    final markedOnlyAsync = showMarkedOnly
        ? ref.watch(
            inventoryMarkedItemsProvider(
              _MarkedInventoryKey(companyId: companyId, viewMode: viewMode),
            ),
          )
        : const AsyncData<List<InventoryItem>>(<InventoryItem>[]);
    final productsAsync = showLowOnly || showMarkedOnly
        ? const AsyncData<List<ProductModel>>(<ProductModel>[])
        : ref.watch(inventoryProductsProvider(companyId));
    final inventoryAsync = showLowOnly || showMarkedOnly
        ? const AsyncData<Map<String, InventoryModel>>(<String, InventoryModel>{})
        : ref.watch(inventoryMapProvider(companyId));

    AsyncValue<List<InventoryItem>> itemsAsync;
    if (showLowOnly) {
      itemsAsync = lowOnlyAsync;
    } else if (showMarkedOnly) {
      itemsAsync = markedOnlyAsync;
    } else if (productsAsync.isLoading || inventoryAsync.isLoading) {
      itemsAsync = const AsyncLoading<List<InventoryItem>>();
    } else if (productsAsync.hasError) {
      itemsAsync = AsyncValue.error(
        productsAsync.error!,
        productsAsync.stackTrace ?? StackTrace.current,
      );
    } else if (inventoryAsync.hasError) {
      itemsAsync = AsyncValue.error(
        inventoryAsync.error!,
        inventoryAsync.stackTrace ?? StackTrace.current,
      );
    } else {
      final products = productsAsync.value ?? const <ProductModel>[];
      final inventoryMap =
          inventoryAsync.value ?? const <String, InventoryModel>{};
      final merged = products.map((product) {
        final inv =
            inventoryMap[product.id] ??
            InventoryModel(
              id: product.id,
              companyId: companyId,
              productId: product.id,
              barQty: 0,
              warehouseQty: 0,
              onOrderQty: 0,
              thresholdBar: product.threshold,
              thresholdWarehouse: product.threshold,
            );
        return InventoryItem(product: product, inventory: inv);
      }).toList()
        ..sort((a, b) {
          final cat = a.product.category.compareTo(b.product.category);
          if (cat != 0) return cat;
          return a.product.name.compareTo(b.product.name);
        });
      itemsAsync = AsyncValue.data(merged);
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Inventory',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      SegmentedButton<InventoryViewMode>(
                        segments: const [
                          ButtonSegment(
                            value: InventoryViewMode.bar,
                            icon: Icon(Icons.local_bar_outlined),
                            label: Text('Bar'),
                          ),
                          ButtonSegment(
                            value: InventoryViewMode.warehouse,
                            icon: Icon(Icons.warehouse_outlined),
                            label: Text('Warehouse'),
                          ),
                        ],
                        selected: {viewMode},
                        onSelectionChanged: (selection) =>
                            ref.read(inventoryViewProvider.notifier).state =
                                selection.first,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search by product or group',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onChanged: (value) =>
                        ref.read(inventorySearchQueryProvider.notifier).state =
                            value,
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SegmentedButton<InventoryListFilter>(
                      segments: const [
                        ButtonSegment(
                          value: InventoryListFilter.all,
                          icon: Icon(Icons.grid_view_rounded),
                          label: Text('All'),
                        ),
                        ButtonSegment(
                          value: InventoryListFilter.lowOnly,
                          icon: Icon(Icons.warning_amber_rounded),
                          label: Text('Low products'),
                        ),
                        ButtonSegment(
                          value: InventoryListFilter.markedOnly,
                          icon: Icon(Icons.push_pin_outlined),
                          label: Text('Marked'),
                        ),
                      ],
                      selected: {listFilter},
                      onSelectionChanged: (selection) => ref
                          .read(inventoryListFilterProvider.notifier)
                          .state = selection.first,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: itemsAsync.when(
                data: (items) {
                  final filtered = searchQuery.isEmpty
                      ? items
                      : items.where((item) {
                          final name = item.product.name.toLowerCase();
                          final group = item.product.category.toLowerCase();
                          return name.contains(searchQuery) ||
                              group.contains(searchQuery);
                        }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        showLowOnly
                            ? 'No low products found for this section.'
                            : (showMarkedOnly
                                  ? 'No marked products found for this section.'
                                  : 'No products match your search.')
                            ,
                      ),
                    );
                  }

                  final grouped = <String, List<InventoryItem>>{};
                  for (final item in filtered) {
                    grouped.putIfAbsent(
                      item.product.category.trim().isEmpty
                          ? 'Uncategorized'
                          : item.product.category,
                      () => <InventoryItem>[],
                    );
                    grouped[item.product.category.trim().isEmpty
                        ? 'Uncategorized'
                        : item.product.category]!.add(item);
                  }

                  final categories = grouped.keys.toList()..sort();
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 80),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: () => _exportInventorySnapshot(
                              context: context,
                              companyId: companyId,
                              viewMode: viewMode,
                              items: filtered,
                              orderStatusByProduct: activeOrderStatusByProduct,
                            ),
                            icon: const Icon(Icons.ios_share_outlined),
                            label: const Text('Export / Print / Email'),
                          ),
                        ),
                      ),
                      for (final category in categories)
                        ExpansionTile(
                          key: PageStorageKey<String>('inventory_group_$category'),
                          initiallyExpanded: true,
                          title: _GroupHeaderLabel(
                            category: category,
                            items: grouped[category]!,
                            viewMode: viewMode,
                            orderStatusByProduct: activeOrderStatusByProduct,
                            categoryColor: _resolveCategoryColor(
                              categoryColors,
                              category,
                            ),
                            allowColorEdit: allowProductEdit,
                            onEditColor: allowProductEdit
                                ? () => _editCategoryColor(
                                    context: context,
                                    ref: ref,
                                    companyId: companyId,
                                    category: category,
                                    currentColor: _resolveCategoryColor(
                                      categoryColors,
                                      category,
                                    ),
                                  )
                                : null,
                          ),
                          children: [
                            for (final item in grouped[category]!)
                              _InventoryTile(
                                item: item,
                                viewMode: viewMode,
                                orderStatus:
                                    activeOrderStatusByProduct[item.product.id],
                                allowAdjustQuantities: allowEdit,
                                allowRestock: canRestockPermission,
                                allowOrder: allowOrder,
                                allowProductEdit: allowProductEdit,
                                onRestock: () => _restockFromWarehouse(
                                  context,
                                  ref,
                                  companyId,
                                  item,
                                ),
                                onOrder: () => _openCreateOrder(
                                  context,
                                  item.product.id,
                                ),
                                onSliderSubmitted: (value) =>
                                    _applyRowSlider(
                                  context: context,
                                  ref: ref,
                                  companyId: companyId,
                                  item: item,
                                  viewMode: viewMode,
                                  value: value,
                                ),
                                onOpenActions: () => _openProductActions(
                                  context: context,
                                  ref: ref,
                                  companyId: companyId,
                                  item: item,
                                  viewMode: viewMode,
                                  allowAdjustQuantities: allowEdit,
                                  allowRestock: canRestockPermission,
                                  allowOrder: allowOrder,
                                  allowProductEdit: allowProductEdit,
                                ),
                              ),
                          ],
                        ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => _InventoryError(
                  message: e.toString(),
                  onRetry: showLowOnly
                      ? () => ref.invalidate(
                          inventoryLowStatusItemsProvider(
                            _LowStatusInventoryKey(
                              companyId: companyId,
                              viewMode: viewMode,
                              includeOrdered: false,
                            ),
                          ),
                        )
                      : showMarkedOnly
                      ? () => ref.invalidate(
                          inventoryMarkedItemsProvider(
                            _MarkedInventoryKey(
                              companyId: companyId,
                              viewMode: viewMode,
                            ),
                          ),
                        )
                      : () {
                          ref.invalidate(inventoryProductsProvider(companyId));
                          ref.invalidate(inventoryMapProvider(companyId));
                        },
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: allowProductEdit
          ? FloatingActionButton(
              heroTag: null,
              onPressed: () =>
                  context.pushNamed(AddEditProductScreen.routeName),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  void _openCreateOrder(BuildContext context, String productId) {
    context.pushNamed(OrderCreateScreen.routeName, extra: productId);
  }

  Color? _resolveCategoryColor(Map<String, int> colorMap, String category) {
    final exact = colorMap[category];
    if (exact != null) {
      return Color(exact);
    }
    final normalized = category.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final entry in colorMap.entries) {
      if (entry.key.trim().toLowerCase() == normalized) {
        return Color(entry.value);
      }
    }
    return null;
  }

  Future<void> _editCategoryColor({
    required BuildContext context,
    required WidgetRef ref,
    required String companyId,
    required String category,
    required Color? currentColor,
  }) async {
    const clearValue = -1;
    final selected = await showDialog<int?>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Color: $category'),
          content: SizedBox(
            width: 320,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final color in _inventoryCategoryPalette)
                  InkWell(
                    onTap: () => Navigator.pop(dialogContext, color.toARGB32()),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        border: Border.all(
                          color: currentColor?.toARGB32() == color.toARGB32()
                              ? Colors.black87
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, clearValue),
              child: const Text('Clear color'),
            ),
          ],
        );
      },
    );
    if (selected == null) return;

    try {
      await ref.read(companyRepositoryProvider).updateCategoryColor(
        companyId: companyId,
        category: category,
        colorValue: selected == clearValue ? null : selected,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            selected == clearValue
                ? 'Category color cleared'
                : 'Category color updated',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      _showError(context, 'Failed to update category color: $e');
    }
  }

  Future<void> _restockFromWarehouse(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    InventoryItem item,
  ) async {
    final quantity = await _promptRestockQuantity(context, item);
    if (quantity == null) return;

    final error = await ref
        .read(restockActionControllerProvider.notifier)
        .restockFromWarehouse(
          companyId: companyId,
          productId: item.product.id,
          quantity: quantity,
        );

    if (!context.mounted) return;
    if (error != null) {
      _showError(context, error);
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Stock updated')));
  }

  Future<num?> _promptRestockQuantity(
    BuildContext context,
    InventoryItem item,
  ) async {
    final maxQty = item.inventory.warehouseQty;
    final initialQty = maxQty > 0 ? 1.0 : 0.0;
    final selectedQty = await showDialog<num?>(
      context: context,
      builder: (dialogContext) {
        double selectedQty = initialQty;
        return StatefulBuilder(
          builder: (context, setState) {
            final canConfirm = selectedQty > 0;
            return AlertDialog(
              title: Text('Restock ${item.product.name}'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bar: ${item.inventory.barQty} | Warehouse: ${item.inventory.warehouseQty}',
                  ),
                  const SizedBox(height: 12),
                  QuantitySlider(
                    value: selectedQty,
                    min: 0,
                    max: maxQty.toDouble(),
                    step: 1,
                    label: 'Move to bar',
                    onChanged: (value) {
                      setState(() {
                        selectedQty = value;
                      });
                    },
                  ),
                  if (maxQty <= 0)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'No warehouse stock available.',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                    ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: canConfirm
                      ? () => Navigator.pop<num?>(dialogContext, selectedQty)
                      : null,
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        );
      },
    );
    if (selectedQty == null) return null;
    return selectedQty;
  }

  Future<bool> _applyRowSlider({
    required BuildContext context,
    required WidgetRef ref,
    required String companyId,
    required InventoryItem item,
    required InventoryViewMode viewMode,
    required num value,
  }) async {
    final applyMode = await _promptSliderApplyMode(context);
    if (applyMode == null) {
      return false;
    }

    final forBar = viewMode == InventoryViewMode.bar;
    final normalizedValue = value < 0 ? 0 : value;
    final previousQty = forBar ? item.inventory.barQty : item.inventory.warehouseQty;
    final inventoryRepo = ref.read(inventoryRepositoryProvider);
    try {
      if (applyMode == _SliderApplyMode.visual) {
        await inventoryRepo.setVisualLevel(
          companyId: companyId,
          productId: item.product.id,
          forBar: forBar,
          level: normalizedValue,
        );
        if (!context.mounted) return false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Visual marker saved')),
        );
        return true;
      }

      await inventoryRepo.setQuantityForMode(
        companyId: companyId,
        productId: item.product.id,
        forBar: forBar,
        quantity: normalizedValue,
      );
      final delta = normalizedValue - previousQty;
      if (delta != 0) {
        await inventoryRepo.logInventoryHistory(
          companyId: companyId,
          productId: item.product.id,
          action: 'slider_quantity_update',
          reason: forBar ? 'bar_slider' : 'warehouse_slider',
          barDelta: forBar ? delta : 0,
          warehouseDelta: forBar ? 0 : delta,
          meta: {'productName': item.product.name},
        );
      }
      if (!context.mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quantity updated')),
      );
      return true;
    } catch (e) {
      if (!context.mounted) return false;
      _showError(context, 'Failed to apply slider: $e');
      return false;
    }
  }

  Future<_SliderApplyMode?> _promptSliderApplyMode(BuildContext context) {
    return showDialog<_SliderApplyMode>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Apply Slider'),
        content: const Text(
          'Apply this slider to real quantity or keep as visual marker only?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, _SliderApplyMode.visual),
            child: const Text('Visual marker only'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, _SliderApplyMode.real),
            child: const Text('Update real quantity'),
          ),
        ],
      ),
    );
  }

  Future<void> _openProductActions({
    required BuildContext context,
    required WidgetRef ref,
    required String companyId,
    required InventoryItem item,
    required InventoryViewMode viewMode,
    required bool allowAdjustQuantities,
    required bool allowRestock,
    required bool allowOrder,
    required bool allowProductEdit,
  }) async {
    final isBar = viewMode == InventoryViewMode.bar;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(item.product.name),
                subtitle: Text(
                  'Bar: ${item.inventory.barQty} | Warehouse: ${item.inventory.warehouseQty}',
                ),
              ),
              if (allowAdjustQuantities)
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: const Text('Adjust quantity'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _adjustQuantity(
                      context: context,
                      ref: ref,
                      companyId: companyId,
                      item: item,
                      viewMode: viewMode,
                    );
                  },
                ),
              if (isBar && allowRestock)
                ListTile(
                  leading: const Icon(Icons.download),
                  title: const Text('Restock from warehouse'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _restockFromWarehouse(context, ref, companyId, item);
                  },
                ),
              if (!isBar && allowOrder)
                ListTile(
                  leading: const Icon(Icons.add_shopping_cart),
                  title: const Text('Create order'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _openCreateOrder(context, item.product.id);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('View details'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showProductDetails(context, item, viewMode);
                },
              ),
              if (allowProductEdit)
                ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: const Text('Edit product'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AddEditProductScreen(
                          product: item.product,
                          inventory: item.inventory,
                        ),
                      ),
                    );
                  },
                ),
              if (allowProductEdit)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: const Text(
                    'Delete product',
                    style: TextStyle(color: Colors.redAccent),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _deleteProduct(context, ref, companyId, item);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _adjustQuantity({
    required BuildContext context,
    required WidgetRef ref,
    required String companyId,
    required InventoryItem item,
    required InventoryViewMode viewMode,
  }) async {
    final forBar = viewMode == InventoryViewMode.bar;
    final currentQty = forBar ? item.inventory.barQty : item.inventory.warehouseQty;
    final controller = TextEditingController(text: currentQty.toString());
    final input = await showDialog<num?>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Adjust ${item.product.name}'),
              content: TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: forBar ? 'Bar quantity' : 'Warehouse quantity',
                  border: const OutlineInputBorder(),
                  errorText: errorText,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    final parsed = num.tryParse(controller.text.trim());
                    if (parsed == null || parsed < 0) {
                      setState(() => errorText = 'Enter a valid number >= 0');
                      return;
                    }
                    Navigator.pop(dialogContext, parsed);
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    disposeControllerLater(controller);
    if (input == null) return;

    try {
      final inventoryRepo = ref.read(inventoryRepositoryProvider);
      await inventoryRepo.setQuantityForMode(
        companyId: companyId,
        productId: item.product.id,
        forBar: forBar,
        quantity: input,
      );
      final delta = input - currentQty;
      if (delta != 0) {
        await inventoryRepo.logInventoryHistory(
          companyId: companyId,
          productId: item.product.id,
          action: 'adjustment',
          reason: forBar ? 'bar_adjustment' : 'warehouse_adjustment',
          barDelta: forBar ? delta : 0,
          warehouseDelta: forBar ? 0 : delta,
          meta: {'productName': item.product.name},
        );
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quantity updated')),
      );
    } catch (e) {
      if (!context.mounted) return;
      _showError(context, 'Failed to adjust quantity: $e');
    }
  }

  Future<void> _deleteProduct(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    InventoryItem item,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete Product'),
            content: Text('Delete ${item.product.name}? This cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;
    try {
      final inventoryRepo = ref.read(inventoryRepositoryProvider);
      await inventoryRepo.logInventoryHistory(
        companyId: companyId,
        productId: item.product.id,
        action: 'product_deleted',
        reason: 'manual_delete',
        barDelta: -(item.inventory.barQty),
        warehouseDelta: -(item.inventory.warehouseQty),
        onOrderDelta: -(item.inventory.onOrderQty ?? 0),
        meta: {'productName': item.product.name},
      );
      await inventoryRepo.deleteProduct(
        companyId: companyId,
        productId: item.product.id,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product deleted')),
      );
    } catch (e) {
      if (!context.mounted) return;
      _showError(context, 'Failed to delete product: $e');
    }
  }

  Future<void> _showProductDetails(
    BuildContext context,
    InventoryItem item,
    InventoryViewMode viewMode,
  ) {
    final stockStatus = _inventoryStatusForMode(item.inventory, viewMode);
    final badgeLabel = _inventoryBadgeLabel(stockStatus);
    final badgeColor = _inventoryBadgeColor(stockStatus);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item.product.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Group: ${item.product.category}'),
            const SizedBox(height: 8),
            Text('Bar quantity: ${item.inventory.barQty}'),
            Text('Warehouse quantity: ${item.inventory.warehouseQty}'),
            Text('On order: ${item.inventory.onOrderQty ?? 0}'),
            const SizedBox(height: 8),
            Text('Bar threshold: ${item.inventory.thresholdBar ?? item.product.threshold ?? 0}'),
            Text(
              'Warehouse threshold: '
              '${item.inventory.thresholdWarehouse ?? item.product.threshold ?? 0}',
            ),
            const SizedBox(height: 8),
            Chip(
              avatar: Icon(
                _inventoryBadgeIcon(stockStatus),
                color: badgeColor,
                size: 16,
              ),
              label: Text(badgeLabel),
              backgroundColor: badgeColor.withValues(alpha: 0.12),
              labelStyle: TextStyle(color: badgeColor),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showError(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportInventorySnapshot({
    required BuildContext context,
    required String companyId,
    required InventoryViewMode viewMode,
    required List<InventoryItem> items,
    required Map<String, String> orderStatusByProduct,
  }) async {
    if (items.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nothing to export.')),
      );
      return;
    }
    final sorted = [...items]
      ..sort((a, b) {
        final groupCompare = a.product.category.compareTo(b.product.category);
        if (groupCompare != 0) return groupCompare;
        return a.product.name.compareTo(b.product.name);
      });
    final isBarView = viewMode == InventoryViewMode.bar;
    final section = isBarView ? 'Bar' : 'Warehouse';
    final buffer = StringBuffer()
      ..write(
        _buildExportHeader(
          title: 'Inventory Snapshot',
          companyId: companyId,
          details: 'Section: $section | Items: ${sorted.length}',
        ),
      );

    String currentGroup = '';
    for (final item in sorted) {
      if (item.product.category != currentGroup) {
        currentGroup = item.product.category;
        buffer
          ..writeln()
          ..writeln('[${currentGroup.isEmpty ? 'Uncategorized' : currentGroup}]');
      }
      final markerQty = isBarView
          ? item.inventory.barUiLevel
          : item.inventory.warehouseUiLevel;
      final qty =
          markerQty ?? (isBarView ? item.inventory.barQty : item.inventory.warehouseQty);
      final threshold = item.thresholdForMode(viewMode);
      final level = _stockLevelForExport(qty, threshold);
      final otherQty = isBarView
          ? item.inventory.warehouseQty
          : item.inventory.barQty;
      final orderStatus = orderStatusByProduct[item.product.id];
      final orderLabel = orderStatus == null
          ? '-'
          : _statusLabel(orderStatus).toUpperCase();

      buffer.writeln(
        '- ${item.product.name} | $section: $qty | Other: $otherQty | '
        'OnOrder: ${item.inventory.onOrderQty ?? 0} | Stock: $level | '
        'OrderStatus: $orderLabel',
      );
    }

    await _openExportActions(
      context,
      title: 'Inventory Snapshot ($section)',
      text: buffer.toString(),
    );
  }

  String _stockLevelForExport(num qty, num threshold) {
    if (threshold <= 0) {
      return qty <= 0 ? 'CRITICAL' : 'OK';
    }
    if (qty <= (threshold * 0.4)) {
      return 'CRITICAL';
    }
    if (qty <= threshold) {
      return 'LOW';
    }
    return 'OK';
  }

  String _inventoryStatusForMode(InventoryModel inventory, InventoryViewMode mode) {
    final raw = mode == InventoryViewMode.bar
        ? inventory.barStockStatus
        : inventory.warehouseStockStatus;
    final normalized = (raw ?? '').trim().toLowerCase();
    if (normalized == 'critical' ||
        normalized == 'low' ||
        normalized == 'ordered' ||
        normalized == 'ok') {
      return normalized;
    }
    return 'ok';
  }

  String _inventoryBadgeLabel(String status) {
    switch (status) {
      case 'critical':
        return 'CRITICAL';
      case 'low':
        return 'LOW';
      case 'ordered':
        return 'ORDERED';
      case 'ok':
      default:
        return 'OK';
    }
  }

  Color _inventoryBadgeColor(String status) {
    switch (status) {
      case 'critical':
        return Colors.redAccent;
      case 'low':
        return Colors.amber.shade800;
      case 'ordered':
        return Colors.blueGrey.shade700;
      case 'ok':
      default:
        return Colors.green.shade700;
    }
  }

  IconData _inventoryBadgeIcon(String status) {
    switch (status) {
      case 'critical':
        return Icons.error_outline;
      case 'low':
        return Icons.warning_amber_rounded;
      case 'ordered':
        return Icons.local_shipping_outlined;
      case 'ok':
      default:
        return Icons.check_circle_outline;
    }
  }
}

enum _SliderApplyMode { visual, real }

const List<Color> _inventoryCategoryPalette = [
  Color(0xFF0F766E), // Deep teal
  Color(0xFF2563EB), // Cobalt
  Color(0xFF0EA5E9), // Sky
  Color(0xFF15803D), // Forest
  Color(0xFFCA8A04), // Mustard
  Color(0xFFEA580C), // Burnt orange
  Color(0xFFBE123C), // Crimson
  Color(0xFF6D28D9), // Indigo
  Color(0xFF475569), // Slate
];

class _GroupHeaderLabel extends StatelessWidget {
  const _GroupHeaderLabel({
    required this.category,
    required this.items,
    required this.viewMode,
    required this.orderStatusByProduct,
    this.categoryColor,
    this.allowColorEdit = false,
    this.onEditColor,
  });
  // TODO: Switch to precomputed group summary docs for large inventories.

  final String category;
  final List<InventoryItem> items;
  final InventoryViewMode viewMode;
  final Map<String, String> orderStatusByProduct;
  final Color? categoryColor;
  final bool allowColorEdit;
  final VoidCallback? onEditColor;

  @override
  Widget build(BuildContext context) {
    var lowCount = 0;
    var criticalCount = 0;
    var orderedCount = 0;
    for (final item in items) {
      final rawStatus = viewMode == InventoryViewMode.bar
          ? item.inventory.barStockStatus
          : item.inventory.warehouseStockStatus;
      final status = (rawStatus ?? '').trim().toLowerCase();
      if (status == 'critical') {
        criticalCount += 1;
      } else if (status == 'low') {
        lowCount += 1;
      }
      final orderStatus = (orderStatusByProduct[item.product.id] ?? '')
          .trim()
          .toLowerCase();
      final hasOpenOrder = orderStatus == 'added' || orderStatus == 'confirmed';
      if (status == 'ordered' || hasOpenOrder) {
        orderedCount += 1;
      }
    }

    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: categoryColor ?? Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            category,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (allowColorEdit && onEditColor != null)
          IconButton(
            tooltip: 'Set group color',
            onPressed: onEditColor,
            icon: const Icon(Icons.palette_outlined, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        if (criticalCount > 0)
          _GroupCountBadge(
            label: 'Critical',
            count: criticalCount,
            color: Colors.redAccent,
            icon: Icons.error_outline,
          ),
        if (lowCount > 0)
          _GroupCountBadge(
            label: 'Low',
            count: lowCount,
            color: Colors.amber.shade800,
            icon: Icons.warning_amber_rounded,
          ),
        if (orderedCount > 0)
          _GroupCountBadge(
            label: 'Ordered',
            count: orderedCount,
            color: Colors.blueGrey.shade700,
            icon: Icons.local_shipping_outlined,
          ),
      ],
    );
  }
}

class _GroupCountBadge extends StatelessWidget {
  const _GroupCountBadge({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  final String label;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Chip(
        visualDensity: VisualDensity.compact,
        avatar: Icon(icon, size: 14, color: color),
        label: Text('$label $count'),
        backgroundColor: color.withValues(alpha: 0.12),
        labelStyle: TextStyle(color: color, fontSize: 11),
      ),
    );
  }
}

class _InventoryTile extends StatefulWidget {
  const _InventoryTile({
    required this.item,
    required this.viewMode,
    this.orderStatus,
    required this.allowAdjustQuantities,
    required this.allowRestock,
    required this.allowOrder,
    required this.allowProductEdit,
    required this.onRestock,
    required this.onOrder,
    required this.onSliderSubmitted,
    required this.onOpenActions,
  });

  final InventoryItem item;
  final InventoryViewMode viewMode;
  final String? orderStatus;
  final bool allowAdjustQuantities;
  final bool allowRestock;
  final bool allowOrder;
  final bool allowProductEdit;
  final VoidCallback onRestock;
  final VoidCallback onOrder;
  final Future<bool> Function(num value) onSliderSubmitted;
  final VoidCallback onOpenActions;

  @override
  State<_InventoryTile> createState() => _InventoryTileState();
}

class _InventoryTileState extends State<_InventoryTile> {
  late double _sliderValue;
  bool _isDragging = false;

  num get _initialSliderValue {
    final isBarView = widget.viewMode == InventoryViewMode.bar;
    final marker = isBarView
        ? widget.item.inventory.barUiLevel
        : widget.item.inventory.warehouseUiLevel;
    final qty = isBarView
        ? widget.item.inventory.barQty
        : widget.item.inventory.warehouseQty;
    return marker ?? qty;
  }

  @override
  void initState() {
    super.initState();
    _sliderValue = _initialSliderValue.toDouble();
  }

  @override
  void didUpdateWidget(covariant _InventoryTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_isDragging) return;
    _sliderValue = _initialSliderValue.toDouble();
  }

  Future<void> _onSliderEnd(double value) async {
    _isDragging = false;
    final normalized = value < 0 ? 0.0 : value.roundToDouble();
    final applied = await widget.onSliderSubmitted(normalized);
    if (!mounted) return;
    if (!applied) {
      setState(() {
        _sliderValue = _initialSliderValue.toDouble();
      });
      return;
    }
    setState(() {
      _sliderValue = normalized;
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final viewMode = widget.viewMode;
    final barQty = item.inventory.barQty;
    final warehouseQty = item.inventory.warehouseQty;
    final onOrderQty = item.inventory.onOrderQty ?? 0;
    final isBarView = viewMode == InventoryViewMode.bar;
    final mainQty = isBarView ? barQty : warehouseQty;
    final markerQty = isBarView
        ? item.inventory.barUiLevel
        : item.inventory.warehouseUiLevel;
    final secondaryQty = isBarView ? warehouseQty : barQty;

    final modeStatus = _modeStatus(item.inventory, viewMode);
    final canRestock = isBarView && widget.allowAdjustQuantities && widget.allowRestock;
    final canOrder = !isBarView && widget.allowOrder;
    final normalizedOrderStatus =
        widget.orderStatus == null ? null : _normalizedStatus(widget.orderStatus!);
    final hasOpenOrder =
        normalizedOrderStatus == 'added' ||
        normalizedOrderStatus == 'confirmed';
    final hasRowActions = canRestock || canOrder || widget.allowProductEdit;
    final threshold = item.thresholdForMode(viewMode);
    double sliderMax = threshold > 0 ? (threshold * 2).toDouble() : 10.0;
    if (sliderMax < (mainQty + 5).toDouble()) {
      sliderMax = (mainQty + 5).toDouble();
    }
    if (sliderMax < (secondaryQty + 5).toDouble()) {
      sliderMax = (secondaryQty + 5).toDouble();
    }
    if (sliderMax < 10) {
      sliderMax = 10.0;
    }
    final sliderValue = _sliderValue.clamp(0.0, sliderMax).toDouble();
    final signalColor = _sliderSignalColor(sliderValue, threshold.toDouble());

    return Card(
      margin: const EdgeInsets.fromLTRB(6, 2, 6, 2),
      color: signalColor.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: signalColor.withValues(alpha: 0.38)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onOpenActions,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    isBarView
                        ? Icons.sports_bar_rounded
                        : Icons.warehouse_rounded,
                    color: signalColor,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.product.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        _InventoryStatusBadge(status: modeStatus),
                        if (hasOpenOrder)
                          _InventoryStatusBadge(
                            status: 'ordered',
                            tooltip: 'Order in progress',
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hasRowActions) ...[
                const SizedBox(height: 2),
                Wrap(
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    if (canRestock)
                      _InventoryActionIcon(
                        tooltip: 'Restock from warehouse',
                        icon: Icons.download_rounded,
                        onPressed: widget.onRestock,
                      ),
                    if (canOrder)
                      _InventoryActionIcon(
                        tooltip: 'Create supplier order',
                        icon: Icons.add_shopping_cart_rounded,
                        onPressed: widget.onOrder,
                      ),
                    if (widget.allowProductEdit)
                      _InventoryActionIcon(
                        tooltip: 'More actions',
                        icon: Icons.more_horiz,
                        onPressed: widget.onOpenActions,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 3),
              Wrap(
                spacing: 8,
                runSpacing: 2,
                children: [
                  _InventoryTinyMetric(
                    icon: Icons.sports_bar_outlined,
                    label: 'Bar',
                    value: barQty.toString(),
                  ),
                  _InventoryTinyMetric(
                    icon: Icons.warehouse_outlined,
                    label: 'Wh',
                    value: warehouseQty.toString(),
                  ),
                  _InventoryTinyMetric(
                    icon: Icons.local_shipping_outlined,
                    label: 'Ord',
                    value: onOrderQty.toString(),
                  ),
                  if (markerQty != null)
                    _InventoryTinyMetric(
                      icon: Icons.gps_fixed,
                      label: 'Mark',
                      value: markerQty.toStringAsFixed(0),
                  ),
                ],
              ),
              const SizedBox(height: 1),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: signalColor,
                  inactiveTrackColor: signalColor.withValues(alpha: 0.2),
                  overlayColor: signalColor.withValues(alpha: 0.18),
                  thumbColor: signalColor,
                  trackHeight: 4,
                ),
                child: Slider(
                  min: 0,
                  max: sliderMax,
                  divisions: sliderMax.round() > 0 ? sliderMax.round() : null,
                  value: sliderValue,
                  label: sliderValue.toStringAsFixed(0),
                  onChanged: (value) {
                    setState(() {
                      _isDragging = true;
                      _sliderValue = value;
                    });
                  },
                  onChangeEnd: _onSliderEnd,
                ),
              ),
              if (!hasRowActions)
                Text(
                  'Tap row for actions',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _modeStatus(InventoryModel inventory, InventoryViewMode mode) {
    final raw = mode == InventoryViewMode.bar
        ? inventory.barStockStatus
        : inventory.warehouseStockStatus;
    final normalized = (raw ?? '').trim().toLowerCase();
    if (normalized == 'critical' ||
        normalized == 'low' ||
        normalized == 'ordered' ||
        normalized == 'ok') {
      return normalized;
    }
    final threshold = mode == InventoryViewMode.bar
        ? (inventory.thresholdBar ?? 0)
        : (inventory.thresholdWarehouse ?? 0);
    final qty = mode == InventoryViewMode.bar ? inventory.barQty : inventory.warehouseQty;
    if (threshold > 0) {
      if (qty <= (threshold * 0.4)) return 'critical';
      if (qty <= threshold) return 'low';
      if ((inventory.onOrderQty ?? 0) > 0) return 'ordered';
      return 'ok';
    }
    return qty <= 0 ? 'critical' : 'ok';
  }

  Color _sliderSignalColor(double value, double threshold) {
    if (threshold <= 0) {
      return value <= 0 ? Colors.redAccent : Colors.green.shade700;
    }
    final criticalThreshold = threshold * 0.4;
    if (value <= criticalThreshold) {
      return Colors.redAccent;
    }
    if (value <= threshold) {
      return Colors.amber.shade800;
    }
    return Colors.green.shade700;
  }
}

class _InventoryStatusBadge extends StatelessWidget {
  const _InventoryStatusBadge({required this.status, this.tooltip});

  final String status;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final color = _badgeColor(status);
    return Tooltip(
      message: tooltip ?? _badgeLabel(status),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Icon(_badgeIcon(status), size: 14, color: color),
      ),
    );
  }

  String _badgeLabel(String status) {
    switch (status) {
      case 'critical':
        return 'CRITICAL';
      case 'low':
        return 'LOW';
      case 'ordered':
        return 'ORDERED';
      case 'ok':
      default:
        return 'OK';
    }
  }

  IconData _badgeIcon(String status) {
    switch (status) {
      case 'critical':
        return Icons.error_outline;
      case 'low':
        return Icons.warning_amber_rounded;
      case 'ordered':
        return Icons.local_shipping_outlined;
      case 'ok':
      default:
        return Icons.check_circle_outline;
    }
  }

  Color _badgeColor(String status) {
    switch (status) {
      case 'critical':
        return Colors.redAccent;
      case 'low':
        return Colors.amber.shade800;
      case 'ordered':
        return Colors.blueGrey.shade700;
      case 'ok':
      default:
        return Colors.green.shade700;
    }
  }
}

class _InventoryActionIcon extends StatelessWidget {
  const _InventoryActionIcon({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
      padding: EdgeInsets.zero,
      splashRadius: 16,
    );
  }
}

class _InventoryTinyMetric extends StatelessWidget {
  const _InventoryTinyMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            '$label:$value',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _InventoryError extends StatelessWidget {
  const _InventoryError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
            const SizedBox(height: 12),
            Text(
              'Could not load inventory.\n$message',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class AddEditProductScreen extends ConsumerStatefulWidget {
  const AddEditProductScreen({super.key, this.product, this.inventory});

  static const String routeName = '/add-edit-product';

  final ProductModel? product;
  final InventoryModel? inventory;

  bool get isEditing => product != null;

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _newCategoryController;
  late final TextEditingController _barQtyController;
  late final TextEditingController _warehouseQtyController;
  late final TextEditingController _barThresholdController;
  late final TextEditingController _warehouseThresholdController;
  String? _selectedSupplierId;
  String? _selectedCategory;
  bool _isCreatingCategory = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product?.name ?? '');
    _categoryController = TextEditingController(
      text: widget.product?.category ?? '',
    );
    _newCategoryController = TextEditingController();
    _barQtyController = TextEditingController(
      text: widget.inventory?.barQty.toString() ?? '0',
    );
    _warehouseQtyController = TextEditingController(
      text: widget.inventory?.warehouseQty.toString() ?? '0',
    );
    _barThresholdController = TextEditingController(
      text: (widget.inventory?.thresholdBar ?? widget.product?.threshold ?? 0)
          .toString(),
    );
    _warehouseThresholdController = TextEditingController(
      text:
          (widget.inventory?.thresholdWarehouse ??
                  widget.product?.threshold ??
                  0)
              .toString(),
    );
    _selectedSupplierId = widget.product?.supplierId;
    final initialCategory = _categoryController.text.trim();
    if (initialCategory.isNotEmpty &&
        initialCategory.toLowerCase() != 'uncategorized') {
      _selectedCategory = initialCategory;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _newCategoryController.dispose();
    _barQtyController.dispose();
    _warehouseQtyController.dispose();
    _barThresholdController.dispose();
    _warehouseThresholdController.dispose();
    super.dispose();
  }

  num _parseNum(String value, {num fallback = 0}) {
    return num.tryParse(value.trim()) ?? fallback;
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    if (!ref.read(isOnlineProvider)) {
      _showError('You are offline. Please reconnect and try again.');
      return;
    }

    final companyId = ref.read(activeCompanyIdProvider);
    if (companyId == null) {
      _showError('No active company selected.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final name = _nameController.text.trim();
      final customCategory = _newCategoryController.text.trim();
      final selectedCategory = _selectedCategory?.trim();
      final category = _isCreatingCategory
          ? customCategory
          : (selectedCategory?.isNotEmpty == true
                ? selectedCategory!
                : _categoryController.text.trim());
      if (_isCreatingCategory && category.isEmpty) {
        throw const InventoryValidationError('Group name is required.');
      }
      final barQty = _parseNum(_barQtyController.text);
      final warehouseQty = _parseNum(_warehouseQtyController.text);
      final thresholdBar = _parseNum(_barThresholdController.text);
      final thresholdWarehouse = _parseNum(_warehouseThresholdController.text);

      final isEditing = widget.isEditing;
      final inventoryRepo = ref.read(inventoryRepositoryProvider);
      final productId = isEditing
          ? widget.product!.id
          : inventoryRepo.newProductId(companyId);
      final now = DateTime.now();
      final supplierName = _selectedSupplierId == widget.product?.supplierId
          ? widget.product?.supplierName
          : null;
      final product = ProductModel(
        id: productId,
        name: name,
        category: category.isEmpty ? 'Uncategorized' : category,
        companyId: companyId,
        supplierId: _selectedSupplierId,
        supplierName: supplierName,
        threshold: thresholdBar,
        createdAt: isEditing ? widget.product?.createdAt : now,
        updatedAt: now,
      );
      final inventory = InventoryModel(
        id: productId,
        companyId: companyId,
        productId: productId,
        barQty: barQty,
        warehouseQty: warehouseQty,
        onOrderQty: widget.inventory?.onOrderQty ?? 0,
        thresholdBar: thresholdBar,
        thresholdWarehouse: thresholdWarehouse,
        updatedAt: now,
      );

      await inventoryRepo.saveProduct(
        companyId: companyId,
        product: product,
        inventory: inventory,
        isEditing: isEditing,
      );

      final previousBar = widget.inventory?.barQty ?? 0;
      final previousWarehouse = widget.inventory?.warehouseQty ?? 0;
      final barDelta = barQty - previousBar;
      final warehouseDelta = warehouseQty - previousWarehouse;
      if (isEditing) {
        if (barDelta != 0 || warehouseDelta != 0) {
          await inventoryRepo.logInventoryHistory(
            companyId: companyId,
            productId: productId,
            action: 'adjustment',
            reason: 'manual_edit',
            barDelta: barDelta,
            warehouseDelta: warehouseDelta,
            meta: {'productName': name},
          );
        }
      } else if (barQty != 0 || warehouseQty != 0) {
        await inventoryRepo.logInventoryHistory(
          companyId: companyId,
          productId: productId,
          action: 'initial_stock',
          reason: 'product_created',
          barDelta: barQty,
          warehouseDelta: warehouseQty,
          meta: {'productName': name},
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Product saved')));
      Navigator.pop(context);
    } on InventoryException catch (e) {
      _showError(e.message);
    } on FirebaseException catch (e) {
      _showError(e.message ?? 'Failed to save product.');
    } catch (_) {
      _showError('Failed to save product.');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  List<String> _groupOptions(List<ProductModel> products) {
    final groups = <String>{};
    for (final product in products) {
      final category = product.category.trim();
      if (category.isEmpty || category.toLowerCase() == 'uncategorized') {
        continue;
      }
      groups.add(category);
    }
    final selected = _selectedCategory?.trim();
    if (selected != null &&
        selected.isNotEmpty &&
        selected.toLowerCase() != 'uncategorized') {
      groups.add(selected);
    }
    final sorted = groups.toList()..sort();
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.isEditing;
    final companyId = ref.watch(activeCompanyIdProvider);
    final productsAsync = companyId == null
        ? const AsyncData<List<ProductModel>>(<ProductModel>[])
        : ref.watch(inventoryProductsProvider(companyId));
    final groups = _groupOptions(productsAsync.valueOrNull ?? const <ProductModel>[]);
    final selectedGroupValue = (!_isCreatingCategory &&
            _selectedCategory != null &&
            groups.contains(_selectedCategory))
        ? _selectedCategory
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Product' : 'Add Product'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if ((value ?? '').trim().isEmpty) {
                    return 'Name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: selectedGroupValue,
                decoration: const InputDecoration(
                  labelText: 'Group / Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Uncategorized'),
                  ),
                  ...groups.map(
                    (group) => DropdownMenuItem<String?>(
                      value: group,
                      child: Text(group),
                    ),
                  ),
                  const DropdownMenuItem<String?>(
                    value: '__new_group__',
                    child: Text('Add new group...'),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    if (value == '__new_group__') {
                      _isCreatingCategory = true;
                      _selectedCategory = null;
                      return;
                    }
                    _isCreatingCategory = false;
                    _selectedCategory = value;
                    _categoryController.text = value ?? '';
                  });
                },
              ),
              if (_isCreatingCategory) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _newCategoryController,
                  decoration: const InputDecoration(
                    labelText: 'New group name',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              _SupplierDropdown(
                companyId: ref.watch(activeCompanyIdProvider),
                selectedSupplierId: _selectedSupplierId,
                onChanged: (value) {
                  setState(() {
                    _selectedSupplierId = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _barQtyController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Initial Bar Qty',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _warehouseQtyController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Initial Warehouse Qty',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _barThresholdController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Bar Low Stock Threshold',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _warehouseThresholdController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Warehouse Low Stock Threshold',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: Text(_isSaving ? 'Saving...' : 'Save'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _isSaving ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
