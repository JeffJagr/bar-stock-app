part of '../../app.dart';

// TODO: Add company switching UI with last-active persistence.
// TODO: Add leave/invite acceptance flows for partner management.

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
      companyListProvider(
        _CompanyListArgs(uid: user.uid, email: user.email),
      ),
    );

    void onSelectCompany(CompanyModel company) {
      ref.read(activeCompanyIdProvider.notifier).state = company.id;
      context.goNamed(OwnerHomeScreen.routeName);
    }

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
                  onPressed: () => ref.refresh(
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
          if (companies.isEmpty) {
            return Center(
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
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: companies.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == companies.length) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.add_business),
                    title: const Text('Add Company'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        context.pushNamed(CompanyCreateScreen.routeName),
                  ),
                );
              }

              final company = companies[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.business),
                  title: Text(
                    company.name.isNotEmpty
                        ? company.name
                        : 'Untitled Company',
                  ),
                  subtitle: Text('Code: ${company.companyCode ?? 'N/A'}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onSelectCompany(company),
                ),
              );
            },
          );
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
    final companyId =
        await ref.read(companyActionControllerProvider.notifier).createCompany(
              name: companyName,
            );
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
    ref.listen<CompanyActionState>(
      companyActionControllerProvider,
      (previous, next) {
        final message = next.errorMessage;
        if (message != null && message != previous?.errorMessage) {
          _showError(message);
        }
        final warning = next.warningMessage;
        if (warning != null && warning != previous?.warningMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(warning)),
          );
        }
      },
    );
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

    ref.listen<CompanyActionState>(
      companyActionControllerProvider,
      (previous, next) {
        final message = next.errorMessage;
        if (message != null && message != previous?.errorMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
      },
    );
    final companyAsync = ref.watch(companyStreamProvider(companyId));

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          companyAsync.maybeWhen(
            data: (company) {
              final code = company?.companyCode ?? 'Unavailable';
              final name = company?.name ?? 'Company';
              return Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.apartment),
                      title: Text(name),
                      subtitle: const Text('Tap to rename'),
                      trailing: const Icon(Icons.edit),
              onTap: () => _renameCompany(context, ref, companyId, name),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.qr_code),
                      title: const Text('Company Code'),
                      subtitle: Text(code),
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
              onTap: () => context.pushNamed(StaffListScreen.routeName),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.group_add_outlined),
              title: const Text('Invite Partner / Co-owner'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _invitePartner(context, ref, companyId),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.subscriptions_outlined),
              title: const Text('Subscription'),
              subtitle: companyAsync.maybeWhen(
                data: (company) {
                  final active = (company?.companyCode != null) &&
                      ((company?.companyCode ?? '').isNotEmpty); // placeholder
                  final statusText =
                      active ? 'Active' : 'Free tier (not subscribed)';
                  return Text(statusText);
                },
                orElse: () => const Text('Loading...'),
              ),
              trailing: ElevatedButton(
                onPressed: () => _handleSubscription(context),
                child: const Text('Manage'),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                context.goNamed(RoleSelectionScreen.routeName);
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
              title: const Text('Delete Company'),
              subtitle: const Text('This action is irreversible'),
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Company'),
                    content: const Text(
                      'Deletion is not enabled yet. Contact support to proceed.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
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
            decoration: const InputDecoration(
              labelText: 'Company Name',
            ),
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
    if (newName == null || newName.isEmpty) return;
    final success = await ref
        .read(companyActionControllerProvider.notifier)
        .renameCompany(
          companyId: companyId,
          name: newName,
        );
    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Company renamed')),
      );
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
            decoration: const InputDecoration(
              labelText: 'Partner email',
            ),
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
    if (email == null || email.isEmpty) return;
    final normalized = email.toLowerCase();
    final success = await ref
        .read(companyActionControllerProvider.notifier)
        .invitePartner(
          companyId: companyId,
          email: normalized,
        );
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

  void _handleSubscription(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Subscription management coming soon')),
    );
  }
}
