// ignore_for_file: library_private_types_in_public_api

part of '../../app.dart';

// TODO: Migrate AddEditProductScreen to InventoryRepository + ProductModel/InventoryModel.
// TODO: Add a dedicated restock screen using QuantitySlider for transfers.

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({
    super.key,
    this.allowEdit = true,
    this.allowOrder = true,
  });

  static const String routeName = '/inventory';

  final bool allowEdit;
  final bool allowOrder;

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
    final productsAsync = ref.watch(inventoryProductsProvider(companyId));
    final inventoryAsync = ref.watch(inventoryMapProvider(companyId));

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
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
                    onSelectionChanged: (selection) => ref
                        .read(inventoryViewProvider.notifier)
                        .state = selection.first,
                  ),
                ],
              ),
            ),
            Expanded(
              child: productsAsync.when(
                data: (products) {
                  return inventoryAsync.when(
                    data: (inventoryMap) {
                      final merged = products.map((product) {
                        final inv = inventoryMap[product.id] ??
                            InventoryModel(
                              id: product.id,
                              companyId: companyId,
                              productId: product.id,
                              barQty: 0,
                              warehouseQty: 0,
                              thresholdBar: product.threshold,
                              thresholdWarehouse: product.threshold,
                            );
                        return InventoryItem(
                          product: product,
                          inventory: inv,
                        );
                      }).toList()
                        ..sort((a, b) {
                          final cat =
                              a.product.category.compareTo(b.product.category);
                          if (cat != 0) return cat;
                          return a.product.name.compareTo(b.product.name);
                        });

                      if (merged.isEmpty) {
                        return const Center(
                          child:
                              Text('No products found. Add your first product.'),
                        );
                      }

                      final tiles = <Widget>[];
                      String? currentCategory;
                      for (final item in merged) {
                        if (currentCategory != item.product.category) {
                          currentCategory = item.product.category;
                          tiles.add(
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 12,
                              ),
                              child: Text(
                                currentCategory,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          );
                        }
                        tiles.add(_InventoryTile(
                          item: item,
                          viewMode: viewMode,
                          allowEdit: allowEdit,
                          allowOrder: allowOrder,
                          onRestock: () => _restockFromWarehouse(
                            context,
                            ref,
                            companyId,
                            item,
                          ),
                          onOrder: () => _showPending(context, 'Order'),
                        ));
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: tiles.length,
                        itemBuilder: (context, index) => tiles[index],
                      );
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, _) => _InventoryError(
                      message: e.toString(),
                      onRetry: () =>
                          ref.refresh(inventoryMapProvider(companyId)),
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => _InventoryError(
                  message: e.toString(),
                  onRetry: () =>
                      ref.refresh(inventoryProductsProvider(companyId)),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: allowEdit
          ? FloatingActionButton(
              onPressed: () => context.pushNamed(AddEditProductScreen.routeName),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  void _showPending(BuildContext context, String action) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$action action coming soon')),
    );
  }

  Future<void> _restockFromWarehouse(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    InventoryItem item,
  ) async {
    final qty = await _promptRestockQuantity(context, item);
    if (qty == null) return;

    try {
      await ref.read(inventoryRepositoryProvider).transferWarehouseToBar(
            companyId: companyId,
            productId: item.product.id,
            quantity: qty,
          );
      // TODO: Log restock event to inventory history.

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Restock completed')),
      );
    } on StateError catch (e) {
      if (!context.mounted) return;
      _showError(context, e.message);
    } on FirebaseException catch (e) {
      if (!context.mounted) return;
      _showError(context, e.message ?? 'Failed to restock. Please try again.');
    } catch (_) {
      if (!context.mounted) return;
      _showError(context, 'Failed to restock. Please try again.');
    }
  }

  Future<num?> _promptRestockQuantity(
    BuildContext context,
    InventoryItem item,
  ) async {
    final controller = TextEditingController();
    return showDialog<num?>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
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
                  TextField(
                    controller: controller,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Quantity to move',
                      errorText: errorText,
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
                  onPressed: () {
                    final value = num.tryParse(controller.text.trim());
                    if (value == null || value <= 0) {
                      setState(() => errorText = 'Enter a positive number');
                      return;
                    }
                    if (value > item.inventory.warehouseQty) {
                      setState(
                        () => errorText = 'Cannot exceed warehouse quantity',
                      );
                      return;
                    }
                    Navigator.pop<num?>(dialogContext, value);
                  },
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showError(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _InventoryTile extends StatelessWidget {
  const _InventoryTile({
    required this.item,
    required this.viewMode,
    required this.allowEdit,
    required this.allowOrder,
    required this.onRestock,
    required this.onOrder,
  });

  final InventoryItem item;
  final InventoryViewMode viewMode;
  final bool allowEdit;
  final bool allowOrder;
  final VoidCallback onRestock;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final barQty = item.inventory.barQty;
    final warehouseQty = item.inventory.warehouseQty;
    final isBarView = viewMode == InventoryViewMode.bar;
    final mainQty = isBarView ? barQty : warehouseQty;
    final secondaryQty = isBarView ? warehouseQty : barQty;

    final mainLabel = isBarView ? 'Bar' : 'Warehouse';
    final secondaryLabel = isBarView ? 'Wh' : 'Bar';

    final isLow = item.isLow(viewMode);
    final canRestock = isBarView && allowEdit;
    final canOrder = !isBarView && allowOrder;

    return Card(
      child: ListTile(
        leading: Icon(
          Icons.local_drink,
          color: isLow ? Colors.redAccent : null,
        ),
        title: Text(item.product.name),
        subtitle: Text(
          '$mainLabel: $mainQty | $secondaryLabel: $secondaryQty',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLow)
              const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
            const SizedBox(width: 8),
            if (canRestock)
              IconButton(
                tooltip: 'Restock from warehouse',
                onPressed: onRestock,
                icon: const Icon(Icons.download),
              )
            else if (canOrder)
              IconButton(
                tooltip: 'Create supplier order',
                onPressed: onOrder,
                icon: const Icon(Icons.add_shopping_cart),
              ),
          ],
        ),
      ),
    );
  }
}

class _InventoryError extends StatelessWidget {
  const _InventoryError({
    required this.message,
    required this.onRetry,
  });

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
  const AddEditProductScreen({
    super.key,
    this.product,
    this.inventory,
  });

  static const String routeName = '/add-edit-product';

  final _Product? product;
  final _ProductInventory? inventory;

  bool get isEditing => product != null;

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _barQtyController;
  late final TextEditingController _warehouseQtyController;
  late final TextEditingController _barThresholdController;
  late final TextEditingController _warehouseThresholdController;
  String? _selectedSupplierId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.product?.name ?? '');
    _categoryController =
        TextEditingController(text: widget.product?.category ?? '');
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
      text: (widget.inventory?.thresholdWarehouse ??
              widget.product?.threshold ??
              0)
          .toString(),
    );
    _selectedSupplierId = widget.product?.supplierId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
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

    final companyId = ref.read(activeCompanyIdProvider);
    if (companyId == null) {
      _showError('No active company selected.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      final name = _nameController.text.trim();
      final category = _categoryController.text.trim();
      final barQty = _parseNum(_barQtyController.text);
      final warehouseQty = _parseNum(_warehouseQtyController.text);
      final thresholdBar = _parseNum(_barThresholdController.text);
      final thresholdWarehouse = _parseNum(_warehouseThresholdController.text);

      final productsRef = firestore
          .collection('companies')
          .doc(companyId)
          .collection('products');
      final inventoryRef = firestore
          .collection('companies')
          .doc(companyId)
          .collection('inventory');

      final isEditing = widget.isEditing;
      final productId = isEditing ? widget.product!.id : productsRef.doc().id;

      final productDoc = productsRef.doc(productId);
      final inventoryDoc = inventoryRef.doc(productId);

      final productData = {
        'name': name,
        'category': category.isEmpty ? 'Uncategorized' : category,
        'supplier': null,
        'supplierId': _selectedSupplierId,
        'threshold': thresholdBar,
      };

      final inventoryData = {
        'barQty': barQty,
        'warehouseQty': warehouseQty,
        'thresholdBar': thresholdBar,
        'thresholdWarehouse': thresholdWarehouse,
      };

      if (isEditing) {
        batch.update(productDoc, productData);
        batch.update(inventoryDoc, inventoryData);
      } else {
        batch.set(productDoc, productData);
        batch.set(inventoryDoc, inventoryData);
      }

      await batch.commit();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product saved')),
      );
      Navigator.pop(context);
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.isEditing;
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
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
              ),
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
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
