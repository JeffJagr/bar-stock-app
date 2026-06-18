part of '../../app.dart';

class AuthFormState {
  const AuthFormState({
    this.isLoading = false,
    this.errorMessage,
  });

  final bool isLoading;
  final String? errorMessage;

  AuthFormState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthFormState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

final adminClaimProvider = StreamProvider<bool>((ref) {
  return FirebaseAuth.instance.idTokenChanges().asyncMap((user) async {
    if (user == null) return false;
    try {
      final result = await user.getIdTokenResult();
      final claims = result.claims ?? const <String, dynamic>{};
      return claims['admin'] == true;
    } catch (_) {
      return false;
    }
  });
});

final isAdminProvider = Provider<bool>((ref) {
  final claimAsync = ref.watch(adminClaimProvider);
  return claimAsync.maybeWhen(
    data: (value) => value,
    orElse: () => false,
  );
});

final staffSessionProvider = StateProvider<StaffAuthSession?>((ref) => null);

final userProfileProvider =
    StateNotifierProvider<UserProfileController, AsyncValue<UserModel?>>(
  (ref) => UserProfileController(ref),
);

final userProfileSyncProvider = Provider<void>((ref) {
  ref.listen<AsyncValue<User?>>(authStateProvider, (previous, next) {
    if (!next.hasValue) return;
    final user = next.value;
    final controller = ref.read(userProfileProvider.notifier);
    if (user == null) {
      controller.clear();
    } else {
      unawaited(controller.loadProfile(user.uid));
    }
  });
});

final ownerSignInControllerProvider =
    StateNotifierProvider.autoDispose<OwnerSignInController, AuthFormState>(
  (ref) => OwnerSignInController(ref),
);

final ownerSignUpControllerProvider =
    StateNotifierProvider.autoDispose<OwnerSignUpController, AuthFormState>(
  (ref) => OwnerSignUpController(ref),
);

final staffLoginControllerProvider =
    StateNotifierProvider.autoDispose<StaffLoginController, AuthFormState>(
  (ref) => StaffLoginController(ref),
);

class OwnerSignInController extends StateNotifier<AuthFormState> {
  OwnerSignInController(this.ref) : super(const AuthFormState());

  final Ref ref;

  Future<bool> signInOwner({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(authRepositoryProvider).signInOwner(
            email: email,
            password: password,
          );
      await FirebaseAuth.instance.currentUser?.getIdTokenResult(true);
      ref.read(staffSessionProvider.notifier).state = null;
      await ref.read(userProfileProvider.notifier).loadCurrentUser();
      ref.read(activeCompanyIdProvider.notifier).clearActiveCompany();
      state = state.copyWith(isLoading: false);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthError(e, fallback: 'Failed to sign in.'),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthError(e, fallback: 'Something went wrong.'),
      );
      return false;
    }
  }
}

class OwnerSignUpController extends StateNotifier<AuthFormState> {
  OwnerSignUpController(this.ref) : super(const AuthFormState());

  final Ref ref;

  Future<bool> signUpOwner({
    required String email,
    required String password,
    String? name,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(authRepositoryProvider).signUpOwner(
            email: email,
            password: password,
            name: name,
          );
      await FirebaseAuth.instance.currentUser?.getIdTokenResult(true);
      ref.read(staffSessionProvider.notifier).state = null;
      await ref.read(userProfileProvider.notifier).loadCurrentUser();
      ref.read(activeCompanyIdProvider.notifier).clearActiveCompany();
      state = state.copyWith(isLoading: false);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthError(e, fallback: 'Failed to sign up.'),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthError(e, fallback: 'Something went wrong.'),
      );
      return false;
    }
  }
}

class StaffLoginController extends StateNotifier<AuthFormState> {
  StaffLoginController(this.ref) : super(const AuthFormState());

  final Ref ref;

  Future<bool> signInStaff({
    required String companyCode,
    required String pin,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await ref.read(authRepositoryProvider).signInStaff(
            companyCode: companyCode,
            pin: pin,
          );
      ref
          .read(activeCompanyIdProvider.notifier)
          .setActiveCompany(session.companyId);
      ref.read(staffSessionProvider.notifier).state = session;
      ref.read(userProfileProvider.notifier).clear();
      state = state.copyWith(isLoading: false);
      return true;
    } on StateError catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } on FirebaseException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthError(e, fallback: 'Something went wrong.'),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: mapAuthError(e, fallback: 'Something went wrong.'),
      );
      return false;
    }
  }
}

class UserProfileController extends StateNotifier<AsyncValue<UserModel?>> {
  UserProfileController(this.ref) : super(const AsyncValue.data(null));

  final Ref ref;
  String? _loadedUserId;

  Future<void> loadCurrentUser() async {
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user == null) {
      clear();
      return;
    }
    await loadProfile(user.uid);
  }

  Future<void> loadProfile(String uid) async {
    final normalized = uid.trim();
    if (normalized.isEmpty) {
      clear();
      return;
    }
    if (_loadedUserId == normalized && state.hasValue) {
      return;
    }
    state = const AsyncValue.loading();
    try {
      final profile =
          await ref.read(userRepositoryProvider).fetchUserProfile(normalized);
      _loadedUserId = normalized;
      state = AsyncValue.data(profile);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  void clear() {
    _loadedUserId = null;
    state = const AsyncValue.data(null);
  }
}

String mapAuthError(Object error, {String fallback = 'Something went wrong.'}) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-not-found':
        return 'No account found for that email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'email-already-in-use':
        return 'That email is already in use. Try logging in.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'user-disabled':
        return 'This account has been disabled. Contact support.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'operation-not-allowed':
        return 'This sign-in method is not enabled.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
    }
    return error.message ?? fallback;
  }

  if (error is FirebaseException) {
    if (error.code == 'unavailable') {
      return 'Service unavailable. Please try again.';
    }
    if (error.code == 'permission-denied') {
      return 'Permission denied. Please check your access.';
    }
    return error.message ?? fallback;
  }

  if (error is StateError) {
    return error.message;
  }

  return fallback;
}
