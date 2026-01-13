part of '../../app.dart';

class StaffPermissions {
  const StaffPermissions({
    this.canViewInventory = true,
    this.canEditInventory = false,
    this.canCreateOrders = false,
    this.canUpdateOrderStatus = false,
    this.canCreateNotes = true,
  });

  final bool canViewInventory;
  final bool canEditInventory;
  final bool canCreateOrders;
  final bool canUpdateOrderStatus;
  final bool canCreateNotes;
}

final staffNavIndexProvider = StateProvider<int>((ref) => 0);

final staffPermissionsProvider = Provider<StaffPermissions>((ref) {
  return const StaffPermissions();
});

// TODO: Load staff permissions per user/company from Firestore.
// TODO: Split staff permissions by role (e.g., bartender vs manager).
