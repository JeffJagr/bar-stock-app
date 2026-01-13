part of '../../app.dart';

final ownerCompaniesProvider =
    FutureProvider.autoDispose.family<List<CompanyModel>, _OwnerCompaniesKey>(
  (ref, key) {
    return ref.read(companyRepositoryProvider).fetchCompaniesForOwner(
          uid: key.uid,
          email: key.email,
        );
  },
);

class _OwnerCompaniesKey {
  const _OwnerCompaniesKey({
    required this.uid,
    required this.email,
  });

  final String uid;
  final String? email;
}

final adminModeProvider = StateProvider<bool>((ref) => false);

// TODO: Replace adminModeProvider with a real admin flag from auth claims.
// TODO: Add owner dashboard provider (cross-company metrics).
// TODO: Add network analytics providers (orders/notes rollups).
// TODO: Wire AdminCheckScreen plan toggle to CompanyRepository.
