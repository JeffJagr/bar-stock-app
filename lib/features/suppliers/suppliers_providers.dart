part of '../../app.dart';

final suppliersStreamProvider =
    StreamProvider.autoDispose.family<List<SupplierModel>, String>(
  (ref, companyId) {
    if (companyId.trim().isEmpty) {
      return Stream.value(const <SupplierModel>[]);
    }
    return ref.read(suppliersRepositoryProvider).watchSuppliers(companyId);
  },
);
