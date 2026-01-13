part of '../../app.dart';

// TODO: Move staff management flows into StaffRepository-backed providers.
// TODO: Introduce a permission service/provider to gate staff actions and filter data accordingly.
// TODO: Add staff-specific quick actions (e.g., "Low stock" alerts, quick notes).
// TODO: Consider dedicated staff-only Inventory/Orders screens instead of reusing owner views.

class StaffHomeScreen extends ConsumerWidget {
  const StaffHomeScreen({super.key});

  static const String routeName = '/staff-home';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(staffPermissionsProvider);
    final currentIndex = ref.watch(staffNavIndexProvider);

    final tabs = <_StaffTab>[
      _StaffTab(
        label: 'Inventory',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory,
        builder: (_) {
          if (!permissions.canViewInventory) {
            return const _StaffRestrictedMessage(
              message: 'Inventory access is not enabled for your role.',
            );
          }
          return InventoryScreen(
            allowEdit: permissions.canEditInventory,
            allowOrder: permissions.canCreateOrders,
          );
        },
      ),
      _StaffTab(
        label: 'Orders',
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long,
        builder: (_) => OrdersScreen(
          allowCreate: permissions.canCreateOrders,
          allowStatusChanges: permissions.canUpdateOrderStatus,
        ),
      ),
      _StaffTab(
        label: 'Notes',
        icon: Icons.note_outlined,
        selectedIcon: Icons.note,
        builder: (_) => const NotesScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Home'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOutStaff();
              ref.read(activeCompanyIdProvider.notifier).state = null;
              ref.read(staffSessionProvider.notifier).state = null;
              if (!context.mounted) return;
              context.goNamed(RoleSelectionScreen.routeName);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: [
          for (final tab in tabs) tab.builder(context),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) =>
            ref.read(staffNavIndexProvider.notifier).state = index,
        destinations: [
          for (final tab in tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.selectedIcon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}

class _StaffTab {
  const _StaffTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.builder,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final WidgetBuilder builder;
}

class _StaffRestrictedMessage extends StatelessWidget {
  const _StaffRestrictedMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class StaffListScreen extends ConsumerWidget {
  const StaffListScreen({super.key});

  static const String routeName = '/staff-list';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyId = ref.watch(activeCompanyIdProvider);
    if (companyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Staff')),
        body: const Center(child: Text('Select a company first.')),
      );
    }

    final staffAsync = ref.watch(staffStreamProvider(companyId));
    final companyAsync = ref.watch(companyDocStreamProvider(companyId));

    return Scaffold(
      appBar: AppBar(title: const Text('Staff')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: companyAsync.maybeWhen(
              data: (c) => Card(
                child: ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: const Text('Company Code'),
                  subtitle: Text(c?.companyCode ?? 'Unavailable'),
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ),
          Expanded(
            child: staffAsync.when(
              data: (staff) {
                if (staff.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.people_outline, size: 48),
                          const SizedBox(height: 12),
                          const Text(
                            'No staff yet. Add your first staff member.',
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: staff.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final user = staff[index];
                    return Dismissible(
                      key: ValueKey(user.id),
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
                                title: const Text('Remove staff?'),
                                content: Text(
                                  'Are you sure you want to remove ${user.name}? This will revoke their access.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text('Remove'),
                                  ),
                                ],
                              ),
                            ) ??
                            false;
                      },
                      onDismissed: (_) async {
                        await FirebaseFirestore.instance
                            .collection('companies')
                            .doc(companyId)
                            .collection('users')
                            .doc(user.id)
                            .delete();
                      },
                      child: ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(user.name),
                        subtitle: Text('PIN: ${user.pin}'),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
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
                      Text('Failed to load staff.\n$e'),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () =>
                            ref.refresh(staffStreamProvider(companyId)),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.pushNamed(AddStaffScreen.routeName),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AddStaffScreen extends ConsumerStatefulWidget {
  const AddStaffScreen({super.key});

  static const String routeName = '/add-staff';

  @override
  ConsumerState<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends ConsumerState<AddStaffScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _pinController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _pinController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _generatePin() {
    final rnd =
        (1000 + (DateTime.now().millisecondsSinceEpoch % 9000)).toString();
    setState(() {
      _pinController.text = rnd;
    });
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
      final name = _nameController.text.trim();
      final pin = _pinController.text.trim();

      final existing = await FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .collection('users')
          .where('pin', isEqualTo: pin)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        _showError('PIN already in use. Choose another.');
        setState(() => _isSaving = false);
        return;
      }

      await FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .collection('users')
          .add({
        'name': name,
        'pin': pin,
        'active': true,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Staff member added. Share code + PIN ($pin).')),
      );
      Navigator.pop(context);
    } catch (e) {
      _showError('Failed to add staff: $e');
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
    return Scaffold(
      appBar: AppBar(title: const Text('Add Staff')),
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
                  labelText: 'Employee Name',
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
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _pinController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'PIN (4 digits)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final v = value?.trim() ?? '';
                        if (v.isEmpty) return 'PIN is required';
                        if (!RegExp(r'^\\d{4}$').hasMatch(v)) {
                          return 'Enter a 4-digit PIN';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _generatePin,
                    child: const Text('Generate'),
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
