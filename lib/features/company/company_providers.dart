part of '../../app.dart';

class _CompanyListArgs {
  const _CompanyListArgs({required this.uid, required this.email});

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

final companyListProvider = FutureProvider.autoDispose
    .family<List<CompanyModel>, _CompanyListArgs>((ref, args) {
      return ref
          .read(companyRepositoryProvider)
          .fetchCompaniesForOwner(uid: args.uid, email: args.email);
    });

final companyStreamProvider = StreamProvider.autoDispose
    .family<CompanyModel?, String>((ref, companyId) {
      return ref.read(companyRepositoryProvider).watchCompany(companyId);
    });

final companyInvitesProvider = StreamProvider.autoDispose
    .family<List<CompanyInviteModel>, String>((ref, email) {
      return ref.read(companyRepositoryProvider).watchInvitesForEmail(email);
    });

final auditLogsProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, companyId) {
      return ref.read(companyRepositoryProvider).watchAuditLogs(companyId);
    });

class BackupReminderState {
  const BackupReminderState({required this.shouldShow, this.lastBackupAt});

  final bool shouldShow;
  final DateTime? lastBackupAt;
}

final backupReminderProvider = FutureProvider.autoDispose
    .family<BackupReminderState, String>((ref, companyId) async {
      final prefs = await SharedPreferences.getInstance();
      final lastBackupKey = 'backup_last_$companyId';
      final dismissedKey = 'backup_dismissed_$companyId';
      final now = DateTime.now();
      final lastMs = prefs.getInt(lastBackupKey);
      final dismissedMs = prefs.getInt(dismissedKey);
      final lastBackupAt = lastMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastMs);
      final dismissedAt = dismissedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(dismissedMs);

      final needsBackup =
          lastBackupAt == null ||
          now.difference(lastBackupAt) >= const Duration(days: 7);
      final dismissedRecently =
          dismissedAt != null &&
          now.difference(dismissedAt) < const Duration(days: 2);
      return BackupReminderState(
        shouldShow: needsBackup && !dismissedRecently,
        lastBackupAt: lastBackupAt,
      );
    });

class CompanySwitchState {
  const CompanySwitchState({this.isLoading = false, this.errorMessage});

  final bool isLoading;
  final String? errorMessage;

  CompanySwitchState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CompanySwitchState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

final companySwitchControllerProvider =
    StateNotifierProvider.autoDispose<
      CompanySwitchController,
      CompanySwitchState
    >((ref) => CompanySwitchController(ref));

class CompanySwitchController extends StateNotifier<CompanySwitchState> {
  CompanySwitchController(this.ref) : super(const CompanySwitchState());

  final Ref ref;

  Future<bool> switchCompany(String companyId) async {
    final normalized = companyId.trim();
    if (normalized.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Company is missing.',
      );
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);

    final staffSession = ref.read(staffSessionProvider);
    if (staffSession != null) {
      if (staffSession.companyId != normalized) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Staff access is limited to your assigned company.',
        );
        return false;
      }
      ref.read(activeCompanyIdProvider.notifier).setActiveCompany(normalized);
      state = state.copyWith(isLoading: false);
      return true;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Sign in to switch companies.',
      );
      return false;
    }

    var hasAccess = false;
    final profile = ref.read(userProfileProvider).value;
    if (profile != null && profile.companyIds.isNotEmpty) {
      hasAccess = profile.companyIds.contains(normalized);
    } else {
      final companies = await ref
          .read(companyRepositoryProvider)
          .fetchCompaniesForOwner(uid: user.uid, email: user.email);
      hasAccess = companies.any((company) => company.id == normalized);
    }

    if (!hasAccess) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'You do not have access to this company.',
      );
      return false;
    }

    ref.read(activeCompanyIdProvider.notifier).setActiveCompany(normalized);
    state = state.copyWith(isLoading: false);
    return true;
  }
}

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
      warningMessage: clearWarning
          ? null
          : warningMessage ?? this.warningMessage,
    );
  }
}

final companyActionControllerProvider =
    StateNotifierProvider.autoDispose<
      CompanyActionController,
      CompanyActionState
    >((ref) => CompanyActionController(ref));

class CompanyActionController extends StateNotifier<CompanyActionState> {
  CompanyActionController(this.ref) : super(const CompanyActionState());

  final Ref ref;

  Future<String?> createCompany({required String name}) async {
    if (!_ensureOnline()) return null;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearWarning: true,
    );
    try {
      final result = await ref
          .read(companyRepositoryProvider)
          .createCompany(name: name);
      String? warningMessage;
      if (kDebugMode) {
        try {
          await ref
              .read(companyRepositoryProvider)
              .seedCompanyData(companyId: result.companyId);
        } catch (e) {
          warningMessage = _combineWarnings(
            warningMessage,
            'Company created, but sample data could not be added: $e',
          );
        }
      }
      if (!result.staffPinCreated) {
        warningMessage = _combineWarnings(
          warningMessage,
          'Company created, but staff login code could not be saved. '
          'Staff login may fail until permissions are fixed.',
        );
      }
      state = state.copyWith(isLoading: false, warningMessage: warningMessage);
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
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(companyRepositoryProvider)
          .renameCompany(companyId: companyId, name: name);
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
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(companyRepositoryProvider)
          .invitePartner(companyId: companyId, email: email);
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

  Future<bool> acceptInvite({
    required String companyId,
    required String email,
    required String userId,
  }) async {
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(companyRepositoryProvider)
          .acceptInvite(companyId: companyId, email: email, userId: userId);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to accept invite: $e',
      );
      return false;
    }
  }

  Future<bool> declineInvite({
    required String companyId,
    required String email,
    required String userId,
  }) async {
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(companyRepositoryProvider)
          .declineInvite(companyId: companyId, email: email, userId: userId);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to decline invite: $e',
      );
      return false;
    }
  }

  Future<bool> leaveCompany({
    required String companyId,
    required String userId,
    String? email,
  }) async {
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(companyRepositoryProvider)
          .leaveCompany(companyId: companyId, userId: userId, email: email);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to leave company: $e',
      );
      return false;
    }
  }

  Future<bool> deleteCompany({
    required String companyId,
    required String userId,
  }) async {
    if (!_ensureOnline()) return false;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(companyRepositoryProvider)
          .requestCompanyDeletion(companyId: companyId, userId: userId);
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to delete company: $e',
      );
      return false;
    }
  }

  String _combineWarnings(String? current, String next) {
    if (current == null || current.isEmpty) {
      return next;
    }
    return '$current\n$next';
  }

  bool _ensureOnline() {
    final isOnline = ref.read(isOnlineProvider);
    if (isOnline) return true;
    state = state.copyWith(
      isLoading: false,
      errorMessage: 'You are offline. Please reconnect and try again.',
    );
    return false;
  }
}

// TODO: Seed sample data for new companies (optional template).
