import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/theme.dart';
import '../widgets/dfw_logo.dart';

class SplashScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final VoidCallback onFinished;

  const SplashScreen({
    super.key,
    required this.state,
    required this.api,
    required this.onFinished,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _navigated = false;
  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    )..forward();
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onAnimationComplete();
      }
    });

    _syncApp();
  }

  Future<void> _syncApp() async {
    await widget.state.load();
    try {
      await widget.api.getPublicSettings().timeout(const Duration(seconds: 2));
    } catch (_) {}
    if (widget.state.isLoggedIn) {
      try {
        await widget.api.refreshUser().timeout(const Duration(seconds: 2));
      } catch (_) {}
    }
    _bootstrapped = true;
  }

  Future<void> _onAnimationComplete() async {
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    if (!_bootstrapped) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    _finish();
  }

  void _finish() {
    if (_navigated || !mounted) return;
    _navigated = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DfwColors.deepCherry,
      body: Stack(
        children: [
          Positioned(
            top: -90,
            left: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.10), width: 1.2),
              ),
            ),
          ),
          Positioned(
            bottom: -110,
            right: -95,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.10), width: 1.2),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) {
                  final t = _ctrl.value;
                  double seg(double start, double end) =>
                      ((t - start) / (end - start)).clamp(0.0, 1.0);
                  final dVal = 0.55 + (0.45 * Curves.easeOutCubic.transform(seg(0.00, 0.10)));
                  return DfwVectorLogo(
                    width: 280,
                    color: Colors.white,
                    dProgress: dVal,
                    fProgress: Curves.easeOutCubic.transform(seg(0.08, 0.34)),
                    wProgress: Curves.easeOutCubic.transform(seg(0.32, 0.60)),
                    ribbonProgress: Curves.easeOutCubic.transform(seg(0.56, 0.84)),
                    subtitleProgress: Curves.easeOut.transform(seg(0.76, 0.96)),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
