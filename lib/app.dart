import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/models.dart';
import 'repositories/auth_repository.dart';
import 'repositories/inventory_repository.dart';
import 'repositories/repository_providers.dart';
import 'services/service_providers.dart';

// ignore_for_file: library_private_types_in_public_api, unnecessary_underscores, deprecated_member_use, unnecessary_cast, use_build_context_synchronously

part 'shared/utils/app_state.dart';
part 'router/app_router.dart';
part 'shared/theme/app_theme.dart';
part 'shared/utils/formatters.dart';
part 'shared/utils/validators.dart';
part 'shared/utils/debouncer.dart';
part 'shared/utils/export_actions.dart';
part 'shared/widgets/supplier_dropdown.dart';
part 'shared/widgets/smart_card.dart';
part 'shared/widgets/smart_button.dart';
part 'shared/widgets/quantity_slider.dart';
part 'shared/widgets/loading_overlay.dart';
part 'shared/widgets/connectivity_banner.dart';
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
part 'features/suppliers/suppliers_providers.dart';

Future<Widget> bootstrapApp() async {
  final initialRoute = await _determineInitialRoute();
  return ProviderScope(child: SmartBarApp(initialRoute: initialRoute));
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
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final userData = userDoc.data();
    if (userData != null) {
      final companyIds = userData['companyIds'];
      if (companyIds is List) {
        final ids = companyIds.whereType<String>().toList();
        if (ids.isNotEmpty) {
          final persisted = await _loadPersistedActiveCompanyId(user.uid);
          if (persisted != null && ids.contains(persisted)) {
            _bootstrapCompanyId = persisted;
            return OwnerHomeScreen.routeName;
          }
          if (persisted != null && !ids.contains(persisted)) {
            await _clearPersistedActiveCompanyId(user.uid);
          }
          if (ids.length == 1) {
            _bootstrapCompanyId = ids.first;
            return OwnerHomeScreen.routeName;
          }
        }
      }
    }

    final legacyCompanies = await FirebaseFirestore.instance
        .collection('companies')
        .where('ownerIds', arrayContains: user.uid)
        .limit(2)
        .get();
    if (legacyCompanies.docs.length == 1) {
      _bootstrapCompanyId = legacyCompanies.docs.first.id;
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'companyIds': FieldValue.arrayUnion([_bootstrapCompanyId]),
      }, SetOptions(merge: true));
      return OwnerHomeScreen.routeName;
    }
  } catch (_) {
    // Fall back to company selection if lookup fails.
  }
  return CompanySelectionScreen.routeName;
}

void disposeControllerLater(TextEditingController controller) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    controller.dispose();
  });
}

void disposeControllersLater(Iterable<TextEditingController> controllers) {
  if (controllers.isEmpty) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    for (final controller in controllers) {
      controller.dispose();
    }
  });
}

class SmartBarApp extends ConsumerWidget {
  SmartBarApp({super.key, required this.initialRoute})
    : _router = AppRouter.router(initialLocation: initialRoute);

  final String initialRoute;
  final GoRouter _router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(userProfileSyncProvider);
    final themeSeed = ref.watch(activeThemeSeedProvider);
    return MaterialApp.router(
      title: 'Smart Bar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(seed: themeSeed),
      darkTheme: AppTheme.dark(seed: themeSeed),
      themeMode: ThemeMode.system,
      routerConfig: _router,
      builder: (context, child) =>
          ConnectivityBanner(child: child ?? const SizedBox.shrink()),
    );
  }
}
