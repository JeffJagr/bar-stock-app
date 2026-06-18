part of '../../app.dart';

class StaffPermissions {
  const StaffPermissions({
    this.canViewInventory = true,
    this.canAdjustQuantities = false,
    this.canEditProducts = false,
    this.canConfirmOrders = false,
    this.canReceiveOrders = false,
    this.canEditInventory = false,
    this.canCreateOrders = false,
    this.canUpdateOrderStatus = false,
    this.canCreateNotes = true,
    this.canDeleteNotes = false,
    this.canManageSuppliers = false,
    this.canManageStaff = false,
    this.canEditCompanySettings = false,
    this.canInviteUsers = false,
    this.canManageSubscription = false,
    this.canDeleteCompany = false,
  });

  final bool canViewInventory;
  final bool canAdjustQuantities;
  final bool canEditProducts;
  final bool canConfirmOrders;
  final bool canReceiveOrders;
  final bool canEditInventory;
  final bool canCreateOrders;
  final bool canUpdateOrderStatus;
  final bool canCreateNotes;
  final bool canDeleteNotes;
  final bool canManageSuppliers;
  final bool canManageStaff;
  final bool canEditCompanySettings;
  final bool canInviteUsers;
  final bool canManageSubscription;
  final bool canDeleteCompany;

  StaffPermissions copyWith({
    bool? canViewInventory,
    bool? canAdjustQuantities,
    bool? canEditProducts,
    bool? canConfirmOrders,
    bool? canReceiveOrders,
    bool? canEditInventory,
    bool? canCreateOrders,
    bool? canUpdateOrderStatus,
    bool? canCreateNotes,
    bool? canDeleteNotes,
    bool? canManageSuppliers,
    bool? canManageStaff,
    bool? canEditCompanySettings,
    bool? canInviteUsers,
    bool? canManageSubscription,
    bool? canDeleteCompany,
  }) {
    return StaffPermissions(
      canViewInventory: canViewInventory ?? this.canViewInventory,
      canAdjustQuantities: canAdjustQuantities ?? this.canAdjustQuantities,
      canEditProducts: canEditProducts ?? this.canEditProducts,
      canConfirmOrders: canConfirmOrders ?? this.canConfirmOrders,
      canReceiveOrders: canReceiveOrders ?? this.canReceiveOrders,
      canEditInventory: canEditInventory ?? this.canEditInventory,
      canCreateOrders: canCreateOrders ?? this.canCreateOrders,
      canUpdateOrderStatus: canUpdateOrderStatus ?? this.canUpdateOrderStatus,
      canCreateNotes: canCreateNotes ?? this.canCreateNotes,
      canDeleteNotes: canDeleteNotes ?? this.canDeleteNotes,
      canManageSuppliers: canManageSuppliers ?? this.canManageSuppliers,
      canManageStaff: canManageStaff ?? this.canManageStaff,
      canEditCompanySettings:
          canEditCompanySettings ?? this.canEditCompanySettings,
      canInviteUsers: canInviteUsers ?? this.canInviteUsers,
      canManageSubscription:
          canManageSubscription ?? this.canManageSubscription,
      canDeleteCompany: canDeleteCompany ?? this.canDeleteCompany,
    );
  }

  factory StaffPermissions.fromRole(
    String? role, {
    Map<String, bool>? overrides,
  }) {
    final normalized = (role ?? '').trim().toLowerCase();
    StaffPermissions base;
    switch (normalized) {
      case 'owner':
      case 'partner':
      case 'manager':
        base = const StaffPermissions(
          canViewInventory: true,
          canAdjustQuantities: true,
          canEditProducts: true,
          canConfirmOrders: true,
          canReceiveOrders: true,
          canEditInventory: true,
          canCreateOrders: true,
          canUpdateOrderStatus: true,
          canCreateNotes: true,
          canDeleteNotes: true,
          canManageSuppliers: true,
          canManageStaff: true,
          canEditCompanySettings: true,
          canInviteUsers: true,
          canManageSubscription: true,
          canDeleteCompany: true,
        );
        break;
      case 'viewer':
        base = const StaffPermissions(
          canViewInventory: true,
          canAdjustQuantities: false,
          canEditProducts: false,
          canConfirmOrders: false,
          canReceiveOrders: false,
          canEditInventory: false,
          canCreateOrders: false,
          canUpdateOrderStatus: false,
          canCreateNotes: false,
          canDeleteNotes: false,
          canManageSuppliers: false,
          canManageStaff: false,
          canEditCompanySettings: false,
          canInviteUsers: false,
          canManageSubscription: false,
          canDeleteCompany: false,
        );
        break;
      case 'staff':
      case 'bartender':
      default:
        base = const StaffPermissions(
          canViewInventory: true,
          canAdjustQuantities: true,
          canEditProducts: false,
          canConfirmOrders: false,
          canReceiveOrders: false,
          canEditInventory: true,
          canCreateOrders: true,
          canUpdateOrderStatus: false,
          canCreateNotes: true,
          canDeleteNotes: false,
          canManageSuppliers: false,
          canManageStaff: false,
          canEditCompanySettings: false,
          canInviteUsers: false,
          canManageSubscription: false,
          canDeleteCompany: false,
        );
    }

    if (overrides == null || overrides.isEmpty) {
      if (normalized == 'manager') {
        return base.copyWith(
          canManageStaff: false,
          canEditCompanySettings: false,
          canInviteUsers: false,
          canManageSubscription: false,
          canDeleteCompany: false,
        );
      }
      return base;
    }

    bool? readOverride(String key) => overrides[key];
    final overrideAdjust =
        readOverride('adjustQuantities') ?? readOverride('canEditInventory');
    final overrideCreateOrders =
        readOverride('createOrders') ?? readOverride('canCreateOrders');
    final overrideConfirmOrders =
        readOverride('confirmOrders') ??
        readOverride('canConfirmOrders') ??
        readOverride('canUpdateOrderStatus');
    final overrideReceiveOrders =
        readOverride('receiveOrders') ??
        readOverride('canReceiveOrders') ??
        readOverride('canUpdateOrderStatus');
    final overrideEditProducts =
        readOverride('editProducts') ?? readOverride('canEditProducts');

    final merged = base.copyWith(
      canViewInventory: readOverride('canViewInventory'),
      canAdjustQuantities: overrideAdjust,
      canEditProducts: overrideEditProducts,
      canConfirmOrders: overrideConfirmOrders,
      canReceiveOrders: overrideReceiveOrders,
      canEditInventory: overrideAdjust,
      canCreateOrders: overrideCreateOrders,
      canUpdateOrderStatus: readOverride('canUpdateOrderStatus'),
      canCreateNotes: readOverride('canCreateNotes'),
      canDeleteNotes: readOverride('canDeleteNotes'),
      canManageSuppliers: readOverride('canManageSuppliers'),
      canManageStaff: readOverride('canManageStaff'),
      canEditCompanySettings: readOverride('canEditCompanySettings'),
      canInviteUsers: readOverride('canInviteUsers'),
      canManageSubscription: readOverride('canManageSubscription'),
      canDeleteCompany: readOverride('canDeleteCompany'),
    );
    final derivedUpdateStatus = merged.canConfirmOrders || merged.canReceiveOrders;
    return merged.copyWith(
      canEditInventory: merged.canAdjustQuantities,
      canUpdateOrderStatus: derivedUpdateStatus,
    );
  }
}

enum PermissionAction {
  viewInventory,
  adjustQuantities,
  editInventory,
  editProducts,
  restockInventory,
  createOrders,
  confirmOrders,
  receiveOrders,
  updateOrderStatus,
  createNotes,
  deleteNotes,
  manageSuppliers,
  manageStaff,
  editCompanySettings,
  inviteUsers,
  manageSubscription,
  deleteCompany,
}

class PermissionService {
  const PermissionService();

  bool can(StaffPermissions permissions, PermissionAction action) {
    switch (action) {
      case PermissionAction.viewInventory:
        return permissions.canViewInventory;
      case PermissionAction.adjustQuantities:
        return permissions.canAdjustQuantities;
      case PermissionAction.editInventory:
        return permissions.canAdjustQuantities;
      case PermissionAction.editProducts:
        return permissions.canEditProducts;
      case PermissionAction.restockInventory:
        return permissions.canAdjustQuantities;
      case PermissionAction.createOrders:
        return permissions.canCreateOrders;
      case PermissionAction.confirmOrders:
        return permissions.canConfirmOrders;
      case PermissionAction.receiveOrders:
        return permissions.canReceiveOrders;
      case PermissionAction.updateOrderStatus:
        return permissions.canConfirmOrders || permissions.canReceiveOrders;
      case PermissionAction.createNotes:
        return permissions.canCreateNotes;
      case PermissionAction.deleteNotes:
        return permissions.canDeleteNotes;
      case PermissionAction.manageSuppliers:
        return permissions.canManageSuppliers;
      case PermissionAction.manageStaff:
        return permissions.canManageStaff;
      case PermissionAction.editCompanySettings:
        return permissions.canEditCompanySettings;
      case PermissionAction.inviteUsers:
        return permissions.canInviteUsers;
      case PermissionAction.manageSubscription:
        return permissions.canManageSubscription;
      case PermissionAction.deleteCompany:
        return permissions.canDeleteCompany;
    }
  }
}

class PlanFeatures {
  // TODO: Expand plan feature gating once lite plan requirements are finalized.
  const PlanFeatures({this.ordersEnabled = true, this.suppliersEnabled = true});

  final bool ordersEnabled;
  final bool suppliersEnabled;

  factory PlanFeatures.fromPlan(String? plan) {
    final normalized = (plan ?? 'full').trim().toLowerCase();
    switch (normalized) {
      case 'lite':
        return const PlanFeatures(
          ordersEnabled: false,
          suppliersEnabled: false,
        );
      default:
        return const PlanFeatures();
    }
  }

  bool allows(PermissionAction action) {
    switch (action) {
      case PermissionAction.createOrders:
      case PermissionAction.confirmOrders:
      case PermissionAction.receiveOrders:
      case PermissionAction.updateOrderStatus:
        return ordersEnabled;
      case PermissionAction.manageSuppliers:
        return suppliersEnabled;
      case PermissionAction.viewInventory:
      case PermissionAction.adjustQuantities:
      case PermissionAction.editInventory:
      case PermissionAction.editProducts:
      case PermissionAction.restockInventory:
      case PermissionAction.createNotes:
      case PermissionAction.deleteNotes:
      case PermissionAction.manageStaff:
      case PermissionAction.editCompanySettings:
      case PermissionAction.inviteUsers:
      case PermissionAction.manageSubscription:
      case PermissionAction.deleteCompany:
        return true;
    }
  }
}

final staffNavIndexProvider = StateProvider<int>((ref) => 0);

final permissionServiceProvider = Provider<PermissionService>(
  (ref) => const PermissionService(),
);

final planFeaturesProvider = Provider.autoDispose<PlanFeatures>((ref) {
  final companyId = ref.watch(activeCompanyIdProvider);
  if (companyId == null) {
    return const PlanFeatures();
  }
  final overridePlan = ref.watch(planOverrideProvider)[companyId];
  if (overridePlan != null) {
    return PlanFeatures.fromPlan(overridePlan);
  }
  final companyAsync = ref.watch(companyStreamProvider(companyId));
  return companyAsync.maybeWhen(
    data: (company) => PlanFeatures.fromPlan(company?.plan),
    orElse: () => const PlanFeatures(),
  );
});

final staffMemberProvider = StreamProvider.autoDispose<StaffUserModel?>((ref) {
  final session = ref.watch(staffSessionProvider);
  final companyId = ref.watch(activeCompanyIdProvider);
  if (session == null || companyId == null) {
    return Stream.value(null);
  }
  return ref
      .read(staffRepositoryProvider)
      .watchStaffUser(companyId: companyId, staffUserId: session.staffUserId);
});

final staffMembersProvider = StreamProvider.autoDispose
    .family<List<StaffUserModel>, String>((ref, companyId) {
      return ref.read(staffRepositoryProvider).watchStaff(companyId);
    });

final permissionCheckProvider = Provider.autoDispose
    .family<bool, PermissionAction>((ref, action) {
      final permissions = ref.watch(staffPermissionsProvider);
      final planFeatures = ref.watch(planFeaturesProvider);
      return ref.read(permissionServiceProvider).can(permissions, action) &&
          planFeatures.allows(action);
    });

final currentCompanyRoleProvider = Provider.autoDispose<String?>((ref) {
  final session = ref.watch(staffSessionProvider);
  if (session != null) {
    final staffAsync = ref.watch(staffMemberProvider);
    return staffAsync.maybeWhen(
      data: (staff) => staff?.role ?? 'staff',
      orElse: () => 'staff',
    );
  }

  final profile = ref
      .watch(userProfileProvider)
      .maybeWhen(data: (user) => user, orElse: () => null);
  if (profile == null) return null;

  final companyId = ref.watch(activeCompanyIdProvider);
  if (companyId == null) {
    return profile.role ?? 'owner';
  }

  final companyAsync = ref.watch(companyStreamProvider(companyId));
  return companyAsync.maybeWhen(
    data: (company) {
      if (company == null) {
        return profile.role ?? 'owner';
      }
      if (company.ownerIds.contains(profile.id)) {
        return 'owner';
      }
      final email = profile.email?.toLowerCase();
      if (email != null &&
          company.partnerEmails
              .map((value) => value.toLowerCase())
              .contains(email)) {
        return 'partner';
      }
      return profile.role ?? 'owner';
    },
    orElse: () => profile.role ?? 'owner',
  );
});

final staffPermissionsProvider = Provider<StaffPermissions>((ref) {
  final session = ref.watch(staffSessionProvider);
  if (session == null) {
    final role = ref.watch(currentCompanyRoleProvider);
    return StaffPermissions.fromRole(role ?? 'owner');
  }
  final staffAsync = ref.watch(staffMemberProvider);
  final staff = staffAsync.valueOrNull;
  if (staff != null) {
    return StaffPermissions.fromRole(staff.role, overrides: staff.permissions);
  }
  // Keep staff flows usable while profile stream initializes or transiently fails.
  return StaffPermissions.fromRole('staff');
});

// TODO: Add a permissions editor for staff roles.
