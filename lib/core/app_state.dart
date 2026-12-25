import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'env_config.dart';

class SavedAccount {
  final String login;
  final String name;
  final String roleType; // 'buyer' | 'vendor'
  final String? factoryName;

  const SavedAccount({
    required this.login,
    required this.name,
    required this.roleType,
    this.factoryName,
  });

  bool get isVendor => roleType == 'vendor';

  Map<String, dynamic> toJson() => {
        'login': login,
        'name': name,
        'role_type': roleType,
        if (factoryName != null && factoryName!.isNotEmpty) 'factory_name': factoryName,
      };

  factory SavedAccount.fromJson(Map<String, dynamic> j) => SavedAccount(
        login: (j['login'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        roleType: (j['role_type'] ?? 'buyer').toString(),
        factoryName: j['factory_name']?.toString(),
      );
}

class AppState extends ChangeNotifier {
  static const _keyLang = 'dfw_lang';
  static const _keyDark = 'dfw_dark_mode';
  static const _keyOnboarding = 'dfw_onboarding_seen';
  static const _keyToken = 'dfw_auth_token';
  static const _keyUser = 'dfw_auth_user';
  static const _keyGuest = 'dfw_guest_mode';
  static const _keySavedAccounts = 'dfw_saved_accounts';

  String _lang = 'ar';
  bool _darkMode = false;
  bool _onboardingSeen = false;
  bool _guestMode = false;
  String? _token;
  Map<String, dynamic>? _user;
  List<SavedAccount> _savedAccounts = [];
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
  List<SavedAccount> get savedAccounts => List.unmodifiable(_savedAccounts);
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
    final rawAccounts = prefs.getString(_keySavedAccounts);
    if (rawAccounts != null && rawAccounts.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawAccounts);
        if (decoded is List) {
          _savedAccounts = decoded
              .whereType<Map>()
              .map((e) => SavedAccount.fromJson(Map<String, dynamic>.from(e)))
              .where((a) => a.login.isNotEmpty)
              .toList();
        }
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

  Future<void> removeSavedAccount(SavedAccount account) async {
    _savedAccounts.removeWhere(
      (a) =>
          a.login.toLowerCase() == account.login.toLowerCase() &&
          a.roleType == account.roleType,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keySavedAccounts,
      jsonEncode(_savedAccounts.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> _recordSavedAccount(Map<String, dynamic> userMap, String? loginHint) async {
    final loginVal = (loginHint != null && loginHint.trim().isNotEmpty)
        ? loginHint.trim()
        : (userMap['email'] ?? userMap['phone'] ?? '').toString().trim();
    if (loginVal.isEmpty) return;

    final role = (userMap['role'] ?? '').toString();
    var isVendor = role == 'vendor' || role == 'vendor_employee' || userMap['vendor'] is Map;
    if (!isVendor && userMap['roles'] is List) {
      for (final r in (userMap['roles'] as List)) {
        if (r.toString() == 'vendor' || r.toString() == 'vendor_employee') {
          isVendor = true;
          break;
        }
      }
    }
    final roleType = isVendor ? 'vendor' : 'buyer';
    final nameVal = (userMap['name'] ?? loginVal).toString().trim();
    String? factoryName;
    if (userMap['vendor'] is Map) {
      final rawVName = (userMap['vendor'] as Map)['name'];
      if (rawVName is String) {
        factoryName = rawVName;
      } else if (rawVName is Map) {
        factoryName = (rawVName[_lang] ?? rawVName['ar'] ?? rawVName['en'] ?? '').toString();
      }
    }

    final item = SavedAccount(
      login: loginVal,
      name: nameVal.isEmpty ? loginVal : nameVal,
      roleType: roleType,
      factoryName: (factoryName != null && factoryName.trim().isNotEmpty) ? factoryName.trim() : null,
    );
    _savedAccounts.removeWhere(
      (a) => a.login.toLowerCase() == item.login.toLowerCase() && a.roleType == item.roleType,
    );
    _savedAccounts.insert(0, item);
    if (_savedAccounts.length > 10) {
      _savedAccounts = _savedAccounts.sublist(0, 10);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keySavedAccounts,
      jsonEncode(_savedAccounts.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> setAuth(String? token, Map<String, dynamic>? user, {String? loginHint}) async {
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
        await _recordSavedAccount(user, loginHint);
      }
    }
    notifyListeners();
  }
}
