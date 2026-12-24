import 'package:flutter/services.dart' show rootBundle;

class EnvConfig {
  static String apiBaseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api',
  );
  static String webBaseUrl = const String.fromEnvironment(
    'WEB_BASE_URL',
    defaultValue: 'http://10.0.2.2:5173',
  );
  static String vendorPortalUrl = const String.fromEnvironment(
    'VENDOR_PORTAL_URL',
    defaultValue: 'http://dfw.test/vendor/catalog-studio',
  );

  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final raw = await rootBundle.loadString('.env');
      for (final line in raw.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
        final eq = trimmed.indexOf('=');
        if (eq <= 0) continue;
        final key = trimmed.substring(0, eq).trim();
        var value = trimmed.substring(eq + 1).trim();
        if ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'"))) {
          value = value.substring(1, value.length - 1);
        }
        if (value.isEmpty) continue;
        switch (key) {
          case 'API_BASE_URL':
            apiBaseUrl = value.replaceAll(RegExp(r'/+$'), '');
            break;
          case 'WEB_BASE_URL':
            webBaseUrl = value.replaceAll(RegExp(r'/+$'), '');
            break;
          case 'VENDOR_PORTAL_URL':
            vendorPortalUrl = value.replaceAll(RegExp(r'/+$'), '');
            break;
        }
      }
    } catch (_) {
      // Fall back to defaultValue / --dart-define if .env asset is absent in unit tests
    }
  }

  /// Rewrites local dev origins (dfw.test / localhost / 127.0.0.1) in backend media URLs
  /// so images load cleanly on Android Emulator (`10.0.2.2`) or LAN IP devices.
  static String? resolveMediaUrl(String? url) {
    if (url == null) return null;
    final clean = url.trim();
    if (clean.isEmpty) return clean;
    try {
      final mediaUri = Uri.parse(clean);
      final apiUri = Uri.parse(apiBaseUrl);
      const localHosts = {'dfw.test', 'localhost', '127.0.0.1'};
      if (localHosts.contains(mediaUri.host.toLowerCase()) &&
          apiUri.host.isNotEmpty &&
          mediaUri.host != apiUri.host) {
        return mediaUri
            .replace(
              scheme: apiUri.scheme,
              host: apiUri.host,
              port: apiUri.hasPort ? apiUri.port : null,
            )
            .toString();
      }
    } catch (_) {}
    return clean;
  }
}
