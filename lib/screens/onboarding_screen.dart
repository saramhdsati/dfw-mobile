import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient? api;
  final VoidCallback onComplete;

  const OnboardingScreen({
    super.key,
    required this.state,
    this.api,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _index = 0;
  List<SliderModel> _apiSliders = [];

  @override
  void initState() {
    super.initState();
    _loadSliders();
  }

  Future<void> _loadSliders() async {
    final api = widget.api;
    if (api == null) return;
    try {
      final list = await api.getSliders(placement: 'onboarding');
      if (mounted && list.isNotEmpty) {
        setState(() => _apiSliders = list);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await widget.state.markOnboardingSeen();
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    final slides = [
      (
        tag: 'DIGITAL SHOWROOMS 3D',
        title: st.tr('تصفح مصانع ميلانو وإسطنبول والرياض', 'Explore Verified Factories & 3D Showrooms'),
        desc: st.tr(
          'ادخل صالات العرض الافتراضية، افحص الخامات والأسعار المتدرجة، وقدّم طلبات الجملة مباشرة.',
          'Walk through virtual 3D rooms, inspect garment cuts & tiered wholesale pricing, and order directly.',
        ),
        icon: Icons.view_in_ar_rounded,
        highlights: [
          (Icons.layers_outlined, st.tr('تسعير متدرج', 'Tiered Pricing')),
          (Icons.local_shipping_outlined, st.tr('شحن عالمي', 'Global Shipping')),
          (Icons.verified_outlined, st.tr('مصانع موثقة', 'Verified')),
        ],
      ),
      (
        tag: 'INTERACTIVE LOOKBOOKS',
        title: st.tr('كتالوجات موسمية قابلة للفحص الفوري', 'Shoppable Seasonal Digital Lookbooks'),
        desc: st.tr(
          'استعرض أحدث مجموعات المواسم، اضغط على أي قطعة لمعرفة الحد الأدنى للطلب (MOQ) والمقاسات.',
          'Browse published factory lookbooks, inspect individual SKUs, check MOQs and fabric notes.',
        ),
        icon: Icons.auto_stories_rounded,
        highlights: [
          (Icons.checkroom_outlined, st.tr('فحص القطع', 'Piece Inspector')),
          (Icons.picture_as_pdf_outlined, st.tr('نسخ PDF', 'PDF Export')),
          (Icons.inventory_2_outlined, st.tr('حد أدنى مرن', 'Flexible MOQ')),
        ],
      ),
      (
        tag: 'ONE B2B ECOSYSTEM',
        title: st.tr('بوابة واحدة للمشتري والمصنع', 'Unified Portal for Buyers & Factories'),
        desc: st.tr(
          'تطبيق واحد يجمع طلبات الجملة للمكاتب والبوتيكات، مع لوحة تحكم مخصصة لأصحاب المصانع.',
          'One luxury B2B app for wholesale buyers & boutique offices, plus a dedicated factory dashboard.',
        ),
        icon: Icons.hub_rounded,
        highlights: [
          (Icons.storefront_outlined, st.tr('للمشترين', 'Wholesale Buyers')),
          (Icons.factory_outlined, st.tr('للمصانع', 'Factory Portal')),
          (Icons.request_quote_outlined, st.tr('عروض RFQ', 'Direct RFQ')),
        ],
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              // Top bar matching _2 reference
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: DfwColors.deepCherry,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          st.tr('تجربة B2B فاخرة', 'Luxury B2B Experience'),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: st.tr('تبديل اللغة', 'Language'),
                        onPressed: () => st.setLang(st.isAr ? 'en' : 'ar'),
                        icon: const Icon(Icons.language, size: 20),
                      ),
                      OutlinedButton(
                        onPressed: _finish,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        ),
                        child: Text(st.tr('تخطي', 'Skip')),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: Builder(
                  builder: (context) {
                    final totalSlides = _apiSliders.length > slides.length ? _apiSliders.length : slides.length;
                    return PageView.builder(
                      controller: _pageCtrl,
                      itemCount: totalSlides,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (_, i) {
                        final s = slides[i % slides.length];
                        final apiSlider = i < _apiSliders.length ? _apiSliders[i] : null;
                        final hasSliderImage = apiSlider?.image != null && apiSlider!.image!.isNotEmpty;

                        return Column(
                          children: [
                            Expanded(
                              child: Container(
                                width: double.infinity,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  gradient: hasSliderImage
                                      ? null
                                      : const LinearGradient(
                                          colors: [Color(0xFF3E1C23), Color(0xFF1A1617)],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                ),
                                child: hasSliderImage
                                    ? DfwNetworkImage(
                                        url: apiSlider.image,
                                        fit: BoxFit.cover,
                                        fallbackIcon: s.icon,
                                      )
                                    : Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 60,
                                              height: 60,
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(18),
                                                border: Border.all(color: DfwColors.gold.withValues(alpha: 0.4)),
                                              ),
                                              child: Icon(s.icon, color: DfwColors.gold, size: 32),
                                            ),
                                            const Spacer(),
                                            Text(
                                              s.tag,
                                              style: const TextStyle(
                                                color: DfwColors.gold,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.8,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              s.title,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 24,
                                                fontWeight: FontWeight.w800,
                                                height: 1.3,
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              s.desc,
                                              style: TextStyle(
                                                color: Colors.white.withValues(alpha: 0.86),
                                                fontSize: 14,
                                                height: 1.6,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: s.highlights
                                  .map(
                                    (h) => Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 4),
                                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).cardTheme.color,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: Theme.of(context).colorScheme.outline),
                                        ),
                                        child: Column(
                                          children: [
                                            Icon(h.$1, color: DfwColors.deepCherry, size: 22),
                                            const SizedBox(height: 6),
                                            Text(
                                              h.$2,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              // Dots indicator
              Builder(
                builder: (_) {
                  final totalSlides = _apiSliders.length > slides.length ? _apiSliders.length : slides.length;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      totalSlides,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _index ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i == _index
                              ? DfwColors.deepCherry
                              : DfwColors.taupe.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Builder(
                builder: (_) {
                  final totalSlides = _apiSliders.length > slides.length ? _apiSliders.length : slides.length;
                  final isLast = _index >= totalSlides - 1;
                  return SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
                      onPressed: () {
                        if (!isLast) {
                          _pageCtrl.nextPage(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                          );
                        } else {
                          _finish();
                        }
                      },
                      icon: Icon(
                        isLast ? Icons.login_rounded : Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      label: Text(
                        isLast ? st.tr('ابدأ الآن', 'Get Started') : st.tr('التالي', 'Next'),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
