/// Kumpulan fungsi validasi murni untuk `TextFormField` (Modul 05 & Modul 15).
class Validators {
  const Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? email(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email wajib diisi';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? password(String? value, {int minLength = 6}) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Kata sandi wajib diisi';
    }
    if (raw.length < minLength) {
      return 'Kata sandi minimal $minLength karakter';
    }
    return null;
  }

  static String? confirmPassword(String? value, String originalPassword) {
    if ((value ?? '').isEmpty) {
      return 'Konfirmasi kata sandi wajib diisi';
    }
    if (value != originalPassword) {
      return 'Konfirmasi kata sandi tidak cocok';
    }
    return null;
  }

  static String? requiredText(
    String? value, {
    String fieldName = 'Kolom ini',
    int minLength = 1,
  }) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return '$fieldName wajib diisi';
    }
    if (trimmed.length < minLength) {
      return '$fieldName minimal $minLength karakter';
    }
    return null;
  }

  static String? positiveAmount(
    String? value, {
    String fieldName = 'Nominal',
    bool allowZero = false,
  }) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[^0-9.,]'), '').trim();
    if (cleaned.isEmpty) {
      return allowZero ? null : '$fieldName wajib diisi';
    }
    final normalized = _normalizeNumericString(cleaned);
    final parsed = double.tryParse(normalized);
    if (parsed == null || !parsed.isFinite) {
      return '$fieldName harus berupa angka yang valid';
    }
    if (allowZero ? parsed < 0 : parsed <= 0) {
      return allowZero
          ? '$fieldName tidak boleh negatif'
          : '$fieldName harus lebih dari 0';
    }
    return null;
  }

  /// Parsing angka dengan dukungan pemisah ribuan titik/koma Indonesia & internasional.
  static double? parseAmount(String? value) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[^0-9.,]'), '').trim();
    if (cleaned.isEmpty) return null;
    return double.tryParse(_normalizeNumericString(cleaned));
  }

  static String _normalizeNumericString(String cleaned) {
    if (cleaned.contains('.') && cleaned.contains(',')) {
      return cleaned.replaceAll('.', '').replaceAll(',', '.');
    }
    if (cleaned.contains('.')) {
      final parts = cleaned.split('.');
      if (parts.length > 2 || (parts.length == 2 && parts.last.length == 3)) {
        return cleaned.replaceAll('.', '');
      }
      return cleaned;
    }
    if (cleaned.contains(',')) {
      final parts = cleaned.split(',');
      if (parts.length > 2 || (parts.length == 2 && parts.last.length == 3)) {
        return cleaned.replaceAll(',', '');
      }
      return cleaned.replaceAll(',', '.');
    }
    return cleaned;
  }
}
