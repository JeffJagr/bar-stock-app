// ignore_for_file: library_private_types_in_public_api

part of '../../app.dart';

class AddEditSupplierScreen extends ConsumerStatefulWidget {
  const AddEditSupplierScreen({super.key, this.supplier});

  static const String routeName = '/add-edit-supplier';

  final SupplierModel? supplier;

  bool get isEditing => supplier != null;

  @override
  ConsumerState<AddEditSupplierScreen> createState() =>
      _AddEditSupplierScreenState();
}

class _AddEditSupplierScreenState
    extends ConsumerState<AddEditSupplierScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.supplier?.name ?? '');
    _phoneController =
        TextEditingController(text: widget.supplier?.phone ?? '');
    _emailController =
        TextEditingController(text: widget.supplier?.email ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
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
      final now = DateTime.now();
      final phone = _phoneController.text.trim();
      final email = _emailController.text.trim();
      final supplier = SupplierModel(
        id: widget.supplier?.id ?? '',
        companyId: companyId,
        name: _nameController.text.trim(),
        phone: phone.isEmpty ? null : phone,
        email: email.isEmpty ? null : email,
        createdAt: widget.supplier?.createdAt ?? now,
        updatedAt: now,
      );

      final repository = ref.read(suppliersRepositoryProvider);
      final conflict = await repository.findDuplicateSupplier(
        companyId: companyId,
        supplier: supplier,
      );
      if (conflict != null) {
        _showError(conflict);
        return;
      }

      await repository.saveSupplier(
            companyId: companyId,
            supplier: supplier,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Supplier saved')),
      );
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      _showError(e.message ?? 'Failed to save supplier.');
    } catch (_) {
      _showError('Failed to save supplier.');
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
        title: Text(isEditing ? 'Edit Supplier' : 'Add Supplier'),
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
                validator: (value) =>
                    Validators.requiredField(value, message: 'Name is required'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                  border: OutlineInputBorder(),
                ),
                validator:
                    (value) => Validators.optionalPhone(value, message: 'Invalid phone'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(
                  labelText: 'Email (optional)',
                  border: OutlineInputBorder(),
                ),
                validator:
                    (value) => Validators.optionalEmail(value, message: 'Invalid email'),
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

class SuppliersScreen extends ConsumerWidget {
  const SuppliersScreen({super.key});

  static const String routeName = '/suppliers';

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
            const Text('Select a company to view suppliers'),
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

    final suppliersAsync = ref.watch(suppliersStreamProvider(companyId));

    return Scaffold(
      body: suppliersAsync.when(
        data: (suppliers) {
          if (suppliers.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.store_mall_directory_outlined, size: 48),
                    const SizedBox(height: 12),
                    const Text('No suppliers yet. Add your first supplier.'),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.pushNamed(AddEditSupplierScreen.routeName);
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Add Supplier'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: () => _exportSuppliersSnapshot(
                      context: context,
                      companyId: companyId,
                      suppliers: suppliers,
                    ),
                    icon: const Icon(Icons.ios_share_outlined),
                    label: const Text('Export / Print / Email'),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: suppliers.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final supplier = suppliers[index];
                    return Dismissible(
                      key: ValueKey(supplier.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.redAccent,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (_) async {
                        return await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Delete supplier?'),
                                content: Text(
                                  'Are you sure you want to delete ${supplier.name}?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            ) ??
                            false;
                      },
                      onDismissed: (_) async {
                        try {
                          await ref
                              .read(suppliersRepositoryProvider)
                              .deleteSupplier(
                                companyId: companyId,
                                supplierId: supplier.id,
                              );
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Failed to delete supplier: $e'),
                            ),
                          );
                        }
                      },
                      child: ListTile(
                        leading: const Icon(Icons.store),
                        title: Text(supplier.name),
                        subtitle: Text(
                          [
                            if (supplier.phone?.isNotEmpty == true)
                              supplier.phone!,
                            if (supplier.email?.isNotEmpty == true)
                              supplier.email!,
                          ].join(' | '),
                        ),
                        onTap: () {
                          context.pushNamed(
                            AddEditSupplierScreen.routeName,
                            extra: supplier,
                          );
                        },
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () {
                            context.pushNamed(
                              AddEditSupplierScreen.routeName,
                              extra: supplier,
                            );
                          },
                        ),
                      ),
                    );
                  },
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
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
                const SizedBox(height: 12),
                Text('Failed to load suppliers.\n$e'),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () =>
                      ref.invalidate(suppliersStreamProvider(companyId)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'suppliers_fab',
        onPressed: () {
          context.pushNamed(AddEditSupplierScreen.routeName);
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _exportSuppliersSnapshot({
    required BuildContext context,
    required String companyId,
    required List<SupplierModel> suppliers,
  }) async {
    if (suppliers.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nothing to export.')),
      );
      return;
    }

    final sorted = [...suppliers]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    final buffer = StringBuffer()
      ..write(
        _buildExportHeader(
          title: 'Suppliers Snapshot',
          companyId: companyId,
          details: 'Suppliers: ${sorted.length}',
        ),
      );

    for (final supplier in sorted) {
      final phone = supplier.phone?.trim().isNotEmpty == true
          ? supplier.phone!
          : '-';
      final email = supplier.email?.trim().isNotEmpty == true
          ? supplier.email!
          : '-';
      buffer.writeln('- ${supplier.name} | Phone: $phone | Email: $email');
    }

    await _openExportActions(
      context,
      title: 'Suppliers Snapshot',
      text: buffer.toString(),
    );
  }
}
