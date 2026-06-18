part of '../app.dart';

class AppRouter {
  static GoRouter router({required String initialLocation}) {
    // TODO: Switch remaining detail routes to path params (e.g., products).
    return GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/',
          name: 'root',
          builder: (context, state) => const RoleSelectionScreen(),
        ),
        GoRoute(
          path: RoleSelectionScreen.routeName,
          name: RoleSelectionScreen.routeName,
          builder: (context, state) => const RoleSelectionScreen(),
        ),
        GoRoute(
          path: OwnerLoginScreen.routeName,
          name: OwnerLoginScreen.routeName,
          builder: (context, state) => const OwnerLoginScreen(),
        ),
        GoRoute(
          path: OwnerSignUpScreen.routeName,
          name: OwnerSignUpScreen.routeName,
          builder: (context, state) => const OwnerSignUpScreen(),
        ),
        GoRoute(
          path: StaffLoginScreen.routeName,
          name: StaffLoginScreen.routeName,
          builder: (context, state) => const StaffLoginScreen(),
        ),
        GoRoute(
          path: CompanySelectionScreen.routeName,
          name: CompanySelectionScreen.routeName,
          builder: (context, state) => const CompanySelectionScreen(),
        ),
        GoRoute(
          path: CompanyCreateScreen.routeName,
          name: CompanyCreateScreen.routeName,
          builder: (context, state) => const CompanyCreateScreen(),
        ),
        GoRoute(
          path: OwnerHomeScreen.routeName,
          name: OwnerHomeScreen.routeName,
          builder: (context, state) => const OwnerHomeScreen(),
        ),
        GoRoute(
          path: OwnerDashboardScreen.routeName,
          name: OwnerDashboardScreen.routeName,
          builder: (context, state) => const OwnerDashboardScreen(),
        ),
        GoRoute(
          path: AdminCheckScreen.routeName,
          name: AdminCheckScreen.routeName,
          builder: (context, state) => const AdminCheckScreen(),
        ),
        GoRoute(
          path: InventoryScreen.routeName,
          name: InventoryScreen.routeName,
          builder: (context, state) => const InventoryScreen(),
        ),
        GoRoute(
          path: OrdersScreen.routeName,
          name: OrdersScreen.routeName,
          builder: (context, state) => const OrdersScreen(),
        ),
        GoRoute(
          path: NotesScreen.routeName,
          name: NotesScreen.routeName,
          builder: (context, state) => const NotesScreen(),
        ),
        GoRoute(
          path: SuppliersScreen.routeName,
          name: SuppliersScreen.routeName,
          builder: (context, state) => const SuppliersScreen(),
        ),
        GoRoute(
          path: SettingsScreen.routeName,
          name: SettingsScreen.routeName,
          builder: (context, state) => const SettingsScreen(),
        ),
        GoRoute(
          path: CompanyHistoryScreen.routeName,
          name: CompanyHistoryScreen.routeName,
          builder: (context, state) => const CompanyHistoryScreen(),
        ),
        GoRoute(
          path: StaffHomeScreen.routeName,
          name: StaffHomeScreen.routeName,
          builder: (context, state) => const StaffHomeScreen(),
        ),
        GoRoute(
          path: AddEditProductScreen.routeName,
          name: AddEditProductScreen.routeName,
          builder: (context, state) => const AddEditProductScreen(),
        ),
        GoRoute(
          path: AddEditSupplierScreen.routeName,
          name: AddEditSupplierScreen.routeName,
          builder: (context, state) {
            final supplier = state.extra as SupplierModel?;
            return AddEditSupplierScreen(supplier: supplier);
          },
        ),
        GoRoute(
          path: OrderDetailScreen.routeName,
          name: OrderDetailScreen.routeName,
          builder: (context, state) {
            final extra = state.extra;
            final paramId = state.pathParameters['orderId'];
            if (extra is _OrderDetailArgs) {
              return OrderDetailScreen(
                orderId: paramId ?? extra.orderId,
                allowStatusChanges: extra.allowStatusChanges,
              );
            }
            final orderId = paramId ?? (extra as String?);
            return OrderDetailScreen(orderId: orderId);
          },
        ),
        GoRoute(
          path: OrderCreateScreen.routeName,
          name: OrderCreateScreen.routeName,
          builder: (context, state) {
            final productId = state.extra as String?;
            return OrderCreateScreen(initialProductId: productId);
          },
        ),
        GoRoute(
          path: StaffListScreen.routeName,
          name: StaffListScreen.routeName,
          builder: (context, state) => const StaffListScreen(),
        ),
        GoRoute(
          path: AddStaffScreen.routeName,
          name: AddStaffScreen.routeName,
          builder: (context, state) => const AddStaffScreen(),
        ),
      ],
      redirect: (context, state) {
        bool requiresCompany(String location) {
          return location.startsWith(OwnerHomeScreen.routeName) ||
              location.startsWith(InventoryScreen.routeName) ||
              location.startsWith(OrdersScreen.routeName) ||
              location.startsWith(OrderCreateScreen.routeName) ||
              location.startsWith(NotesScreen.routeName) ||
              location.startsWith(SuppliersScreen.routeName) ||
              location.startsWith(SettingsScreen.routeName) ||
              location.startsWith(CompanyHistoryScreen.routeName) ||
              location.startsWith(AddEditProductScreen.routeName) ||
              location.startsWith(AddEditSupplierScreen.routeName) ||
              location.startsWith(StaffListScreen.routeName) ||
              location.startsWith(AddStaffScreen.routeName);
        }

        final user = FirebaseAuth.instance.currentUser;
        final location = state.uri.path;
        final isAuthRoute =
            location == '/' ||
            location == RoleSelectionScreen.routeName ||
            location == OwnerLoginScreen.routeName ||
            location == OwnerSignUpScreen.routeName ||
            location == StaffLoginScreen.routeName;

        if (user == null) {
          return isAuthRoute ? null : RoleSelectionScreen.routeName;
        }

        final container = ProviderScope.containerOf(context, listen: false);
        final staffSession = container.read(staffSessionProvider);
        final activeCompanyId = container.read(activeCompanyIdProvider);

        if (user.isAnonymous && staffSession == null) {
          return RoleSelectionScreen.routeName;
        }

        if (isAuthRoute) {
          if (staffSession != null) {
            return StaffHomeScreen.routeName;
          }
          if (activeCompanyId != null) {
            return OwnerHomeScreen.routeName;
          }
          return CompanySelectionScreen.routeName;
        }

        if (staffSession != null) {
          if (!location.startsWith(StaffHomeScreen.routeName)) {
            return StaffHomeScreen.routeName;
          }
          return null;
        }

        if (location.startsWith(StaffHomeScreen.routeName)) {
          return activeCompanyId != null
              ? OwnerHomeScreen.routeName
              : CompanySelectionScreen.routeName;
        }

        if (activeCompanyId == null && requiresCompany(location)) {
          return CompanySelectionScreen.routeName;
        }

        if (activeCompanyId != null) {
          final canManageSuppliers = container.read(
            permissionCheckProvider(PermissionAction.manageSuppliers),
          );
          if (!canManageSuppliers &&
              location.startsWith(SuppliersScreen.routeName)) {
            // TODO: Redirect to upgrade screen once premium upsell UI exists.
            return SettingsScreen.routeName;
          }

          final canCreateOrders = container.read(
            permissionCheckProvider(PermissionAction.createOrders),
          );
          if (!canCreateOrders &&
              location.startsWith(OrderCreateScreen.routeName)) {
            // TODO: Redirect to upgrade screen once premium upsell UI exists.
            return SettingsScreen.routeName;
          }
        }

        return null;
      },
    );
  }
}
