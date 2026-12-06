import 'dart:async';
import 'package:get/get.dart';
import '../data/remote/supabase_auth_service.dart';
import '../models/user_profile.dart';

/// Controller GetX murni untuk manajemen autentikasi & sesi (Modul 08 & 13).
/// Tidak mengimpor `material.dart`; View bereaksi terhadap hasil `bool` & `error`.
class AuthController extends GetxController {
  final AuthService _authService;
  final Future<void> Function()? _onAuthenticated;
  final Future<void> Function()? _onLoggedOut;

  AuthController({
    required AuthService authService,
    Future<void> Function()? onAuthenticated,
    Future<void> Function()? onLoggedOut,
  })  : _authService = authService,
        _onAuthenticated = onAuthenticated,
        _onLoggedOut = onLoggedOut;

  final Rxn<UserProfile> _user = Rxn<UserProfile>();
  final RxBool _isLoading = false.obs;
  final RxBool _isRestoringSession = true.obs;
  final RxnString _error = RxnString();

  UserProfile? get user => _user.value;
  bool get isLoggedIn => _user.value != null;
  bool get isLoading => _isLoading.value;
  bool get isRestoringSession => _isRestoringSession.value;
  String? get error => _error.value;
  bool get isSupabaseConfigured => _authService.isRemoteEnabled;

  StreamSubscription<UserProfile?>? _authSub;

  @override
  void onInit() {
    super.onInit();
    _user.value = _authService.currentUser;
    _authSub = _authService.authStateChanges.listen((profile) {
      _user.value = profile;
    });
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    _isRestoringSession.value = true;
    try {
      await _authService.restoreSession();
      _user.value = _authService.currentUser;
      if (_user.value != null && _onAuthenticated != null) {
        await _onAuthenticated();
      }
    } finally {
      _isRestoringSession.value = false;
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading.value = true;
    _error.value = null;
    try {
      final profile = await _authService.login(
        email: email,
        password: password,
      );
      _user.value = profile;
      if (_onAuthenticated != null) {
        await _onAuthenticated();
      }
      return true;
    } catch (e) {
      _error.value = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isLoading.value = true;
    _error.value = null;
    try {
      final profile = await _authService.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      _user.value = profile;
      if (_onAuthenticated != null) {
        await _onAuthenticated();
      }
      return true;
    } catch (e) {
      _error.value = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<bool> enterOfflineDemoMode() async {
    _isLoading.value = true;
    _error.value = null;
    try {
      final profile = await _authService.enterOfflineDemoMode();
      _user.value = profile;
      if (_onAuthenticated != null) {
        await _onAuthenticated();
      }
      return true;
    } catch (e) {
      _error.value = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> logout() async {
    _isLoading.value = true;
    _error.value = null;
    try {
      final shouldClearRemoteCache = _authService.isRemoteEnabled;
      await _authService.logout();
      _user.value = null;
      if (shouldClearRemoteCache && _onLoggedOut != null) {
        await _onLoggedOut();
      }
    } finally {
      _isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    super.onClose();
  }
}
