import 'dart:async';
import 'package:flutter/material.dart';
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
  bool _readyToEnter = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      await widget.api.getPublicSettings().timeout(const Duration(seconds: 4));
    } catch (_) {}

    if (widget.state.isLoggedIn) {
      try {
        await widget.api.refreshUser().timeout(const Duration(seconds: 4));
      } catch (_) {}
    }

    await Future<void>.delayed(const Duration(milliseconds: 2100));
    if (!mounted) return;
    setState(() => _readyToEnter = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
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
    final st = widget.state;

    return Scaffold(
      backgroundColor: DfwColors.deepCherry,
      body: Stack(
        children: [
          // Subtle Decorative Editorial Rings matching dfw_1 reference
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
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                children: [
                  // Top Season Tag
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                        ),
                        child: Text(
                          st.tr('منصة B2B للأزياء الفاخرة', 'B2B Luxury Fashion Platform'),
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        'FW 2026',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _ctrl,
                    builder: (context, _) {
                      final t = _ctrl.value;
                      double seg(double start, double end) =>
                          ((t - start) / (end - start)).clamp(0.0, 1.0);
                      return Column(
                        children: [
                          DfwVectorLogo(
                            width: 268,
                            color: Colors.white,
                            dProgress: Curves.easeOutCubic.transform(seg(0.06, 0.34)),
                            fProgress: Curves.easeOutCubic.transform(seg(0.22, 0.50)),
                            wProgress: Curves.easeOutCubic.transform(seg(0.38, 0.66)),
                            ribbonProgress: Curves.easeOutCubic.transform(seg(0.52, 0.86)),
                            subtitleProgress: Curves.easeOut.transform(seg(0.70, 0.96)),
                          ),
                          const SizedBox(height: 22),
                          Opacity(
                            opacity: Curves.easeOut.transform(seg(0.65, 1.0)),
                            child: Text(
                              st.tr(
                                'عالم الأزياء الرقمي — صالات عرض ثلاثية الأبعاد\nوربط مباشر بأرقى المصانع المعتمدة.',
                                'Digital Fashion World — 3D Virtual Showrooms\n& Direct Verified Garment Manufacturers.',
                              ),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.88),
                                fontSize: 13.5,
                                height: 1.6,
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: 170,
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: _readyToEnter ? 1.0 : t,
                                    minHeight: 3.5,
                                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  st.tr('جاري تهيئة صالات العرض...', 'Preparing showrooms...'),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: DfwColors.deepCherry,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      onPressed: _finish,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: Text(
                        st.tr('دخول عالم DFW', 'Enter DFW World'),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Digital Fashion World • 2026',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.70),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
