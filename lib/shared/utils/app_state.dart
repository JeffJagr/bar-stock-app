part of '../../app.dart';

final activeCompanyIdProvider = StateProvider<String?>((ref) => null);
// TODO: Persist activeCompanyId per user (restore last company on launch).
// TODO: Add a tenant-guard helper that asserts activeCompanyId before data access.
final ownerNavIndexProvider = StateProvider<int>((ref) => 0);
final inventoryViewProvider =
    StateProvider<InventoryViewMode>((ref) => InventoryViewMode.bar);
String? _bootstrapCompanyId;

enum InventoryViewMode { bar, warehouse }
