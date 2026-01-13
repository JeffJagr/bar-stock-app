part of '../app.dart';

class AppRouter {
  static GoRouter router({required String initialLocation}) {
    // TODO: Switch detail routes to path params (e.g., /orders/:id) for deep-linkable URLs.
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
            final supplier = state.extra as _Supplier?;
            return AddEditSupplierScreen(supplier: supplier);
          },
        ),
        GoRoute(
          path: OrderDetailScreen.routeName,
          name: OrderDetailScreen.routeName,
          builder: (context, state) {
            final extra = state.extra;
            if (extra is _OrderDetailArgs) {
              return OrderDetailScreen(
                orderId: extra.orderId,
                allowStatusChanges: extra.allowStatusChanges,
              );
            }
            final orderId = extra as String?;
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
        final user = FirebaseAuth.instance.currentUser;
        final location = state.uri.path;
        final isAuthRoute = location == '/' ||
            location == RoleSelectionScreen.routeName ||
            location == OwnerLoginScreen.routeName ||
            location == OwnerSignUpScreen.routeName ||
            location == StaffLoginScreen.routeName;

        if (user == null && !isAuthRoute) {
          return RoleSelectionScreen.routeName;
        }
        // TODO: Add role/plan-based redirects once owner/staff access rules are formalized.
        return null;
      },
    );
  }
}
