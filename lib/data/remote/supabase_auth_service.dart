import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/env.dart';
import '../../models/user_profile.dart';

/// Kontrak layanan autentikasi (Modul 13 & Modul 15 Fake/Mock testing).
abstract class AuthService {
  bool get isRemoteEnabled;
  UserProfile? get currentUser;
  Stream<UserProfile?> get authStateChanges;

  Future<void> restoreSession();
  Future<UserProfile> login({
    required String email,
    required String password,
  });
  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
  });
  Future<UserProfile> enterOfflineDemoMode();
  Future<void> logout();
}

/// Implementasi Auth menggunakan Supabase Auth (dengan fallback lokal yang aman
/// bila aplikasi dijalankan tanpa `--dart-define-from-file`).
class SupabaseAuthService implements AuthService {
  static const _keyLocalDemoLoggedIn = 'kasku_local_demo_logged_in';
  static const _keyLocalDemoName = 'kasku_local_demo_name';
  static const _keyLocalDemoEmail = 'kasku_local_demo_email';

  final StreamController<UserProfile?> _controller =
      StreamController<UserProfile?>.broadcast();
  StreamSubscription<AuthState>? _supabaseSub;
  UserProfile? _currentUser;

  SupabaseAuthService() {
    if (isRemoteEnabled) {
      _supabaseSub = Supabase.instance.client.auth.onAuthStateChange.listen(
        (event) {
          _currentUser = _mapSupabaseUser(event.session?.user);
          _controller.add(_currentUser);
        },
      );
      _currentUser = _mapSupabaseUser(
        Supabase.instance.client.auth.currentUser,
      );
    }
  }

  @override
  bool get isRemoteEnabled => Env.isSupabaseConfigured;

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  Stream<UserProfile?> get authStateChanges => _controller.stream;

  UserProfile? _mapSupabaseUser(User? user) {
    if (user == null) return null;
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final fullName = (meta['full_name'] as String?)?.trim();
    return UserProfile(
      id: user.id,
      email: user.email ?? '',
      fullName: (fullName != null && fullName.isNotEmpty)
          ? fullName
          : (user.email?.split('@').first ?? 'Pengguna KasKu'),
      isLocalDemo: false,
    );
  }

  @override
  Future<void> restoreSession() async {
    if (isRemoteEnabled) {
      _currentUser = _mapSupabaseUser(
        Supabase.instance.client.auth.currentUser,
      );
      _controller.add(_currentUser);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final isDemo = prefs.getBool(_keyLocalDemoLoggedIn) ?? false;
    if (isDemo) {
      _currentUser = UserProfile(
        id: 'local-offline-user',
        email: prefs.getString(_keyLocalDemoEmail) ?? 'demo@kasku.local',
        fullName: prefs.getString(_keyLocalDemoName) ?? 'Pengguna Lokal',
        isLocalDemo: true,
      );
    } else {
      _currentUser = null;
    }
    _controller.add(_currentUser);
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    if (!isRemoteEnabled) {
      throw Exception(
        'Supabase belum dikonfigurasi. Jalankan dengan --dart-define-from-file=config/dev.json atau gunakan Mode Demo Lokal.',
      );
    }

    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _mapSupabaseUser(res.user);
      if (mapped == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }
      _currentUser = mapped;
      _controller.add(_currentUser);
      return mapped;
    } on AuthException catch (e) {
      throw Exception(_translateAuthError(e.message));
    }
  }

  @override
  Future<UserProfile> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (!isRemoteEnabled) {
      throw Exception(
        'Supabase belum dikonfigurasi. Jalankan dengan --dart-define-from-file=config/dev.json atau gunakan Mode Demo Lokal.',
      );
    }

    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
      final mapped = _mapSupabaseUser(res.user);
      if (mapped == null) {
        throw Exception(
          'Pendaftaran berhasil. Silakan cek email untuk verifikasi lalu masuk kembali.',
        );
      }
      _currentUser = mapped;
      _controller.add(_currentUser);
      return mapped;
    } on AuthException catch (e) {
      throw Exception(_translateAuthError(e.message));
    }
  }

  @override
  Future<UserProfile> enterOfflineDemoMode() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLocalDemoLoggedIn, true);
    await prefs.setString(_keyLocalDemoName, 'Pengguna KasKu');
    await prefs.setString(_keyLocalDemoEmail, 'offline@kasku.local');
    _currentUser = const UserProfile(
      id: 'local-offline-user',
      email: 'offline@kasku.local',
      fullName: 'Pengguna KasKu',
      isLocalDemo: true,
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> logout() async {
    if (isRemoteEnabled) {
      await Supabase.instance.client.auth.signOut();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLocalDemoLoggedIn, false);
    _currentUser = null;
    _controller.add(null);
  }

  String _translateAuthError(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (lower.contains('already registered') || lower.contains('already exists')) {
      return 'Email ini sudah terdaftar. Silakan masuk.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk Anda.';
    }
    if (lower.contains('socket') || lower.contains('network')) {
      return 'Tidak ada koneksi internet. Periksa jaringan Anda.';
    }
    return raw;
  }

  void dispose() {
    _supabaseSub?.cancel();
    _controller.close();
  }
}
