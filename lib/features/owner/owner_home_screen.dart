part of '../../app.dart';

class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  static const String routeName = '/owner-home';

  @override
  Widget build(BuildContext context) {
    return const _OwnerHomeShell();
  }
}

class _OwnerHomeShell extends ConsumerWidget {
  const _OwnerHomeShell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(ownerNavIndexProvider);
    final companyId = ref.watch(activeCompanyIdProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final user = FirebaseAuth.instance.currentUser;
    final canEditInventory = ref.watch(
      permissionCheckProvider(PermissionAction.editInventory),
    );
    final canEditProducts = ref.watch(
      permissionCheckProvider(PermissionAction.editProducts),
    );
    final canCreateOrders = ref.watch(
      permissionCheckProvider(PermissionAction.createOrders),
    );
    final canUpdateOrders = ref.watch(
      permissionCheckProvider(PermissionAction.updateOrderStatus),
    );
    final canManageSuppliers = ref.watch(
      permissionCheckProvider(PermissionAction.manageSuppliers),
    );
    final hasOpenOrders = companyId == null
        ? false
        : ref.watch(hasOpenOrdersProvider(companyId)).maybeWhen(
              data: (value) => value,
              orElse: () => false,
            );

    if (companyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Owner Home')),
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
                    context.pushNamed(CompanySelectionScreen.routeName),
                child: const Text('Choose Company'),
              ),
            ],
          ),
        ),
      );
    }

    ref.listen<CompanySwitchState>(companySwitchControllerProvider, (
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
    final companyAsync = ref.watch(companyStreamProvider(companyId));
    final companyName = companyAsync.maybeWhen(
      data: (company) => company?.name,
      orElse: () => null,
    );
    final companyLogo = companyAsync.maybeWhen(
      data: (company) => company?.logoUrl,
      orElse: () => null,
    );
    final companiesAsync = user == null
        ? const AsyncValue.data(<CompanyModel>[])
        : ref.watch(
            companyListProvider(
              _CompanyListArgs(uid: user.uid, email: user.email),
            ),
          );
    final switchState = ref.watch(companySwitchControllerProvider);
    final pages = [
      InventoryScreen(
        allowEdit: canEditInventory,
        allowOrder: canCreateOrders,
        allowProductEdit: canEditProducts,
      ),
      OrdersScreen(
        allowCreate: canCreateOrders,
        allowStatusChanges: canUpdateOrders,
      ),
      const NotesScreen(),
      canManageSuppliers
          ? const SuppliersScreen()
          : const _StaffRestrictedMessage(
              message: 'Suppliers are not available on this plan.',
            ),
      const SettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: _CompanyLogoAvatar(
            logoUrl: companyLogo,
            fallbackText: companyName ?? companyId,
          ),
        ),
        title: Text(companyName ?? companyId),
        actions: [
          companiesAsync.when(
            data: (companies) {
              if (companies.length <= 1) {
                return IconButton(
                  tooltip: 'Companies',
                  onPressed: () =>
                      context.pushNamed(CompanySelectionScreen.routeName),
                  icon: const Icon(Icons.business),
                );
              }
              return PopupMenuButton<String>(
                tooltip: 'Switch company',
                icon: const Icon(Icons.swap_horiz),
                enabled: !switchState.isLoading,
                onSelected: (selectedId) async {
                  if (selectedId == companyId) return;
                  final success = await ref
                      .read(companySwitchControllerProvider.notifier)
                      .switchCompany(selectedId);
                  if (!success || !context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Switched company')),
                  );
                },
                itemBuilder: (context) {
                  return [
                    for (final company in companies)
                      PopupMenuItem<String>(
                        value: company.id,
                        child: Row(
                          children: [
                            if (company.id == companyId)
                              const Icon(Icons.check, size: 18)
                            else
                              const SizedBox(width: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                company.name.isNotEmpty
                                    ? company.name
                                    : 'Untitled Company',
                              ),
                            ),
                          ],
                        ),
                      ),
                  ];
                },
              );
            },
            loading: () => IconButton(
              tooltip: 'Loading companies',
              onPressed: null,
              icon: const Icon(Icons.business),
            ),
            error: (error, _) => IconButton(
              tooltip: 'Companies',
              onPressed: () =>
                  context.pushNamed(CompanySelectionScreen.routeName),
              icon: const Icon(Icons.business),
            ),
          ),
          IconButton(
            tooltip: 'Company Dashboard',
            onPressed: () => context.pushNamed(OwnerDashboardScreen.routeName),
            icon: const Icon(Icons.dashboard_outlined),
          ),
          IconButton(
            tooltip: 'History',
            onPressed: () => context.pushNamed(CompanyHistoryScreen.routeName),
            icon: const Icon(Icons.history),
          ),
          if (isAdmin)
            IconButton(
              tooltip: 'Admin',
              onPressed: () => context.pushNamed(AdminCheckScreen.routeName),
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
          IconButton(
            onPressed: () async {
              await ref.read(authRepositoryProvider).signOut();
              ref.read(activeCompanyIdProvider.notifier).clearActiveCompany();
              ref.read(staffSessionProvider.notifier).state = null;
              if (!context.mounted) return;
              context.goNamed(RoleSelectionScreen.routeName);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(index: currentIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) =>
            ref.read(ownerNavIndexProvider.notifier).state = index,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: hasOpenOrders
                ? const Badge(
                    child: Icon(Icons.receipt_long_outlined),
                  )
                : const Icon(Icons.receipt_long_outlined),
            selectedIcon: hasOpenOrders
                ? const Badge(
                    child: Icon(Icons.receipt_long),
                  )
                : const Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.note_outlined),
            selectedIcon: Icon(Icons.note),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.store_mall_directory_outlined),
            selectedIcon: Icon(Icons.store),
            label: 'Suppliers',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class OwnerDashboardScreen extends ConsumerWidget {
  const OwnerDashboardScreen({super.key});

  static const String routeName = '/owner-dashboard';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Owner Dashboard')),
        body: const Center(child: Text('Sign in to view dashboard.')),
      );
    }

    final dashboardScope = ref.watch(ownerDashboardScopeProvider);
    final ownerKey = _OwnerCompaniesKey(uid: user.uid, email: user.email);
    final companiesAsync = ref.watch(
      ownerCompaniesProvider(ownerKey),
    );
    final networkSummaryAsync = ref.watch(
      ownerPortfolioSummaryProvider(ownerKey),
    );
    final networkOrdersAsync = ref.watch(
      ownerNetworkOrderStatsProvider(ownerKey),
    );
    final networkNotesAsync = ref.watch(
      ownerNetworkNoteStatsProvider(ownerKey),
    );
    final supplierNetworkAsync = ref.watch(
      ownerSupplierNetworkProvider(ownerKey),
    );
    ref.listen<CompanySwitchState>(companySwitchControllerProvider, (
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
    final isSwitching = ref.watch(companySwitchControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Owner Dashboard')),
      body: companiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 40),
                const SizedBox(height: 12),
                Text('Failed to load companies: $e', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    ref.invalidate(ownerCompaniesProvider(ownerKey));
                    ref.invalidate(ownerPortfolioSummaryProvider(ownerKey));
                    ref.invalidate(ownerNetworkOrderStatsProvider(ownerKey));
                    ref.invalidate(ownerNetworkNoteStatsProvider(ownerKey));
                    ref.invalidate(ownerSupplierNetworkProvider(ownerKey));
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (companies) {
          if (companies.isEmpty) {
            return const Center(
              child: Text('No companies found for your account.'),
            );
          }

          final showNetwork =
              dashboardScope == OwnerDashboardScope.network &&
              companies.length > 1;

          final widgets = <Widget>[
            _DashboardScopeToggle(
              enabled: companies.length > 1,
              scope: dashboardScope,
            ),
            const SizedBox(height: 12),
            if (showNetwork) ...[
              _NetworkSummaryCard(
                summaryAsync: networkSummaryAsync,
                ordersAsync: networkOrdersAsync,
                notesAsync: networkNotesAsync,
                supplierNetworkAsync: supplierNetworkAsync,
              ),
              const SizedBox(height: 16),
            ],
          ];

          if (!showNetwork) {
            for (final company in companies) {
              widgets.add(
                _OwnerCompanyCard(company: company, isSwitching: isSwitching),
              );
              widgets.add(const SizedBox(height: 12));
            }
          } else {
            widgets.add(
              Text('Companies', style: Theme.of(context).textTheme.titleMedium),
            );
            widgets.add(const SizedBox(height: 8));
            for (final company in companies) {
              widgets.add(
                _OwnerCompanyCard(
                  company: company,
                  isSwitching: isSwitching,
                  compact: true,
                ),
              );
              widgets.add(const SizedBox(height: 12));
            }
          }

          return ListView(padding: const EdgeInsets.all(16), children: widgets);
        },
      ),
    );
  }
}

class _DashboardScopeToggle extends ConsumerWidget {
  const _DashboardScopeToggle({required this.enabled, required this.scope});

  final bool enabled;
  final OwnerDashboardScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SegmentedButton<OwnerDashboardScope>(
      segments: const [
        ButtonSegment(
          value: OwnerDashboardScope.company,
          icon: Icon(Icons.business),
          label: Text('Company'),
        ),
        ButtonSegment(
          value: OwnerDashboardScope.network,
          icon: Icon(Icons.hub),
          label: Text('Network'),
        ),
      ],
      selected: {scope},
      onSelectionChanged: enabled
          ? (selection) =>
                ref.read(ownerDashboardScopeProvider.notifier).state =
                    selection.first
          : null,
    );
  }
}

class _NetworkSummaryCard extends StatelessWidget {
  const _NetworkSummaryCard({
    required this.summaryAsync,
    required this.ordersAsync,
    required this.notesAsync,
    required this.supplierNetworkAsync,
  });

  final AsyncValue<OwnerDashboardSummary> summaryAsync;
  final AsyncValue<OwnerNetworkOrderStats> ordersAsync;
  final AsyncValue<OwnerNetworkNoteStats> notesAsync;
  final AsyncValue<List<OwnerSupplierNetworkEntry>> supplierNetworkAsync;

  @override
  Widget build(BuildContext context) {
    return SmartCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Network Summary',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          summaryAsync.when(
            data: (summary) => Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _MetricChip(
                  label: 'Companies',
                  value: summary.companyCount.toString(),
                ),
                _MetricChip(
                  label: 'Products',
                  value: summary.totalProducts.toString(),
                ),
                _MetricChip(
                  label: 'Low stock',
                  value: summary.lowStockProducts.toString(),
                ),
              ],
            ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Failed to load summary: $e'),
          ),
          const SizedBox(height: 16),
          ordersAsync.when(
            data: (stats) => Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _MetricChip(
                  label: 'Orders (7d)',
                  value: stats.ordersThisWeek.toString(),
                ),
                _MetricChip(label: 'Added', value: stats.pending.toString()),
                _MetricChip(
                  label: 'Confirmed',
                  value: stats.confirmed.toString(),
                ),
                _MetricChip(
                  label: 'Received',
                  value: stats.delivered.toString(),
                ),
                _MetricChip(
                  label: 'Canceled',
                  value: stats.canceled.toString(),
                ),
              ],
            ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Failed to load orders: $e'),
          ),
          const SizedBox(height: 16),
          notesAsync.when(
            data: (stats) => Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _MetricChip(label: 'Notes', value: stats.total.toString()),
                _MetricChip(label: 'Open notes', value: stats.open.toString()),
                _MetricChip(label: 'Done notes', value: stats.done.toString()),
              ],
            ),
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Failed to load notes: $e'),
          ),
          const SizedBox(height: 16),
          supplierNetworkAsync.when(
            data: (entries) {
              final shared = entries
                  .where((entry) => entry.companyNames.length > 1)
                  .take(6)
                  .toList();
              if (shared.isEmpty) {
                return const Text(
                  'Supplier Network: no suppliers are shared across companies yet.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Supplier Network',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  for (final entry in shared)
                    _SupplierNetworkTile(entry: entry),
                ],
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Failed to load supplier network: $e'),
          ),
        ],
      ),
    );
  }
}

class _OwnerCompanyCard extends ConsumerWidget {
  const _OwnerCompanyCard({
    required this.company,
    required this.isSwitching,
    this.compact = false,
  });

  final CompanyModel company;
  final bool isSwitching;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(ownerCompanySummaryProvider(company.id));
    final logoUrl = company.logoUrl;

    return SmartCard(
      onTap: isSwitching
          ? null
          : () async {
              final success = await ref
                  .read(companySwitchControllerProvider.notifier)
                  .switchCompany(company.id);
              if (!success || !context.mounted) return;
              context.goNamed(OwnerHomeScreen.routeName);
            },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CompanyLogoAvatar(logoUrl: logoUrl, fallbackText: company.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      company.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Plan: ${company.plan}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 12),
            summaryAsync.when(
              data: (summary) => Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  _MetricChip(
                    label: 'Products',
                    value: summary.totalProducts.toString(),
                  ),
                  _MetricChip(
                    label: 'Low stock',
                    value: summary.lowStockProducts.toString(),
                  ),
                  _MetricChip(
                    label: 'Orders (7d)',
                    value: summary.ordersThisWeek.toString(),
                  ),
                  _MetricChip(
                    label: 'Pending orders',
                    value: summary.pendingOrders.toString(),
                  ),
                  _MetricChip(
                    label: 'Open notes',
                    value: summary.openNotes.toString(),
                  ),
                  _MetricChip(
                    label: 'Done notes',
                    value: summary.doneNotes.toString(),
                  ),
                ],
              ),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Failed to load stats: $e'),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('$label: $value'),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
    );
  }
}

class _SupplierNetworkTile extends StatelessWidget {
  const _SupplierNetworkTile({required this.entry});

  final OwnerSupplierNetworkEntry entry;

  @override
  Widget build(BuildContext context) {
    final companies = entry.companyNames.join(', ');
    final contact = [
      if ((entry.email ?? '').trim().isNotEmpty) entry.email!.trim(),
      if ((entry.phone ?? '').trim().isNotEmpty) entry.phone!.trim(),
    ].join(' | ');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.store_mall_directory_outlined),
        title: Text(entry.supplierName),
        subtitle: Text(
          '${entry.companyNames.length} companies: $companies'
          '${contact.isEmpty ? '' : '\n$contact'}',
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('Open: ${entry.openOrders}'),
            Text('Rec(30d): ${entry.receivedOrdersLast30Days}'),
          ],
        ),
      ),
    );
  }
}

class AdminCheckScreen extends ConsumerWidget {
  const AdminCheckScreen({super.key});

  static const String routeName = '/owner-admin';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin')),
        body: const Center(child: Text('Sign in to view admin tools.')),
      );
    }

    final companiesAsync = ref.watch(
      ownerCompaniesProvider(
        _OwnerCompaniesKey(uid: user.uid, email: user.email),
      ),
    );
    final planOverrides = ref.watch(planOverrideProvider);
    final updatingPlans = ref.watch(planUpdatingProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Admin Check')),
      body: companiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load companies: $e')),
        data: (companies) {
          if (companies.isEmpty) {
            return const Center(child: Text('No companies found.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: companies.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final company = companies[index];
              final effectivePlan = planOverrides[company.id] ?? company.plan;
              final isUpdating = updatingPlans.contains(company.id);
              final isFull = effectivePlan == 'full';
              return SmartCard(
                child: Row(
                  children: [
                    const Icon(Icons.apartment),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            company.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Plan: ${company.plan}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isFull,
                      onChanged: isUpdating
                          ? null
                          : (value) async {
                              final newPlan = value ? 'full' : 'lite';
                              final overrideNotifier = ref.read(
                                planOverrideProvider.notifier,
                              );
                              final updatingNotifier = ref.read(
                                planUpdatingProvider.notifier,
                              );
                              overrideNotifier.state = {
                                ...overrideNotifier.state,
                                company.id: newPlan,
                              };
                              updatingNotifier.state = {
                                ...updatingNotifier.state,
                                company.id,
                              };
                              try {
                                await ref
                                    .read(companyRepositoryProvider)
                                    .updateCompanyPlan(
                                      companyId: company.id,
                                      plan: newPlan,
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Plan updated to $newPlan'),
                                  ),
                                );
                              } catch (e) {
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to update plan: $e'),
                                  ),
                                );
                                overrideNotifier.state = {
                                  ...overrideNotifier.state,
                                }..remove(company.id);
                              } finally {
                                updatingNotifier.state = {
                                  ...updatingNotifier.state,
                                }..remove(company.id);
                              }
                            },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
