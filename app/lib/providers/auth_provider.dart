import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.read(apiClientProvider));
});

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final User? user;
  final String? error;
  final bool viewOnly;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.user,
    this.error,
    this.viewOnly = false,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    User? user,
    String? error,
    bool? viewOnly,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      error: error,
      viewOnly: viewOnly ?? this.viewOnly,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;

  AuthNotifier(this._authService) : super(const AuthState()) {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      final user = await _authService.getMe();
      state = state.copyWith(isAuthenticated: true, user: user);
    } catch (_) {
      state = state.copyWith(isAuthenticated: false);
    }
  }

  Future<bool> login(String phone, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _authService.login(phone: phone, password: password);
      final user = await _authService.getMe();
      state = state.copyWith(isAuthenticated: true, isLoading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '登录失败，请检查手机号和密码');
      return false;
    }
  }

  Future<bool> register(String phone, String password, String nickname) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _authService.register(phone: phone, password: password, nickname: nickname);
      return await login(phone, password);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '注册失败，该手机号可能已注册');
      return false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    state = const AuthState();
  }

  Future<void> refreshUser() async {
    try {
      final user = await _authService.getMe();
      state = state.copyWith(user: user);
    } catch (_) {}
  }

  void toggleViewOnly() {
    state = state.copyWith(viewOnly: !state.viewOnly);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authServiceProvider));
});
