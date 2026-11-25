import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/storage/shared_prefs_service.dart';
import '../data/auth_repository.dart';
import '../models/app_user.dart';
import '../../profile/models/bank_account_details.dart';

final Provider<DioClient> dioClientProvider = Provider<DioClient>(
  (ref) => DioClient(
    onUnauthorized: () =>
        ref.read(authControllerProvider.notifier).expireSession(),
  ),
);
final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>(
      (ref) => AuthRepository(ref.watch(dioClientProvider)),
    );

class AuthState {
  const AuthState({this.user, this.loading = false});
  final AppUser? user;
  final bool loading;
  bool get isLoggedIn => user != null;

  AuthState copyWith({AppUser? user, bool? loading, bool clearUser = false}) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      loading: loading ?? this.loading,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repository)
    : super(AuthState(user: SharedPrefsService.user));

  final AuthRepository _repository;

  Future<void> login(String email, String password) async {
    state = state.copyWith(loading: true);
    try {
      final result = await _repository.login(email, password);
      await SharedPrefsService.saveSession(result.token, result.user);
      state = AuthState(user: result.user);
    } catch (_) {
      state = state.copyWith(loading: false);
      rethrow;
    }
  }

  Future<String> forgotPassword(String email) async {
    state = state.copyWith(loading: true);
    try {
      final message = await _repository.forgotPassword(email);
      state = state.copyWith(loading: false);
      return message;
    } catch (_) {
      state = state.copyWith(loading: false);
      rethrow;
    }
  }

  Future<String> resetPassword({
    required String email,
    required String otp,
    required String password,
    required String passwordConfirmation,
  }) async {
    state = state.copyWith(loading: true);
    try {
      final message = await _repository.resetPassword(
        email: email,
        otp: otp,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      state = state.copyWith(loading: false);
      return message;
    } catch (_) {
      state = state.copyWith(loading: false);
      rethrow;
    }
  }

  Future<String> updatePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    state = state.copyWith(loading: true);
    try {
      final message = await _repository.updatePassword(
        currentPassword: currentPassword,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      state = state.copyWith(loading: false);
      return message;
    } catch (_) {
      state = state.copyWith(loading: false);
      rethrow;
    }
  }

  Future<AppUser> refreshProfile() async {
    final user = await _repository.profile();
    final token = SharedPrefsService.token;
    if (token != null) {
      await SharedPrefsService.saveSession(token, user);
    }
    state = state.copyWith(user: user);
    return user;
  }

  Future<AppUser> updateProfile(Map<String, dynamic> payload) async {
    state = state.copyWith(loading: true);
    try {
      final user = await _repository.updateProfile(payload);
      final token = SharedPrefsService.token;
      if (token != null) {
        await SharedPrefsService.saveSession(token, user);
      }
      state = AuthState(user: user);
      return user;
    } catch (_) {
      state = state.copyWith(loading: false);
      rethrow;
    }
  }

  Future<void> setBankAccount(BankAccountDetails bankAccount) async {
    final currentUser = state.user;
    if (currentUser == null) return;

    final user = currentUser.copyWith(bankAccount: bankAccount);
    final token = SharedPrefsService.token;
    if (token != null) {
      await SharedPrefsService.saveSession(token, user);
    }
    state = state.copyWith(user: user);
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Local logout should still work if the token is expired or network fails.
    }
    await SharedPrefsService.clearSession();
    state = state.copyWith(clearUser: true);
  }

  Future<void> deleteAccount({required String password}) async {
    final token = SharedPrefsService.token;
    if (token == null) return;

    await _repository.deleteAccount(token: token, password: password);

    try {
      await HiveService.clearAllLocalData();
    } catch (_) {
      // Always remove the session and return to login, even if a local cache
      // cannot be cleared because it is already closed or unavailable.
    }
    await SharedPrefsService.clearSession();
    state = const AuthState();
  }

  Future<void> expireSession() async {
    if (!state.isLoggedIn && SharedPrefsService.token == null) return;
    await SharedPrefsService.clearSession();
    state = const AuthState();
  }
}

final StateNotifierProvider<AuthController, AuthState> authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
      return AuthController(ref.watch(authRepositoryProvider));
    });
