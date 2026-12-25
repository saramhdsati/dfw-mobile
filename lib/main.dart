import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'core/api_client.dart';
import 'core/app_state.dart';
import 'core/theme.dart';
import 'screens/auth_screens.dart';
import 'screens/buyer_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/vendor_dashboard_screens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  runApp(DfwApp(state: state));
}

class DfwApp extends StatefulWidget {
  final AppState state;
  final bool skipSplash;

  const DfwApp({
    super.key,
    required this.state,
    this.skipSplash = false,
  });

  @override
  State<DfwApp> createState() => _DfwAppState();
}

class _DfwAppState extends State<DfwApp> {
  late final DfwApiClient _api;
  late bool _splashDone;

  @override
  void initState() {
    super.initState();
    _api = DfwApiClient(widget.state);
    _splashDone = widget.skipSplash;
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return AnimatedBuilder(
      animation: st,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'DFW — Digital Fashion World',
          theme: buildDfwTheme(brightness: Brightness.light),
          darkTheme: buildDfwTheme(brightness: Brightness.dark),
          themeMode: st.isDark ? ThemeMode.dark : ThemeMode.light,
          locale: Locale(st.lang),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AnimatedSwitcher(
            duration: const Duration(milliseconds: 550),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: KeyedSubtree(
              key: ValueKey(_rootKey(st)),
              child: _buildRootScreen(st),
            ),
          ),
        );
      },
    );
  }

  String _rootKey(AppState st) {
    if (!_splashDone) return 'splash';
    if (!st.onboardingSeen && !st.isLoggedIn) return 'onboarding';
    if (st.isLoggedIn) return st.isVendorUser ? 'vendor' : 'buyer';
    if (st.guestMode) return 'guest';
    return 'login';
  }

  Widget _buildRootScreen(AppState st) {
    if (!_splashDone) {
      return SplashScreen(
        state: st,
        api: _api,
        onFinished: () {
          if (mounted) setState(() => _splashDone = true);
        },
      );
    }

    if (!st.onboardingSeen && !st.isLoggedIn) {
      return OnboardingScreen(
        state: st,
        api: _api,
        onComplete: () {},
      );
    }

    if (st.isLoggedIn) {
      if (st.isVendorUser) {
        return VendorShell(state: st, api: _api);
      }
      return BuyerShell(
        state: st,
        api: _api,
        onRequireAuth: () => st.exitGuestMode(),
      );
    }

    if (st.guestMode) {
      return BuyerShell(
        state: st,
        api: _api,
        onRequireAuth: () => st.exitGuestMode(),
      );
    }

    return LoginScreen(
      state: st,
      api: _api,
      onAuthenticated: () {},
      onContinueAsGuest: () => st.enterGuestMode(),
    );
  }
}
