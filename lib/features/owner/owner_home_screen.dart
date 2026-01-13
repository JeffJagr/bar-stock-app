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

  static const _pages = [
    InventoryScreen(),
    OrdersScreen(),
    NotesScreen(),
    SuppliersScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(ownerNavIndexProvider);
    final companyId = ref.watch(activeCompanyIdProvider);
    final adminMode = ref.watch(adminModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(companyId ?? 'Owner Home'),
        actions: [
          IconButton(
            tooltip: 'Company Dashboard',
            onPressed: () =>
                context.pushNamed(OwnerDashboardScreen.routeName),
            icon: const Icon(Icons.dashboard_outlined),
          ),
          if (adminMode)
            IconButton(
              tooltip: 'Admin',
              onPressed: () =>
                  context.pushNamed(AdminCheckScreen.routeName),
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              context.goNamed(RoleSelectionScreen.routeName);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(
        index: currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) =>
            ref.read(ownerNavIndexProvider.notifier).state = index,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory),
            label: 'Inventory',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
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

    final companiesAsync = ref.watch(
      ownerCompaniesProvider(
        _OwnerCompaniesKey(uid: user.uid, email: user.email),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Owner Dashboard')),
      body: companiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Failed to load companies: $e')),
        data: (companies) {
          if (companies.isEmpty) {
            return const Center(
              child: Text('No companies found for your account.'),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: companies.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final company = companies[index];
              return SmartCard(
                onTap: () {
                  ref.read(activeCompanyIdProvider.notifier).state = company.id;
                  context.goNamed(OwnerHomeScreen.routeName);
                },
                child: Row(
                  children: [
                    const Icon(Icons.business),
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
              );
            },
          );
        },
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
              final isFull = company.plan == 'full';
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
                      onChanged: (value) {
                        // TODO: Update company plan via CompanyRepository.
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Plan toggle coming soon'),
                          ),
                        );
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
