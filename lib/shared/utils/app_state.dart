part of '../../app.dart';

final activeCompanyIdProvider =
    StateNotifierProvider<ActiveCompanyController, String?>(
  (ref) => ActiveCompanyController(
    ref,
    initialCompanyId: _bootstrapCompanyId,
  ),
);

class ActiveCompanyController extends StateNotifier<String?> {
  ActiveCompanyController(
    this.ref, {
    String? initialCompanyId,
  }) : super(_normalizeCompanyId(initialCompanyId)) {
    if (state != null) {
      unawaited(_persistActiveCompanyId(state));
    }
  }

  final Ref ref;

  void setActiveCompany(String? companyId, {bool persist = true}) {
    final normalized = _normalizeCompanyId(companyId);
    state = normalized;
    if (persist) {
      unawaited(_persistActiveCompanyId(normalized));
    }
  }

  void clearActiveCompany({bool persist = false}) {
    setActiveCompany(null, persist: persist);
  }

  static String? _normalizeCompanyId(String? companyId) {
    final trimmed = companyId?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  Future<void> _persistActiveCompanyId(String? companyId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _activeCompanyStorageKey(user.uid);
    if (companyId == null) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, companyId);
    }
  }
}

Future<String?> _loadPersistedActiveCompanyId(String uid) async {
  final prefs = await SharedPreferences.getInstance();
  final stored = prefs.getString(_activeCompanyStorageKey(uid));
  return ActiveCompanyController._normalizeCompanyId(stored);
}

String _activeCompanyStorageKey(String uid) => 'active_company_$uid';

Future<void> _clearPersistedActiveCompanyId(String uid) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_activeCompanyStorageKey(uid));
}

final ownerNavIndexProvider = StateProvider<int>((ref) => 0);
final inventoryViewProvider =
    StateProvider<InventoryViewMode>((ref) => InventoryViewMode.bar);
String? _bootstrapCompanyId;

enum InventoryViewMode { bar, warehouse }

final activeThemeSeedProvider = Provider<Color>((ref) {
  final companyId = ref.watch(activeCompanyIdProvider);
  if (companyId == null) {
    return AppTheme.defaultSeed;
  }
  final companyAsync = ref.watch(companyStreamProvider(companyId));
  final seedValue = companyAsync.maybeWhen(
    data: (company) => company?.themeSeed,
    orElse: () => null,
  );
  if (seedValue == null) {
    return AppTheme.defaultSeed;
  }
  return Color(seedValue);
});
