import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

import '../models/user.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<AuthState>>(
  (ref) => AuthNotifier(ref),
);

class AuthState {
  final User? user;
  final String? token;

  const AuthState({this.user, this.token});

  bool get isAuthenticated => token != null && token!.isNotEmpty;

  AuthState copyWith({User? user, String? token}) {
    return AuthState(
      user: user ?? this.user,
      token: token ?? this.token,
    );
  }
}

class AuthNotifier extends StateNotifier<AsyncValue<AuthState>> {
  AuthNotifier(this._ref) : super(const AsyncValue.data(AuthState())) {
    initialize();
  }

  final Ref _ref;

  /// App-ka marka uu furmo
  Future<void> initialize() async {
    // Haddii user horey u login yahay, ha reset-in
    final current = state.valueOrNull;
    if (current != null && current.isAuthenticated) return;

    try {
      final authService = _ref.read(authServiceProvider);
      final token = await authService.getToken();

      if (token != null && token.isNotEmpty) {
        final resp = await authService.me();
        if (resp.statusCode == 200) {
          final user = User.fromJson(resp.data['user'] ?? resp.data);
          state = AsyncValue.data(AuthState(user: user, token: token));
          return;
        }
      }

      state = const AsyncValue.data(AuthState());
    } on DioException catch (_, __) {
      // Invalid or expired token: clear session and require login.
      final authService = _ref.read(authServiceProvider);
      await authService.deleteToken();
      state = const AsyncValue.data(AuthState());
    } catch (e, st) {
      state = AsyncValue.error(e.toString(), st);
    }
  }

  /// 🔐 LOGIN
  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();

    try {
      final authService = _ref.read(authServiceProvider);
      final resp = await authService.login(email, password);

      final token = resp.data['token'];
      if (token == null || token.toString().isEmpty) {
        throw Exception('Token missing from login response');
      }

      await authService.saveToken(token);

      final user = User.fromJson(resp.data['user'] ?? {});
      state = AsyncValue.data(AuthState(user: user, token: token));
    } on DioException catch (e, st) {
      final message = e.response?.data is Map
          ? e.response?.data['message']?.toString()
          : e.message;
      state = AsyncValue.error(message ?? 'Login failed', st);
    } catch (e, st) {
      state = AsyncValue.error(e.toString(), st);
    }
  }

  /// 🚪 LOGOUT
  Future<void> logout() async {
    final authService = _ref.read(authServiceProvider);
    await authService.deleteToken();
    state = const AsyncValue.data(AuthState());
  }
}
