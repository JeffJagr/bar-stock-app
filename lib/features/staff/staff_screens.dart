part of '../../app.dart';

// TODO: Consider dedicated staff-only Inventory/Orders screens instead of reusing owner views.

class StaffHomeScreen extends ConsumerWidget {
  const StaffHomeScreen({super.key});

  static const String routeName = '/staff-home';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(staffNavIndexProvider);
    final companyId = ref.watch(activeCompanyIdProvider);
    final canViewInventory =
        ref.watch(permissionCheckProvider(PermissionAction.viewInventory));
    final canCreateNotes =
        ref.watch(permissionCheckProvider(PermissionAction.createNotes));
    final companyLogo = companyId == null
        ? null
        : ref.watch(companyStreamProvider(companyId)).maybeWhen(
              data: (company) => company?.logoUrl,
              orElse: () => null,
            );

    if (companyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Staff Home')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.info_outline, size: 48),
              const SizedBox(height: 12),
              const Text('Select a company to continue'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () =>
                    context.pushNamed(RoleSelectionScreen.routeName),
                child: const Text('Back to Login'),
              ),
            ],
          ),
        ),
      );
    }
    final hasOpenOrders = ref.watch(hasOpenOrdersProvider(companyId)).maybeWhen(
          data: (value) => value,
          orElse: () => false,
        );

    final tabs = <_StaffTab>[
      _StaffTab(
        label: 'Quick',
        icon: Icons.flash_on_outlined,
        selectedIcon: Icons.flash_on,
        builder: (_) => _StaffQuickActions(
          canViewInventory: canViewInventory,
          canCreateNotes: canCreateNotes,
        ),
      ),
      _StaffTab(
        label: 'Inventory',
        icon: Icons.inventory_2_outlined,
        selectedIcon: Icons.inventory,
        builder: (_) => const StaffInventoryScreen(),
      ),
      _StaffTab(
        label: 'Orders',
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long,
        builder: (_) => const StaffOrdersScreen(),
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
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: _CompanyLogoAvatar(
            logoUrl: companyLogo,
            fallbackText: 'Staff',
          ),
        ),
        title: const Text('Staff Home'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'leave') {
                await _leaveCompany(context, ref);
                return;
              }
              await _signOut(context, ref);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'leave',
                child: Text('Leave Company'),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text('Sign out'),
              ),
            ],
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
          NavigationDestination(
            icon: Icon(tabs[0].icon),
            selectedIcon: Icon(tabs[0].selectedIcon),
            label: tabs[0].label,
          ),
          NavigationDestination(
            icon: Icon(tabs[1].icon),
            selectedIcon: Icon(tabs[1].selectedIcon),
            label: tabs[1].label,
          ),
          NavigationDestination(
            icon: hasOpenOrders
                ? Badge(child: Icon(tabs[2].icon))
                : Icon(tabs[2].icon),
            selectedIcon: hasOpenOrders
                ? Badge(child: Icon(tabs[2].selectedIcon))
                : Icon(tabs[2].selectedIcon),
            label: tabs[2].label,
          ),
          NavigationDestination(
            icon: Icon(tabs[3].icon),
            selectedIcon: Icon(tabs[3].selectedIcon),
            label: tabs[3].label,
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    await ref.read(authRepositoryProvider).signOutStaff();
    ref.read(activeCompanyIdProvider.notifier).clearActiveCompany();
    ref.read(staffSessionProvider.notifier).state = null;
    if (!context.mounted) return;
    context.goNamed(RoleSelectionScreen.routeName);
  }

  Future<void> _leaveCompany(BuildContext context, WidgetRef ref) async {
    final session = ref.read(staffSessionProvider);
    final companyId = ref.read(activeCompanyIdProvider);
    if (session == null || companyId == null) {
      await _signOut(context, ref);
      return;
    }

    final confirm = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Leave Company'),
            content: const Text(
              'This will remove your access. You will need a new invite/PIN to return.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Leave'),
              ),
            ],
          ),
        ) ??
        false;
    if (!context.mounted) return;
    if (!confirm) return;

    try {
      await ref.read(staffRepositoryProvider).deactivateStaff(
            companyId: companyId,
            staffUserId: session.staffUserId,
          );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to leave company: $e')),
      );
      return;
    }
    if (!context.mounted) return;
    await _signOut(context, ref);
  }
}

class StaffInventoryScreen extends ConsumerWidget {
  const StaffInventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(staffPermissionsProvider);
    if (!permissions.canViewInventory) {
      return const _StaffRestrictedMessage(
        message: 'Inventory access is not enabled for your role.',
      );
    }
    return InventoryScreen(
      allowEdit: permissions.canAdjustQuantities,
      allowOrder: permissions.canCreateOrders,
      allowProductEdit: permissions.canEditProducts,
    );
  }
}

class StaffOrdersScreen extends ConsumerWidget {
  const StaffOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = ref.watch(staffPermissionsProvider);
    return OrdersScreen(
      allowCreate: permissions.canCreateOrders,
      allowStatusChanges:
          permissions.canConfirmOrders || permissions.canReceiveOrders,
    );
  }
}

class _StaffQuickActions extends ConsumerWidget {
  const _StaffQuickActions({
    required this.canViewInventory,
    required this.canCreateNotes,
  });

  final bool canViewInventory;
  final bool canCreateNotes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final companyId = ref.watch(activeCompanyIdProvider);
    if (companyId == null) {
      return const _StaffRestrictedMessage(
        message: 'Select a company to view quick actions.',
      );
    }

    final lowStockAsync = ref.watch(lowStockItemsProvider(companyId));
    final lowStockCount = lowStockAsync.maybeWhen(
      data: (items) => items.length,
      orElse: () => 0,
    );
    final staffName = ref.watch(staffMemberProvider).maybeWhen(
          data: (staff) => staff?.name,
          orElse: () => null,
        );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.warning_amber_rounded),
            title: const Text('Low Stock Items'),
            subtitle: lowStockAsync.when(
              data: (_) => Text('$lowStockCount items need attention'),
              loading: () => const Text('Checking inventory...'),
              error: (e, _) => Text('Unable to load: $e'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: canViewInventory
                ? () {
                    ref.read(staffNavIndexProvider.notifier).state = 1;
                  }
                : null,
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.note_add_outlined),
            title: const Text('Add Note'),
            subtitle:
                const Text('Create a quick note for your team'),
            trailing: const Icon(Icons.chevron_right),
            onTap: canCreateNotes
                ? () => _openNoteEditor(
                      context,
                      companyId: companyId,
                      canDelete: false,
                    )
                : null,
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.notes),
            title: const Text('My Mentions'),
            subtitle:
                const Text('Jump to notes where you are mentioned'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ref.read(staffNavIndexProvider.notifier).state = 3;
              final name = staffName?.trim() ?? '';
              if (name.isNotEmpty) {
                ref.read(notesSearchQueryProvider.notifier).state = name;
              } else {
                ref.read(notesSearchQueryProvider.notifier).state = '';
              }
              ref.read(showDoneNotesProvider.notifier).state = true;
              ref.read(notesSelectedTagProvider.notifier).state = null;
            },
          ),
        ),
      ],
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
    final canManageStaff =
        ref.watch(permissionCheckProvider(PermissionAction.manageStaff));
    if (companyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Staff')),
        body: const Center(child: Text('Select a company first.')),
      );
    }

    final staffAsync = ref.watch(staffMembersProvider(companyId));
    final companyAsync = ref.watch(companyStreamProvider(companyId));

    return Scaffold(
      appBar: AppBar(title: const Text('Staff')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: companyAsync.maybeWhen(
              data: (company) => Card(
                child: ListTile(
                  leading: const Icon(Icons.qr_code_2),
                  title: const Text('Company Code'),
                  subtitle: Text(company?.companyCode ?? 'Unavailable'),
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
                    final roleLabel =
                        (user.role ?? 'staff').trim().isEmpty ? 'staff' : user.role!;
                    return Dismissible(
                      key: ValueKey(user.id),
                      direction: canManageStaff
                          ? DismissDirection.endToStart
                          : DismissDirection.none,
                      background: Container(
                        color: Colors.redAccent,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: canManageStaff
                          ? (_) async {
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
                            }
                          : null,
                      onDismissed: canManageStaff
                          ? (_) async {
                              await ref.read(staffRepositoryProvider).deleteStaff(
                                    companyId: companyId,
                                    staffUserId: user.id,
                                  );
                            }
                          : null,
                      child: ListTile(
                        leading: const Icon(Icons.person),
                        title: Text(user.name),
                        subtitle: Text('PIN: ${user.pin} | Role: $roleLabel'),
                        trailing: canManageStaff
                            ? PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'resetPin') {
                                    _resetPin(
                                      context,
                                      ref,
                                      companyId,
                                      user,
                                    );
                                    return;
                                  }
                                  if (value == 'permissions') {
                                    _editPermissions(
                                      context,
                                      ref,
                                      companyId,
                                      user,
                                    );
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem(
                                    value: 'permissions',
                                    child: Text('Edit Permissions'),
                                  ),
                                  PopupMenuItem(
                                    value: 'resetPin',
                                    child: Text('Reset PIN'),
                                  ),
                                ],
                              )
                            : const Icon(Icons.chevron_right),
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
                            ref.invalidate(staffMembersProvider(companyId)),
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
      floatingActionButton: canManageStaff
          ? FloatingActionButton(
              heroTag: 'staff_list_fab',
              onPressed: () => context.pushNamed(AddStaffScreen.routeName),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Future<void> _editPermissions(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    StaffUserModel user,
  ) async {
    bool adjustQuantities =
        user.permissions['adjustQuantities'] ??
        user.permissions['canEditInventory'] ??
        false;
    bool createOrders =
        user.permissions['createOrders'] ??
        user.permissions['canCreateOrders'] ??
        false;
    bool confirmOrders =
        user.permissions['confirmOrders'] ??
        user.permissions['canConfirmOrders'] ??
        user.permissions['canUpdateOrderStatus'] ??
        false;
    bool receiveOrders =
        user.permissions['receiveOrders'] ??
        user.permissions['canReceiveOrders'] ??
        user.permissions['canUpdateOrderStatus'] ??
        false;
    bool editProducts =
        user.permissions['editProducts'] ??
        user.permissions['canEditProducts'] ??
        false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Text('Permissions: ${user.name}'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SwitchListTile(
                        value: adjustQuantities,
                        onChanged: (value) =>
                            setState(() => adjustQuantities = value),
                        title: const Text('Adjust quantities'),
                      ),
                      SwitchListTile(
                        value: createOrders,
                        onChanged: (value) =>
                            setState(() => createOrders = value),
                        title: const Text('Create orders / restock'),
                      ),
                      SwitchListTile(
                        value: confirmOrders,
                        onChanged: (value) =>
                            setState(() => confirmOrders = value),
                        title: const Text('Confirm orders'),
                      ),
                      SwitchListTile(
                        value: receiveOrders,
                        onChanged: (value) =>
                            setState(() => receiveOrders = value),
                        title: const Text('Receive orders'),
                      ),
                      SwitchListTile(
                        value: editProducts,
                        onChanged: (value) =>
                            setState(() => editProducts = value),
                        title: const Text('Edit products'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
    if (updated != true) return;

    final payload = <String, bool>{
      'adjustQuantities': adjustQuantities,
      'createOrders': createOrders,
      'confirmOrders': confirmOrders,
      'receiveOrders': receiveOrders,
      'editProducts': editProducts,
      // Legacy keys for compatibility with existing clients/rules.
      'canEditInventory': adjustQuantities,
      'canCreateOrders': createOrders,
      'canConfirmOrders': confirmOrders,
      'canReceiveOrders': receiveOrders,
      'canUpdateOrderStatus': confirmOrders || receiveOrders,
      'canEditProducts': editProducts,
    };

    try {
      await ref.read(staffRepositoryProvider).updateStaffPermissions(
            companyId: companyId,
            staffUserId: user.id,
            permissions: payload,
            updatedByUserId: FirebaseAuth.instance.currentUser?.uid,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permissions updated')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update permissions: $e')),
      );
    }
  }

  Future<void> _resetPin(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    StaffUserModel user,
  ) async {
    final newPin = await _promptResetPin(context, user.name);
    if (newPin == null) return;

    final resetBy = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (resetBy.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to reset PINs.')),
      );
      return;
    }

    try {
      await ref.read(staffRepositoryProvider).resetStaffPin(
            companyId: companyId,
            staffUserId: user.id,
            newPin: newPin,
            resetByUserId: resetBy,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PIN reset to $newPin for ${user.name}.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to reset PIN: $e')),
      );
    }
  }

  Future<String?> _promptResetPin(
    BuildContext context,
    String staffName,
  ) async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Reset PIN'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Set a new 4-digit PIN for $staffName.'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'New PIN',
                      border: const OutlineInputBorder(),
                      errorText: errorText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        final pin =
                            (1000 + (DateTime.now().millisecondsSinceEpoch % 9000))
                                .toString();
                        controller.text = pin;
                        setState(() => errorText = null);
                      },
                      child: const Text('Generate'),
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
                    final error = Validators.pin(
                      controller.text,
                      length: 4,
                      message: 'Enter a 4-digit PIN',
                    );
                    if (error != null) {
                      setState(() => errorText = error);
                      return;
                    }
                    Navigator.pop(dialogContext, controller.text.trim());
                  },
                  child: const Text('Reset'),
                ),
              ],
            );
          },
        );
      },
    );
    disposeControllerLater(controller);
    return result;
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
      final pin = _pinController.text.trim();

      await ref.read(staffRepositoryProvider).addStaff(
            companyId: companyId,
            name: name,
            pin: pin,
          );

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
                        return Validators.pin(
                          value,
                          length: 4,
                          message: 'Enter a 4-digit PIN',
                        );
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

