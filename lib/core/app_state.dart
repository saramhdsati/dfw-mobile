import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'env_config.dart';

class AppState extends ChangeNotifier {
  static const _keyLang = 'dfw_lang';
  static const _keyDark = 'dfw_dark_mode';
  static const _keyOnboarding = 'dfw_onboarding_seen';
  static const _keyToken = 'dfw_auth_token';
  static const _keyUser = 'dfw_auth_user';
  static const _keyGuest = 'dfw_guest_mode';

  String _lang = 'ar';
  bool _darkMode = false;
  bool _onboardingSeen = false;
  bool _guestMode = false;
  String? _token;
  Map<String, dynamic>? _user;
  Map<String, dynamic> _publicSettings = const {};
  int _cartCount = 0;
  int _unreadNotifications = 0;

  String get lang => _lang;
  bool get isAr => _lang == 'ar';
  bool get isDark => _darkMode;
  bool get onboardingSeen => _onboardingSeen;
  bool get guestMode => _guestMode;
  String get apiBaseUrl => EnvConfig.apiBaseUrl;
  String get webBaseUrl => EnvConfig.webBaseUrl;
  String get vendorPortalUrl => EnvConfig.vendorPortalUrl;
  String? get token => _token;
  Map<String, dynamic>? get user => _user;
  Map<String, dynamic> get publicSettings => _publicSettings;
  int get cartCount => _cartCount;
  int get unreadNotifications => _unreadNotifications;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  /// True when the signed-in user belongs to a factory/vendor account.
  bool get isVendorUser {
    if (!isLoggedIn || _user == null) return false;
    final role = (_user!['role'] ?? '').toString();
    if (role == 'vendor' || role == 'vendor_employee') return true;
    final roles = _user!['roles'];
    if (roles is List) {
      for (final r in roles) {
        final s = r.toString();
        if (s == 'vendor' || s == 'vendor_employee') return true;
      }
    }
    return _user!['vendor'] is Map;
  }

  Map<String, dynamic>? get userVendor {
    final v = _user?['vendor'];
    return v is Map<String, dynamic> ? v : (v is Map ? Map<String, dynamic>.from(v) : null);
  }

  int? get userVendorId {
    final raw = userVendor?['id'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '');
  }

  bool get demoTrialEnabled {
    final dt = _publicSettings['demo_trial'];
    if (dt is Map) {
      return dt['enabled'] == true;
    }
    return true;
  }

  String get currencyLabel {
    final cl = _publicSettings['currency_label'];
    if (cl is Map) {
      final v = cl[_lang]?.toString();
      if (v != null && v.isNotEmpty) return v;
    }
    return _publicSettings['currency']?.toString() ?? (isAr ? 'ج.م' : 'EGP');
  }

  String tr(String ar, String en) => isAr ? ar : en;

  Future<void> load() async {
    await EnvConfig.load();
    final prefs = await SharedPreferences.getInstance();
    _lang = prefs.getString(_keyLang) ?? 'ar';
    _darkMode = prefs.getBool(_keyDark) ?? false;
    _onboardingSeen = prefs.getBool(_keyOnboarding) ?? false;
    _guestMode = prefs.getBool(_keyGuest) ?? false;
    _token = prefs.getString(_keyToken);
    final rawUser = prefs.getString(_keyUser);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        _user = jsonDecode(rawUser) as Map<String, dynamic>;
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> setLang(String nextLang) async {
    _lang = nextLang == 'en' ? 'en' : 'ar';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLang, _lang);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _darkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDark, value);
    notifyListeners();
  }

  Future<void> markOnboardingSeen() async {
    _onboardingSeen = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboarding, true);
    notifyListeners();
  }

  Future<void> enterGuestMode() async {
    _guestMode = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyGuest, true);
    notifyListeners();
  }

  Future<void> exitGuestMode() async {
    _guestMode = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyGuest, false);
    notifyListeners();
  }

  void setPublicSettings(Map<String, dynamic> settings) {
    _publicSettings = settings;
    notifyListeners();
  }

  void setCounters({int? cartCount, int? unreadNotifications}) {
    if (cartCount != null) _cartCount = cartCount;
    if (unreadNotifications != null) _unreadNotifications = unreadNotifications;
    notifyListeners();
  }

  Future<void> setAuth(String? token, Map<String, dynamic>? user) async {
    _token = token;
    _user = user;
    if (token != null && token.isNotEmpty) {
      _guestMode = false;
    } else {
      _cartCount = 0;
      _unreadNotifications = 0;
    }
    final prefs = await SharedPreferences.getInstance();
    if (token == null || token.isEmpty) {
      await prefs.remove(_keyToken);
      await prefs.remove(_keyUser);
    } else {
      await prefs.setString(_keyToken, token);
      await prefs.setBool(_keyGuest, false);
      if (user != null) {
        await prefs.setString(_keyUser, jsonEncode(user));
      }
    }
    notifyListeners();
  }
}
