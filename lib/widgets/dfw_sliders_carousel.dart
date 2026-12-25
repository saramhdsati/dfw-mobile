import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'dfw_network_image.dart';

class DfwSlidersCarousel extends StatefulWidget {
  final List<SliderModel> sliders;
  final AppState state;
  final ValueChanged<SliderModel>? onTapSlider;

  const DfwSlidersCarousel({
    super.key,
    required this.sliders,
    required this.state,
    this.onTapSlider,
  });

  @override
  State<DfwSlidersCarousel> createState() => _DfwSlidersCarouselState();
}

class _DfwSlidersCarouselState extends State<DfwSlidersCarousel> {
  final _ctrl = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _timer?.cancel();
    if (widget.sliders.length <= 1) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_ctrl.hasClients) return;
      final next = (_page + 1) % widget.sliders.length;
      _ctrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void didUpdateWidget(covariant DfwSlidersCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sliders.length != widget.sliders.length) {
      _startAutoPlay();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 168,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: PageView.builder(
              controller: _ctrl,
              itemCount: widget.sliders.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) {
                final s = widget.sliders[i];
                return GestureDetector(
                  onTap: () {
                    if (widget.onTapSlider != null) {
                      widget.onTapSlider!(s);
                      return;
                    }
                    if (s.link != null && s.link!.isNotEmpty) {
                      final uri = Uri.tryParse(s.link!);
                      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
                        launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    }
                  },
                  child: DfwNetworkImage(
                    url: s.image,
                    fit: BoxFit.cover,
                    fallbackIcon: Icons.collections_outlined,
                  ),
                );
              },
            ),
          ),
        ),
        if (widget.sliders.length > 1) ...[
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.sliders.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _page
                      ? DfwColors.deepCherry
                      : DfwColors.taupe.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
