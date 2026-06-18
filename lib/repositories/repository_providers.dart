import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/services.dart';
import 'auth_repository.dart';
import 'company_repository.dart';
import 'inventory_repository.dart';
import 'notes_repository.dart';
import 'orders_repository.dart';
import 'staff_repository.dart';
import 'suppliers_repository.dart';
import 'user_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.read(firebaseServiceProvider),
    ref.read(loggerServiceProvider),
  );
});

final companyRepositoryProvider = Provider<CompanyRepository>((ref) {
  return CompanyRepository(ref.read(firebaseServiceProvider));
});

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  return InventoryRepository(ref.read(firebaseServiceProvider));
});

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepository(
    ref.read(firebaseServiceProvider),
    inventoryRepository: ref.read(inventoryRepositoryProvider),
  );
});

final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  return NotesRepository(ref.read(firebaseServiceProvider));
});

final suppliersRepositoryProvider = Provider<SuppliersRepository>((ref) {
  return SuppliersRepository(ref.read(firebaseServiceProvider));
});

final staffRepositoryProvider = Provider<StaffRepository>((ref) {
  return StaffRepository(ref.read(firebaseServiceProvider));
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.read(firebaseServiceProvider));
});

// TODO: Add fake repositories for testing/offline mode.
// TODO: Add architecture boundary checks (lint/CI) so features only depend on repos/services.
