import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'models/models.dart';
import 'repositories/auth_repository.dart';
import 'repositories/repository_providers.dart';

// ignore_for_file: library_private_types_in_public_api, unnecessary_underscores, deprecated_member_use, unnecessary_cast, use_build_context_synchronously

part 'shared/utils/app_state.dart';
part 'models/company_summary.dart';
part 'models/order.dart';
part 'models/product.dart';
part 'models/staff_user.dart';
part 'models/supplier.dart';
part 'repositories/firestore_providers.dart';
part 'router/app_router.dart';
part 'shared/theme/app_theme.dart';
part 'shared/utils/formatters.dart';
part 'shared/utils/validators.dart';
part 'shared/utils/debouncer.dart';
part 'shared/widgets/supplier_dropdown.dart';
part 'shared/widgets/smart_card.dart';
part 'shared/widgets/smart_button.dart';
part 'shared/widgets/quantity_slider.dart';
part 'shared/widgets/loading_overlay.dart';
part 'features/auth/auth_providers.dart';
part 'features/auth/auth_screens.dart';
part 'features/company/company_providers.dart';
part 'features/company/company_screens.dart';
part 'features/inventory/inventory_providers.dart';
part 'features/inventory/inventory_screens.dart';
part 'features/orders/orders_providers.dart';
part 'features/orders/orders_screens.dart';
part 'features/notes/notes_providers.dart';
part 'features/notes/notes_screen.dart';
part 'features/owner/owner_home_screen.dart';
part 'features/owner/owner_providers.dart';
part 'features/staff/staff_providers.dart';
part 'features/staff/staff_screens.dart';
part 'features/suppliers/suppliers_screens.dart';

Future<Widget> bootstrapApp() async {
  final initialRoute = await _determineInitialRoute();
  final overrides = <Override>[];
  if (_bootstrapCompanyId != null) {
    overrides.add(
      activeCompanyIdProvider.overrideWith(
        (ref) => _bootstrapCompanyId,
      ),
    );
  }

  return ProviderScope(
    overrides: overrides,
    child: SmartBarApp(initialRoute: initialRoute),
  );
}

Future<String> _determineInitialRoute() async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    return RoleSelectionScreen.routeName;
  }

  if (user.isAnonymous) {
    await FirebaseAuth.instance.signOut();
    return RoleSelectionScreen.routeName;
  }

  try {
    final companies = await FirebaseFirestore.instance
        .collection('companies')
        .where('ownerIds', arrayContains: user.uid)
        .limit(2)
        .get();
    if (companies.docs.length == 1) {
      _bootstrapCompanyId = companies.docs.first.id;
      return OwnerHomeScreen.routeName;
    }
  } catch (_) {
    // Fall back to company selection if lookup fails.
  }
  return CompanySelectionScreen.routeName;
}

class SmartBarApp extends StatelessWidget {
  SmartBarApp({super.key, required this.initialRoute})
      : _router = AppRouter.router(initialLocation: initialRoute);

  final String initialRoute;
  final GoRouter _router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Smart Bar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: _router,
    );
  }
}
