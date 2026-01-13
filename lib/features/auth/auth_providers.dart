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

final staffSessionProvider = StateProvider<StaffAuthSession?>((ref) => null);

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
      ref.read(activeCompanyIdProvider.notifier).state = null;
      state = state.copyWith(isLoading: false);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message ?? 'Failed to sign in. Please try again.',
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Something went wrong. Please try again.',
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
      ref.read(activeCompanyIdProvider.notifier).state = null;
      state = state.copyWith(isLoading: false);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message ?? 'Failed to sign up. Please try again.',
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Something went wrong. Please try again.',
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
      ref.read(activeCompanyIdProvider.notifier).state = session.companyId;
      ref.read(staffSessionProvider.notifier).state = session;
      state = state.copyWith(isLoading: false);
      return true;
    } on StateError catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } on FirebaseException catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.message ?? 'Something went wrong. Please try again.',
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }
}

// TODO: Map Firebase auth errors to friendly UI messages via a shared helper.
// TODO: Store user profile in a global provider after auth completes.
