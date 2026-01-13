part of '../../app.dart';

class _CompanyListArgs {
  const _CompanyListArgs({
    required this.uid,
    required this.email,
  });

  final String uid;
  final String? email;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is _CompanyListArgs &&
        other.uid == uid &&
        other.email == email;
  }

  @override
  int get hashCode => Object.hash(uid, email);
}

final companyListProvider =
    FutureProvider.autoDispose.family<List<CompanyModel>, _CompanyListArgs>(
  (ref, args) {
    return ref.read(companyRepositoryProvider).fetchCompaniesForOwner(
          uid: args.uid,
          email: args.email,
        );
  },
);

final companyStreamProvider =
    StreamProvider.autoDispose.family<CompanyModel?, String>(
  (ref, companyId) {
    return ref.read(companyRepositoryProvider).watchCompany(companyId);
  },
);

class CompanyActionState {
  const CompanyActionState({
    this.isLoading = false,
    this.errorMessage,
    this.warningMessage,
  });

  final bool isLoading;
  final String? errorMessage;
  final String? warningMessage;

  CompanyActionState copyWith({
    bool? isLoading,
    String? errorMessage,
    String? warningMessage,
    bool clearError = false,
    bool clearWarning = false,
  }) {
    return CompanyActionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      warningMessage:
          clearWarning ? null : warningMessage ?? this.warningMessage,
    );
  }
}

final companyActionControllerProvider =
    StateNotifierProvider.autoDispose<CompanyActionController, CompanyActionState>(
  (ref) => CompanyActionController(ref),
);

class CompanyActionController extends StateNotifier<CompanyActionState> {
  CompanyActionController(this.ref) : super(const CompanyActionState());

  final Ref ref;

  Future<String?> createCompany({
    required String name,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearWarning: true,
    );
    try {
      final result = await ref.read(companyRepositoryProvider).createCompany(
            name: name,
          );
      state = state.copyWith(
        isLoading: false,
        warningMessage: result.staffPinCreated
            ? null
            : 'Company created, but staff login code could not be saved. '
                'Staff login may fail until permissions are fixed.',
      );
      return result.companyId;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to create company: $e',
      );
      return null;
    }
  }

  Future<bool> renameCompany({
    required String companyId,
    required String name,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(companyRepositoryProvider).renameCompany(
            companyId: companyId,
            name: name,
          );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to rename company: $e',
      );
      return false;
    }
  }

  Future<bool> invitePartner({
    required String companyId,
    required String email,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(companyRepositoryProvider).invitePartner(
            companyId: companyId,
            email: email,
          );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to invite partner: $e',
      );
      return false;
    }
  }
}

// TODO: Add company switching provider (persist last active company).
// TODO: Add company invite/leave workflow providers.
// TODO: Seed sample data for new companies (optional template).
