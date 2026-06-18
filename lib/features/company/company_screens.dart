part of '../../app.dart';

// TODO: Add partner invite acceptance flow for users without profiles.

class CompanySelectionScreen extends ConsumerWidget {
  const CompanySelectionScreen({super.key});

  static const String routeName = '/company-selection';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Select Company')),
        body: const Center(child: Text('Sign in to view companies.')),
      );
    }

    final companiesAsync = ref.watch(
      companyListProvider(_CompanyListArgs(uid: user.uid, email: user.email)),
    );
    final activeCompanyId = ref.watch(activeCompanyIdProvider);
    final actionState = ref.watch(companyActionControllerProvider);
    final userEmail =
        ref.watch(userProfileProvider).value?.email ?? user.email ?? '';
    final invitesAsync = userEmail.isEmpty
        ? const AsyncValue.data(<CompanyInviteModel>[])
        : ref.watch(companyInvitesProvider(userEmail));

    ref.listen<CompanyActionState>(companyActionControllerProvider, (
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

    Future<void> onSelectCompany(CompanyModel company) async {
      final success = await ref
          .read(companySwitchControllerProvider.notifier)
          .switchCompany(company.id);
      if (!success || !context.mounted) return;
      context.goNamed(OwnerHomeScreen.routeName);
    }

    final isSwitching = ref.watch(companySwitchControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Select Company')),
      body: companiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error, color: Colors.redAccent, size: 40),
                const SizedBox(height: 12),
                Text(
                  'Unable to load companies.\n$error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(
                    companyListProvider(
                      _CompanyListArgs(uid: user.uid, email: user.email),
                    ),
                  ),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (companies) {
          final widgets = <Widget>[];
          final inviteSection = invitesAsync.when(
            loading: () => const Card(
              child: ListTile(
                leading: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                title: Text('Loading invitations...'),
              ),
            ),
            error: (error, _) => Card(
              child: ListTile(
                leading: const Icon(Icons.mail_outline),
                title: const Text('Invitations'),
                subtitle: Text('Failed to load invites: $error'),
              ),
            ),
            data: (invites) {
              if (invites.isEmpty) {
                return const SizedBox.shrink();
              }
              return Card(
                child: Column(
                  children: [
                    const ListTile(
                      leading: Icon(Icons.mail_outline),
                      title: Text('Company Invitations'),
                      subtitle: Text('Accept or decline invitations'),
                    ),
                    const Divider(height: 1),
                    for (final invite in invites)
                      ListTile(
                        leading: const Icon(Icons.business),
                        title: Text(
                          (invite.companyName ?? invite.companyId).isNotEmpty
                              ? (invite.companyName ?? invite.companyId)
                              : invite.companyId,
                        ),
                        subtitle: Text('Invited as ${invite.email}'),
                        trailing: Wrap(
                          spacing: 8,
                          children: [
                            TextButton(
                              onPressed: actionState.isLoading
                                  ? null
                                  : () async {
                                      final success = await ref
                                          .read(
                                            companyActionControllerProvider
                                                .notifier,
                                          )
                                          .declineInvite(
                                            companyId: invite.companyId,
                                            email: invite.email,
                                            userId: user.uid,
                                          );
                                      if (!success || !context.mounted) return;
                                      ref.invalidate(
                                        companyInvitesProvider(userEmail),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Invite declined'),
                                        ),
                                      );
                                    },
                              child: const Text('Decline'),
                            ),
                            ElevatedButton(
                              onPressed: actionState.isLoading
                                  ? null
                                  : () async {
                                      final success = await ref
                                          .read(
                                            companyActionControllerProvider
                                                .notifier,
                                          )
                                          .acceptInvite(
                                            companyId: invite.companyId,
                                            email: invite.email,
                                            userId: user.uid,
                                          );
                                      if (!success || !context.mounted) return;
                                      await ref
                                          .read(userProfileProvider.notifier)
                                          .loadCurrentUser();
                                      if (!context.mounted) return;
                                      ref.invalidate(
                                        companyListProvider(
                                          _CompanyListArgs(
                                            uid: user.uid,
                                            email: user.email,
                                          ),
                                        ),
                                      );
                                      ref.invalidate(
                                        companyInvitesProvider(userEmail),
                                      );
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text('Invite accepted'),
                                        ),
                                      );
                                    },
                              child: const Text('Accept'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          );

          if (inviteSection is! SizedBox) {
            widgets.add(inviteSection);
            widgets.add(const SizedBox(height: 8));
          }

          if (companies.isEmpty) {
            widgets.add(
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.store_mall_directory, size: 48),
                      const SizedBox(height: 12),
                      const Text(
                        'No companies found for your account.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          context.pushNamed(CompanyCreateScreen.routeName);
                        },
                        icon: const Icon(Icons.add_business),
                        label: const Text('Create Company'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          } else {
            for (final company in companies) {
              final isActive = company.id == activeCompanyId;
              widgets.add(
                Card(
                  child: ListTile(
                    leading: _CompanyLogoAvatar(
                      logoUrl: company.logoUrl,
                      fallbackText: company.name,
                    ),
                    title: Text(
                      company.name.isNotEmpty
                          ? company.name
                          : 'Untitled Company',
                    ),
                    subtitle: Text('Code: ${company.companyCode ?? 'N/A'}'),
                    trailing: isActive
                        ? const Icon(Icons.check_circle, color: Colors.green)
                        : const Icon(Icons.chevron_right),
                    onTap: isSwitching ? null : () => onSelectCompany(company),
                  ),
                ),
              );
              widgets.add(const SizedBox(height: 8));
            }
          }

          widgets.add(
            Card(
              child: ListTile(
                leading: const Icon(Icons.add_business),
                title: const Text('Add Company'),
                trailing: const Icon(Icons.chevron_right),
                onTap: isSwitching
                    ? null
                    : () => context.pushNamed(CompanyCreateScreen.routeName),
              ),
            ),
          );

          return ListView(padding: const EdgeInsets.all(12), children: widgets);
        },
      ),
    );
  }
}

class CompanyCreateScreen extends StatelessWidget {
  const CompanyCreateScreen({super.key});

  static const String routeName = '/company-create';

  @override
  Widget build(BuildContext context) {
    return const _CompanyCreateForm();
  }
}

class _CompanyCreateForm extends ConsumerStatefulWidget {
  const _CompanyCreateForm();

  @override
  ConsumerState<_CompanyCreateForm> createState() => _CompanyCreateFormState();
}

class _CompanyCreateFormState extends ConsumerState<_CompanyCreateForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createCompany() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      _showError('You must be signed in to create a company.');
      return;
    }

    final companyName = _nameController.text.trim();
    final companyId = await ref
        .read(companyActionControllerProvider.notifier)
        .createCompany(name: companyName);
    if (companyId == null) return;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Company created successfully')),
    );
    context.goNamed(CompanySelectionScreen.routeName);
  }

  void _showError(String message) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CompanyActionState>(companyActionControllerProvider, (
      previous,
      next,
    ) {
      final message = next.errorMessage;
      if (message != null && message != previous?.errorMessage) {
        _showError(message);
      }
      final warning = next.warningMessage;
      if (warning != null && warning != previous?.warningMessage) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(warning)));
      }
    });
    final formState = ref.watch(companyActionControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Create Company')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Create your company',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This will generate a company code for staff to log in.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Company Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) {
                        return 'Company name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: formState.isLoading ? null : _createCompany,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: formState.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create Company'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CompanyHistoryScreen extends ConsumerStatefulWidget {
  const CompanyHistoryScreen({super.key});

  static const String routeName = '/company-history';

  @override
  ConsumerState<CompanyHistoryScreen> createState() =>
      _CompanyHistoryScreenState();
}

class _CompanyHistoryScreenState extends ConsumerState<CompanyHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sourceFilter = 'all';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final companyId = ref.watch(activeCompanyIdProvider);
    if (companyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('History')),
        body: const Center(child: Text('Select a company first.')),
      );
    }

    final auditAsync = ref.watch(auditLogsProvider(companyId));
    final orderAsync = ref.watch(orderHistoryProvider(companyId));
    final inventoryAsync = ref.watch(inventoryHistoryProvider(companyId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            tooltip: 'Export / Print / Email',
            icon: const Icon(Icons.ios_share_outlined),
            onPressed: () => _exportHistorySnapshot(
              context: context,
              companyId: companyId,
              auditAsync: auditAsync,
              orderAsync: orderAsync,
              inventoryAsync: inventoryAsync,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: 'Search by action, actor, or product',
                border: const OutlineInputBorder(),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value.trim().toLowerCase());
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _sourceFilter == 'all',
                  onSelected: (_) => setState(() => _sourceFilter = 'all'),
                ),
                ChoiceChip(
                  label: const Text('Audit'),
                  selected: _sourceFilter == 'audit',
                  onSelected: (_) => setState(() => _sourceFilter = 'audit'),
                ),
                ChoiceChip(
                  label: const Text('Orders'),
                  selected: _sourceFilter == 'orders',
                  onSelected: (_) => setState(() => _sourceFilter = 'orders'),
                ),
                ChoiceChip(
                  label: const Text('Inventory'),
                  selected: _sourceFilter == 'inventory',
                  onSelected: (_) =>
                      setState(() => _sourceFilter = 'inventory'),
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildHistoryBody(
              context: context,
              auditAsync: auditAsync,
              orderAsync: orderAsync,
              inventoryAsync: inventoryAsync,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryBody({
    required BuildContext context,
    required AsyncValue<List<Map<String, dynamic>>> auditAsync,
    required AsyncValue<List<Map<String, dynamic>>> orderAsync,
    required AsyncValue<List<Map<String, dynamic>>> inventoryAsync,
  }) {
    if (auditAsync.isLoading ||
        orderAsync.isLoading ||
        inventoryAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (auditAsync.hasError) {
      return Center(child: Text('Failed to load history: ${auditAsync.error}'));
    }
    if (orderAsync.hasError) {
      return Center(child: Text('Failed to load history: ${orderAsync.error}'));
    }
    if (inventoryAsync.hasError) {
      return Center(
        child: Text('Failed to load history: ${inventoryAsync.error}'),
      );
    }

    return _buildHistoryList(
      context: context,
      auditLogs: auditAsync.value ?? const <Map<String, dynamic>>[],
      orderLogs: orderAsync.value ?? const <Map<String, dynamic>>[],
      inventoryLogs: inventoryAsync.value ?? const <Map<String, dynamic>>[],
    );
  }

  Widget _buildHistoryList({
    required BuildContext context,
    required List<Map<String, dynamic>> auditLogs,
    required List<Map<String, dynamic>> orderLogs,
    required List<Map<String, dynamic>> inventoryLogs,
  }) {
    final filtered = _filteredHistoryEntries(
      auditLogs: auditLogs,
      orderLogs: orderLogs,
      inventoryLogs: inventoryLogs,
    );

    if (filtered.isEmpty) {
      return const Center(
        child: Text('No history entries match your filters.'),
      );
    }

    String? currentDateLabel;
    final rows = <Widget>[];
    for (final entry in filtered) {
      final createdAt = _historyDate(entry['createdAt']);
      final dateLabel =
          '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}';
      if (currentDateLabel != dateLabel) {
        currentDateLabel = dateLabel;
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Text(
              dateLabel,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        );
      }

      final source = (entry['_source'] as String?) ?? 'audit';
      final action = (entry['action'] as String?) ?? 'unknown';
      final actor = (entry['actorName'] as String?)?.trim().isNotEmpty == true
          ? entry['actorName'] as String
          : ((entry['actorEmail'] as String?)?.trim().isNotEmpty == true
                ? entry['actorEmail'] as String
                : (entry['actorId'] as String?) ?? 'system');
      rows.add(
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            leading: Chip(label: Text(source.toUpperCase())),
            title: Text(action),
            subtitle: Text(
              '$actor | ${_formatDate(createdAt)}\nCompany: ${entry['companyId'] ?? '-'}',
            ),
          ),
        ),
      );
    }

    return ListView(children: rows);
  }

  List<Map<String, dynamic>> _filteredHistoryEntries({
    required List<Map<String, dynamic>> auditLogs,
    required List<Map<String, dynamic>> orderLogs,
    required List<Map<String, dynamic>> inventoryLogs,
  }) {
    final merged = <Map<String, dynamic>>[
      ...auditLogs.map((entry) => {...entry, '_source': 'audit'}),
      ...orderLogs.map((entry) => {...entry, '_source': 'orders'}),
      ...inventoryLogs.map((entry) => {...entry, '_source': 'inventory'}),
    ];

    merged.sort((a, b) {
      final aDate = _historyDate(a['createdAt']);
      final bDate = _historyDate(b['createdAt']);
      return bDate.compareTo(aDate);
    });

    return merged.where((entry) {
      final source = (entry['_source'] as String?) ?? 'audit';
      if (_sourceFilter != 'all' && source != _sourceFilter) {
        return false;
      }
      if (_searchQuery.isEmpty) return true;
      final action = (entry['action'] as String? ?? '').toLowerCase();
      final actorEmail = (entry['actorEmail'] as String? ?? '').toLowerCase();
      final actorName = (entry['actorName'] as String? ?? '').toLowerCase();
      final productId = (entry['productId'] as String? ?? '').toLowerCase();
      final orderId = (entry['orderId'] as String? ?? '').toLowerCase();
      return action.contains(_searchQuery) ||
          actorEmail.contains(_searchQuery) ||
          actorName.contains(_searchQuery) ||
          productId.contains(_searchQuery) ||
          orderId.contains(_searchQuery);
    }).toList();
  }

  Future<void> _exportHistorySnapshot({
    required BuildContext context,
    required String companyId,
    required AsyncValue<List<Map<String, dynamic>>> auditAsync,
    required AsyncValue<List<Map<String, dynamic>>> orderAsync,
    required AsyncValue<List<Map<String, dynamic>>> inventoryAsync,
  }) async {
    if (auditAsync.isLoading || orderAsync.isLoading || inventoryAsync.isLoading) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('History is still loading.')),
      );
      return;
    }
    if (auditAsync.hasError || orderAsync.hasError || inventoryAsync.hasError) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('History export unavailable due to load errors.')),
      );
      return;
    }

    final filtered = _filteredHistoryEntries(
      auditLogs: auditAsync.value ?? const <Map<String, dynamic>>[],
      orderLogs: orderAsync.value ?? const <Map<String, dynamic>>[],
      inventoryLogs: inventoryAsync.value ?? const <Map<String, dynamic>>[],
    );
    if (filtered.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No history entries match current filters.')),
      );
      return;
    }

    final buffer = StringBuffer()
      ..write(
        _buildExportHeader(
          title: 'History Snapshot',
          companyId: companyId,
          details:
              'Filter: ${_sourceFilter.toUpperCase()} | Search: ${_searchQuery.isEmpty ? 'none' : _searchQuery} | Entries: ${filtered.length}',
        ),
      );
    for (final entry in filtered) {
      final createdAt = _historyDate(entry['createdAt']);
      final source = (entry['_source'] as String? ?? 'audit').toUpperCase();
      final action = (entry['action'] as String? ?? 'unknown');
      final actorEmail = (entry['actorEmail'] as String? ?? '').trim();
      final actorName = (entry['actorName'] as String? ?? '').trim();
      final actor = actorName.isNotEmpty
          ? actorName
          : (actorEmail.isNotEmpty ? actorEmail : 'system');
      final company = (entry['companyId'] as String? ?? companyId).trim();
      final orderId = (entry['orderId'] as String? ?? '').trim();
      final productId = (entry['productId'] as String? ?? '').trim();

      buffer.writeln(
        '$source | ${_formatDate(createdAt)} | Action: $action | Actor: $actor | Company: $company',
      );
      if (orderId.isNotEmpty) {
        buffer.writeln('Order: $orderId');
      }
      if (productId.isNotEmpty) {
        buffer.writeln('Product: $productId');
      }
      buffer.writeln('---');
    }

    await _openExportActions(
      context,
      title: 'History Snapshot',
      text: buffer.toString(),
    );
  }

  DateTime _historyDate(Object? raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    if (raw is num) {
      return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const String routeName = '/settings';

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
            const Text('Select a company to view settings'),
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

    ref.listen<CompanyActionState>(companyActionControllerProvider, (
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
    final userProfile = ref.watch(userProfileProvider).value;
    final currentUser = FirebaseAuth.instance.currentUser;
    final userId = currentUser?.uid ?? '';
    final userEmail = userProfile?.email ?? currentUser?.email ?? '';
    final company = companyAsync.asData?.value;
    final hasUser = userId.isNotEmpty;
    final isOwner = hasUser && (company?.ownerIds.contains(userId) ?? false);
    final hasOtherOwner =
        hasUser &&
        (company?.ownerIds.where((id) => id != userId).isNotEmpty ?? false);
    final hasCompany = companyAsync.asData?.value != null;
    final canLeave = hasUser && hasCompany && (!isOwner || hasOtherOwner);
    final permissions = ref.watch(staffPermissionsProvider);
    final canDelete = permissions.canDeleteCompany && hasUser && hasCompany;
    final canEditSettings = permissions.canEditCompanySettings;
    final canInviteUsers = permissions.canInviteUsers;
    final canManageStaff = permissions.canManageStaff;
    final canManageSubscription = permissions.canManageSubscription;
    final canManageBackups = isOwner;
    final themeSeedValue =
        company?.themeSeed ?? AppTheme.defaultSeed.toARGB32();
    final logoUrl = company?.logoUrl;
    final notificationSettings =
        company?.notificationSettings ?? const CompanyNotificationSettings();
    final backupReminderAsync = ref.watch(backupReminderProvider(companyId));

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          companyAsync.maybeWhen(
            data: (company) {
              final code = company?.companyCode ?? 'Unavailable';
              final name = company?.name ?? 'Company';
              final logoUrl = company?.logoUrl;
              return Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: _CompanyLogoAvatar(
                        logoUrl: logoUrl,
                        fallbackText: name,
                      ),
                      title: Text(name),
                      subtitle: Text(
                        canEditSettings
                            ? 'Tap to rename'
                            : 'Rename available to owners/partners',
                      ),
                      trailing: Icon(
                        canEditSettings ? Icons.edit : Icons.lock_outline,
                      ),
                      onTap: canEditSettings
                          ? () => _renameCompany(context, ref, companyId, name)
                          : null,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.image_outlined),
                      title: const Text('Company Logo'),
                      subtitle: Text(
                        logoUrl?.isNotEmpty == true
                            ? logoUrl!
                            : 'No logo URL set',
                      ),
                      trailing: Icon(
                        canEditSettings ? Icons.edit : Icons.lock_outline,
                      ),
                      onTap: canEditSettings
                          ? () => _editLogoUrl(context, ref, companyId, logoUrl)
                          : null,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.qr_code),
                      title: const Text('Business / Company ID'),
                      subtitle: Text(
                        canEditSettings
                            ? '$code\nTap to copy. Edit available.'
                            : '$code\nTap to copy.',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Copy company code',
                            icon: const Icon(Icons.copy),
                            onPressed: () => _copyCompanyCode(context, code),
                          ),
                          if (canEditSettings)
                            IconButton(
                              tooltip: 'Edit company code',
                              icon: const Icon(Icons.edit),
                              onPressed: () => _editCompanyCode(
                                context,
                                ref,
                                companyId,
                                code,
                              ),
                            ),
                        ],
                      ),
                      onTap: () => _copyCompanyCode(context, code),
                    ),
                  ],
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Manage Staff'),
              trailing: const Icon(Icons.chevron_right),
              subtitle: canManageStaff
                  ? null
                  : const Text('Owner or manager access required'),
              onTap: canManageStaff
                  ? () => context.pushNamed(StaffListScreen.routeName)
                  : null,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: const Text('Theme Color'),
              subtitle: Text(
                canEditSettings
                    ? 'Tap to change'
                    : 'Owner or partner access required',
              ),
              trailing: CircleAvatar(backgroundColor: Color(themeSeedValue)),
              onTap: canEditSettings
                  ? () => _selectThemeColor(
                      context,
                      ref,
                      companyId,
                      Color(themeSeedValue),
                      logoUrl,
                    )
                  : null,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.group_add_outlined),
              title: const Text('Invite Partner / Co-owner'),
              trailing: const Icon(Icons.chevron_right),
              subtitle: canInviteUsers
                  ? null
                  : const Text('Owner or partner access required'),
              onTap: canInviteUsers
                  ? () => _invitePartner(context, ref, companyId)
                  : null,
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('Manage Notifications'),
                  subtitle: Text(
                    canEditSettings
                        ? 'Configure note/order/stock alerts'
                        : 'Owner or partner access required',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: canEditSettings
                      ? () => _openNotificationSettings(
                          context,
                          ref,
                          companyId,
                          notificationSettings,
                          canEditSettings,
                        )
                      : null,
                ),
              ],
            ),
          ),
          if (canManageBackups)
            Card(
              child: backupReminderAsync.when(
                loading: () => const ListTile(
                  leading: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  title: Text('Backup & Restore'),
                  subtitle: Text('Loading backup status...'),
                ),
                error: (error, _) => ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('Backup & Restore'),
                  subtitle: Text('Backup status unavailable: $error'),
                ),
                data: (reminder) => Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        reminder.shouldShow
                            ? Icons.warning_amber_rounded
                            : Icons.backup_outlined,
                        color: reminder.shouldShow ? Colors.orange : null,
                      ),
                      title: const Text('Backup & Restore (Owner)'),
                      subtitle: Text(
                        reminder.lastBackupAt == null
                            ? 'No backup found yet. Create one now.'
                            : 'Last backup: ${_formatDate(reminder.lastBackupAt!)}',
                      ),
                    ),
                    if (reminder.shouldShow)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Reminder: create a fresh backup to keep recovery safe.',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: Colors.orange.shade800),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _generateBackup(context, ref, companyId),
                              icon: const Icon(Icons.upload_file_outlined),
                              label: const Text('Generate'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _restoreBackup(context, ref, companyId),
                              icon: const Icon(Icons.restore),
                              label: const Text('Restore'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reminder.shouldShow)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(0, 0, 12, 8),
                          child: TextButton(
                            onPressed: () =>
                                _dismissBackupReminder(ref, companyId),
                            child: const Text('Dismiss reminder'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.subscriptions_outlined),
              title: const Text('Subscription'),
              subtitle: companyAsync.maybeWhen(
                data: (company) {
                  final active =
                      (company?.companyCode != null) &&
                      ((company?.companyCode ?? '').isNotEmpty); // placeholder
                  final statusText = active
                      ? 'Active'
                      : 'Free tier (not subscribed)';
                  return Text(statusText);
                },
                orElse: () => const Text('Loading...'),
              ),
              trailing: ElevatedButton(
                onPressed: canManageSubscription
                    ? () => _handleSubscription(context)
                    : null,
                child: const Text('Manage'),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                await ref.read(authRepositoryProvider).signOut();
                ref.read(activeCompanyIdProvider.notifier).clearActiveCompany();
                if (!context.mounted) return;
                context.goNamed(RoleSelectionScreen.routeName);
              },
            ),
          ),
          if (canLeave)
            Card(
              child: ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                title: const Text('Leave Company'),
                subtitle: const Text('Remove your access to this company'),
                onTap: () =>
                    _leaveCompany(context, ref, companyId, userId, userEmail),
              ),
            ),
          if (!canLeave && isOwner)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.info_outline,
                  color: Colors.orangeAccent,
                ),
                title: const Text('Leave Company'),
                subtitle: const Text('At least one owner must remain'),
              ),
            ),
          if (canDelete && userId.isNotEmpty)
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.delete_forever,
                  color: Colors.redAccent,
                ),
                title: const Text('Delete Company'),
                subtitle: const Text('This action is irreversible'),
                onTap: () => _deleteCompany(context, ref, companyId, userId),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _renameCompany(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    String currentName,
  ) async {
    final controller = TextEditingController(text: currentName);
    final newName = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Rename Company'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Company Name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    disposeControllerLater(controller);
    if (newName == null || newName.isEmpty) return;
    final success = await ref
        .read(companyActionControllerProvider.notifier)
        .renameCompany(companyId: companyId, name: newName);
    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Company renamed')));
    }
  }

  Future<void> _copyCompanyCode(BuildContext context, String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'unavailable') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Company code is not available yet.')),
      );
      return;
    }
    await Clipboard.setData(ClipboardData(text: trimmed));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Company code copied')));
  }

  Future<void> _editCompanyCode(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    String currentCode,
  ) async {
    final controller = TextEditingController(text: currentCode);
    final updated = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Edit Company Code'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'Company code',
                      hintText: '4-12 letters/numbers',
                      errorText: errorText,
                    ),
                    onChanged: (value) {
                      if (errorText != null) {
                        setState(() => errorText = null);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'This code is used by staff to access the company.',
                    style: Theme.of(context).textTheme.bodySmall,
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
                    final value = controller.text.trim().toUpperCase();
                    if (!RegExp(r'^[A-Z0-9]{4,12}$').hasMatch(value)) {
                      setState(() {
                        errorText = 'Use 4-12 letters or numbers.';
                      });
                      return;
                    }
                    Navigator.pop(dialogContext, value);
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
    if (updated == null || updated.isEmpty || updated == currentCode) {
      return;
    }
    try {
      await ref
          .read(companyRepositoryProvider)
          .updateCompanyCode(companyId: companyId, companyCode: updated);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Company code updated')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update company code: $e')),
      );
    }
  }

  Future<void> _updateNotificationSettings(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    CompanyNotificationSettings settings,
  ) async {
    try {
      await ref
          .read(companyRepositoryProvider)
          .updateNotificationSettings(companyId: companyId, settings: settings);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update notifications: $e')),
      );
    }
  }

  Future<void> _openNotificationSettings(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    CompanyNotificationSettings currentSettings,
    bool canEditSettings,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        var settings = currentSettings;
        var isSaving = false;
        Future<void> updateSetting(
          CompanyNotificationSettings next,
          StateSetter setState,
        ) async {
          if (!canEditSettings || isSaving) return;
          setState(() {
            settings = next;
            isSaving = true;
          });
          await _updateNotificationSettings(
            context,
            ref,
            companyId,
            settings,
          );
          if (!sheetContext.mounted) return;
          setState(() => isSaving = false);
        }

        return StatefulBuilder(
          builder: (context, setState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.notifications_active_outlined),
                        title: const Text('Notification Settings'),
                        subtitle: Text(
                          canEditSettings
                              ? 'Choose which alerts owners receive'
                              : 'Owner or partner access required',
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('New note'),
                        value: settings.noteCreated,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(noteCreated: value),
                                setState,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: const Text('Note done'),
                        value: settings.noteCompleted,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(noteCompleted: value),
                                setState,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: const Text('Note deleted'),
                        value: settings.noteDeleted,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(noteDeleted: value),
                                setState,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: const Text('Low stock alert'),
                        value: settings.lowStockAlerts,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(lowStockAlerts: value),
                                setState,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: const Text('Order created'),
                        value: settings.orderCreated,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(orderCreated: value),
                                setState,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: const Text('Order confirmed'),
                        value: settings.orderConfirmed,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(orderConfirmed: value),
                                setState,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: const Text('Order received'),
                        value: settings.orderReceived,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(orderReceived: value),
                                setState,
                              )
                            : null,
                      ),
                      SwitchListTile(
                        title: const Text('Mentions'),
                        value: settings.noteMentions,
                        onChanged: canEditSettings
                            ? (value) => updateSetting(
                                settings.copyWith(noteMentions: value),
                                setState,
                              )
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            child: Text(isSaving ? 'Saving...' : 'Close'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _generateBackup(
    BuildContext context,
    WidgetRef ref,
    String companyId,
  ) async {
    if (!ref.read(isOnlineProvider)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reconnect to generate a backup.')),
      );
      return;
    }
    try {
      final backup = await ref
          .read(companyRepositoryProvider)
          .exportCompanyBackup(companyId: companyId);
      final text = const JsonEncoder.withIndent('  ').convert(backup);
      await _markBackupGenerated(companyId);
      ref.invalidate(backupReminderProvider(companyId));
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Backup Generated'),
            content: SizedBox(
              width: 520,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: SingleChildScrollView(
                  child: SelectableText(
                    text,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Backup copied. Store it safely.'),
                    ),
                  );
                },
                child: const Text('Copy Backup'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to generate backup: $e')));
    }
  }

  Future<void> _restoreBackup(
    BuildContext context,
    WidgetRef ref,
    String companyId,
  ) async {
    if (!ref.read(isOnlineProvider)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reconnect to restore a backup.')),
      );
      return;
    }
    final jsonText = await _promptBackupJson(context);
    if (jsonText == null || jsonText.trim().isEmpty) {
      return;
    }

    Map<String, dynamic> backup;
    try {
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map) {
        throw const FormatException('Backup must be a JSON object.');
      }
      backup = decoded.cast<String, dynamic>();
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invalid backup JSON: $e')));
      return;
    }

    if (!context.mounted) return;
    final firstConfirm =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Restore Backup'),
            content: const Text(
              'Are you sure you want to restore this backup?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Continue'),
              ),
            ],
          ),
        ) ??
        false;
    if (!firstConfirm) return;

    if (!context.mounted) return;
    final secondConfirm =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Confirm Overwrite'),
            content: const Text(
              'This restore will overwrite current online company data intentionally. Continue?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('No'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Yes, Overwrite'),
              ),
            ],
          ),
        ) ??
        false;
    if (!secondConfirm) return;

    try {
      await ref
          .read(companyRepositoryProvider)
          .restoreCompanyBackup(companyId: companyId, backup: backup);
      await _markBackupGenerated(companyId);
      ref.invalidate(backupReminderProvider(companyId));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored and synced to Firebase')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to restore backup: $e')));
    }
  }

  Future<void> _dismissBackupReminder(WidgetRef ref, String companyId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'backup_dismissed_$companyId',
      DateTime.now().millisecondsSinceEpoch,
    );
    ref.invalidate(backupReminderProvider(companyId));
  }

  Future<void> _markBackupGenerated(String companyId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      'backup_last_$companyId',
      DateTime.now().millisecondsSinceEpoch,
    );
    await prefs.remove('backup_dismissed_$companyId');
  }

  Future<String?> _promptBackupJson(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        String? errorText;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Paste Backup JSON'),
              content: SizedBox(
                width: 520,
                child: TextField(
                  controller: controller,
                  maxLines: 16,
                  minLines: 8,
                  decoration: InputDecoration(
                    hintText: 'Paste backup JSON here',
                    border: const OutlineInputBorder(),
                    errorText: errorText,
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
                    final text = controller.text.trim();
                    if (text.isEmpty) {
                      setState(() => errorText = 'Backup JSON is required.');
                      return;
                    }
                    Navigator.pop(dialogContext, text);
                  },
                  child: const Text('Continue'),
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

  Future<void> _selectThemeColor(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    Color currentColor,
    String? initialLogoUrl,
  ) async {
    final hexController = TextEditingController(
      text: _colorToHex(currentColor),
    );
    final logoController = TextEditingController(text: initialLogoUrl ?? '');
    Color? suggestedColor;
    String? hexError;
    String? logoError;
    bool isGenerating = false;

    final selected = await showDialog<Color?>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> generateFromLogo() async {
              final url = logoController.text.trim();
              if (url.isEmpty) {
                setState(() => logoError = 'Enter a logo URL');
                return;
              }
              setState(() {
                isGenerating = true;
                logoError = null;
              });
              try {
                final palette = await PaletteGenerator.fromImageProvider(
                  NetworkImage(url),
                  size: const Size(200, 200),
                );
                if (!dialogContext.mounted) return;
                final color =
                    palette.dominantColor?.color ??
                    palette.vibrantColor?.color ??
                    palette.lightVibrantColor?.color;
                if (color == null) {
                  setState(() => logoError = 'Unable to extract a color.');
                } else {
                  setState(() => suggestedColor = color);
                }
              } catch (e) {
                if (!dialogContext.mounted) return;
                setState(() => logoError = 'Failed to load logo.');
              } finally {
                if (dialogContext.mounted) {
                  setState(() => isGenerating = false);
                }
              }
            }

            return AlertDialog(
              title: const Text('Choose Theme Color'),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 320,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final color in _themeSeedOptions)
                            InkWell(
                              onTap: () => Navigator.pop(dialogContext, color),
                              borderRadius: BorderRadius.circular(24),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color,
                                  border: Border.all(
                                    color:
                                        color.toARGB32() ==
                                            currentColor.toARGB32()
                                        ? Colors.black54
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: hexController,
                        decoration: InputDecoration(
                          labelText: 'Custom hex (#RRGGBB)',
                          border: const OutlineInputBorder(),
                          errorText: hexError,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            final color = _parseHexColor(
                              hexController.text.trim(),
                            );
                            if (color == null) {
                              setState(
                                () => hexError = 'Use #RRGGBB or #AARRGGBB',
                              );
                              return;
                            }
                            Navigator.pop(dialogContext, color);
                          },
                          child: const Text('Apply Hex'),
                        ),
                      ),
                      const Divider(height: 24),
                      TextField(
                        controller: logoController,
                        decoration: InputDecoration(
                          labelText: 'Logo URL',
                          border: const OutlineInputBorder(),
                          errorText: logoError,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: isGenerating ? null : generateFromLogo,
                          icon: isGenerating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.auto_awesome),
                          label: const Text('Generate from Logo'),
                        ),
                      ),
                      if (suggestedColor != null) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            CircleAvatar(backgroundColor: suggestedColor),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Suggested color ${_colorToHex(suggestedColor!)}',
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.pop(dialogContext, suggestedColor),
                              child: const Text('Use'),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
              ],
            );
          },
        );
      },
    );
    disposeControllersLater([hexController, logoController]);
    if (selected == null || selected.toARGB32() == currentColor.toARGB32()) {
      return;
    }
    try {
      await ref
          .read(companyRepositoryProvider)
          .updateCompanyThemeSeed(
            companyId: companyId,
            themeSeed: selected.toARGB32(),
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Theme updated')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update theme: $e')));
    }
  }

  Future<void> _editLogoUrl(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    String? currentUrl,
  ) async {
    final controller = TextEditingController(text: currentUrl ?? '');
    String? errorText;
    final updated = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Company Logo URL'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      labelText: 'Logo URL (https://...)',
                      border: const OutlineInputBorder(),
                      errorText: errorText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Leave empty to remove the logo.',
                    style: Theme.of(context).textTheme.bodySmall,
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
                    final value = controller.text.trim();
                    if (value.isNotEmpty && !_isValidUrl(value)) {
                      setState(() => errorText = 'Enter a valid URL.');
                      return;
                    }
                    Navigator.pop(dialogContext, value);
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
    if (updated == null) return;
    try {
      await ref
          .read(companyRepositoryProvider)
          .updateCompanyLogoUrl(companyId: companyId, logoUrl: updated);
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Logo updated')));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update logo: $e')));
    }
  }

  Future<void> _invitePartner(
    BuildContext context,
    WidgetRef ref,
    String companyId,
  ) async {
    final controller = TextEditingController();
    final email = await showDialog<String?>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Invite Partner / Co-owner'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Partner email'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Send'),
            ),
          ],
        );
      },
    );
    disposeControllerLater(controller);
    if (email == null || email.isEmpty) return;
    final normalized = email.toLowerCase();
    final success = await ref
        .read(companyActionControllerProvider.notifier)
        .invitePartner(companyId: companyId, email: normalized);
    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Invitation noted. Have $normalized sign up with this email to join.',
          ),
        ),
      );
    }
  }

  Future<void> _leaveCompany(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    String userId,
    String? email,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Leave Company'),
            content: const Text(
              'Are you sure you want to leave this company? You will lose access.',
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
    if (!confirmed) return;

    final success = await ref
        .read(companyActionControllerProvider.notifier)
        .leaveCompany(companyId: companyId, userId: userId, email: email);
    if (!context.mounted) return;
    if (success) {
      await ref.read(userProfileProvider.notifier).loadCurrentUser();
      if (!context.mounted) return;
      ref
          .read(activeCompanyIdProvider.notifier)
          .clearActiveCompany(persist: true);
      context.goNamed(CompanySelectionScreen.routeName);
    }
  }

  Future<void> _deleteCompany(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    String userId,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Delete Company'),
            content: const Text(
              'This will disable the company and schedule it for deletion. '
              'This action is irreversible.',
            ),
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

    final success = await ref
        .read(companyActionControllerProvider.notifier)
        .deleteCompany(companyId: companyId, userId: userId);
    if (!context.mounted) return;
    if (success) {
      ref
          .read(activeCompanyIdProvider.notifier)
          .clearActiveCompany(persist: true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Company deletion requested')),
      );
      context.goNamed(CompanySelectionScreen.routeName);
    }
  }

  void _handleSubscription(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subscription management coming soon')),
    );
  }
}

class _CompanyLogoAvatar extends StatelessWidget {
  const _CompanyLogoAvatar({required this.logoUrl, required this.fallbackText});

  final String? logoUrl;
  final String fallbackText;

  @override
  Widget build(BuildContext context) {
    final url = logoUrl?.trim();
    if (url == null || url.isEmpty) {
      final letter = fallbackText.trim().isNotEmpty
          ? fallbackText.trim()[0].toUpperCase()
          : 'C';
      return CircleAvatar(child: Text(letter));
    }
    return CircleAvatar(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      backgroundImage: NetworkImage(url),
      onBackgroundImageError: (exception, stackTrace) {},
      child: const SizedBox.shrink(),
    );
  }
}

const List<Color> _themeSeedOptions = [
  Color(0xFF0F766E), // Teal
  Color(0xFF1D4ED8), // Blue
  Color(0xFF0EA5E9), // Sky
  Color(0xFF16A34A), // Green
  Color(0xFFF97316), // Orange
  Color(0xFFB45309), // Amber
  Color(0xFFDC2626), // Red
  Color(0xFF64748B), // Slate
];

Color? _parseHexColor(String value) {
  final raw = value.trim().replaceAll('#', '');
  if (raw.isEmpty) return null;
  final normalized = raw.length == 6 ? 'FF$raw' : raw;
  if (normalized.length != 8) return null;
  try {
    final parsed = int.parse(normalized, radix: 16);
    return Color(parsed);
  } catch (_) {
    return null;
  }
}

String _colorToHex(Color color) {
  final argb = color.toARGB32();
  final rgb = argb & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

bool _isValidUrl(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null) return false;
  return uri.hasScheme && (uri.isScheme('https') || uri.isScheme('http'));
}
