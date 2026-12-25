import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'catalog_reader_screen.dart';
import 'factory_detail_screen.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final void Function(int tabIndex) onNavigateTab;

  const HomeScreen({
    super.key,
    required this.state,
    required this.api,
    required this.onNavigateTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<
      ({
        List<SliderModel> sliders,
        List<VendorModel> vendors,
        List<CatalogSummaryModel> catalogs,
        List<ProductModel> products,
        List<CategoryModel> categories,
      })> _future;
  int? _selectedCategoryId;
  late String _lastLang;

  @override
  void initState() {
    super.initState();
    _lastLang = widget.state.lang;
    widget.state.addListener(_onStateChanged);
    _future = _load();
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (widget.state.lang != _lastLang && mounted) {
      _lastLang = widget.state.lang;
      _reload();
    }
  }

  Future<
      ({
        List<SliderModel> sliders,
        List<VendorModel> vendors,
        List<CatalogSummaryModel> catalogs,
        List<ProductModel> products,
        List<CategoryModel> categories,
      })> _load() async {
    final results = await Future.wait([
      widget.api.getSliders(placement: 'home').catchError((_) => <SliderModel>[]),
      widget.api.getVendors(),
      widget.api.getCatalogs(),
      widget.api.getProducts(categoryId: _selectedCategoryId),
      widget.api.getCategories(),
    ]);
    return (
      sliders: results[0] as List<SliderModel>,
      vendors: results[1] as List<VendorModel>,
      catalogs: results[2] as List<CatalogSummaryModel>,
      products: results[3] as List<ProductModel>,
      categories: results[4] as List<CategoryModel>,
    );
  }

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _handleSliderTap(
    SliderModel s,
    AppState st,
    List<VendorModel> vendors,
  ) async {
    final targetType = s.targetType;
    final targetId = s.targetId;
    if (targetType == 'product' && targetId != null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(
            state: st,
            api: widget.api,
            product: ProductModel(
              id: targetId,
              vendorId: 0,
              rawName: s.rawTitle ?? '',
              slug: '',
              moq: 1,
              sizes: const [],
            ),
          ),
        ),
      );
      return;
    }
    if (targetType == 'vendor' && targetId != null) {
      VendorModel? vendor;
      for (final v in vendors) {
        if (v.id == targetId) {
          vendor = v;
          break;
        }
      }
      if (vendor == null) {
        try {
          vendor = await widget.api.getVendor(targetId);
        } catch (_) {}
      }
      if (!mounted || vendor == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => FactoryDetailScreen(
            state: st,
            api: widget.api,
            vendor: vendor!,
          ),
        ),
      );
      return;
    }
    if (targetType == 'category' && targetId != null) {
      setState(() {
        _selectedCategoryId = targetId;
        _future = _load();
      });
      return;
    }
    if (s.link != null && s.link!.isNotEmpty) {
      final uri = Uri.tryParse(s.link!);
      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ListView(
              children: [
                const SizedBox(height: 60),
                DfwErrorState(
                  state: st,
                  message: '${st.apiBaseUrl}\n${snap.error}',
                  onRetry: _reload,
                ),
              ],
            );
          }

          final data = snap.data!;
          final sliders = data.sliders;
          final vendors = data.vendors;
          final catalogs = data.catalogs;
          final products = data.products;
          final categories = data.categories;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (sliders.isNotEmpty) ...[
                DfwSlidersCarousel(
                  sliders: sliders,
                  state: st,
                  onTapSlider: (s) => _handleSliderTap(s, st, vendors),
                ),
                const SizedBox(height: 16),
              ],
              // Editorial Hero Card matching home_dfw reference
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3E1820), Color(0xFF171516)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: DfwColors.gold.withValues(alpha: 0.55)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified_outlined, color: DfwColors.gold, size: 13),
                              const SizedBox(width: 5),
                              Text(
                                st.tr('مصانع معتمدة • جملة B2B', 'VERIFIED B2B ATELIERS'),
                                style: const TextStyle(color: DfwColors.gold, fontSize: 10.5, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            st.tr('جولة 3D', '3D Tour'),
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      st.tr(
                        'صالة العرض الرقمية والمصانع المباشرة',
                        'Digital Fashion Showrooms & Verified Factories',
                      ),
                      style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800, height: 1.3),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      st.tr(
                        'تصفح الموديلات بأسعار المصنع والحد الأدنى للطلب (MOQ) واطلب شحن مباشر لمتجرك.',
                        'Browse direct wholesale pieces, check tiered MOQs & order straight from manufacturers.',
                      ),
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 12.5, height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: DfwColors.deepCherry, foregroundColor: Colors.white),
                          icon: const Icon(Icons.view_in_ar_outlined, size: 18),
                          label: Text(st.tr('دخول صالة العرض 3D', 'Enter 3D Showroom')),
                          onPressed: () => launchUrl(Uri.parse('${st.webBaseUrl}/showrooms'), mode: LaunchMode.externalApplication),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white38),
                          ),
                          icon: const Icon(Icons.auto_stories_outlined, size: 18),
                          label: Text(st.tr('الكتالوجات', 'Lookbooks')),
                          onPressed: () => widget.onNavigateTab(2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // Verified Factories
              _sectionHeader(
                title: st.tr('مصانع معتمدة مباشرة', 'Verified Manufacturers'),
                actionLabel: st.tr('عرض الكل', 'See All'),
                onAction: () => widget.onNavigateTab(1),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 152,
                child: vendors.isEmpty
                    ? Center(child: Text(st.tr('لا توجد مصانع متاحة', 'No factories found')))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: vendors.length.clamp(0, 12),
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) {
                          final v = vendors[i];
                          return SizedBox(
                            width: 146,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => FactoryDetailScreen(state: st, api: widget.api, vendor: v),
                                ),
                              ),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(999),
                                        child: DfwNetworkImage(url: v.image, width: 58, height: 58, fallbackIcon: Icons.factory_outlined),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        v.name(st.lang),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '★ ${v.ratingAvg.toStringAsFixed(1)} · ${v.showroomSize == 'large' ? '3D Pro' : '3D'}',
                                        style: const TextStyle(fontSize: 11, color: DfwColors.muted),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 22),

              // Latest Digital Lookbooks
              _sectionHeader(
                title: st.tr('كتالوجات التصوير التفاعلية', 'Interactive Lookbooks'),
                actionLabel: st.tr('عرض الكل', 'See All'),
                onAction: () => widget.onNavigateTab(2),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 242,
                child: catalogs.isEmpty
                    ? Center(child: Text(st.tr('لا توجد كتالوجات منشورة', 'No published lookbooks yet')))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: catalogs.length.clamp(0, 10),
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) {
                          final cat = catalogs[i];
                          return SizedBox(
                            width: 164,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CatalogReaderScreen(state: st, api: widget.api, summary: cat),
                                ),
                              ),
                              child: Card(
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          DfwNetworkImage(url: cat.coverUrl, width: double.infinity, fallbackIcon: Icons.book_outlined),
                                          Positioned(
                                            bottom: 8,
                                            right: 8,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(alpha: 0.65),
                                                borderRadius: BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '${cat.pagesCount} ${st.tr('صفحة', 'p')}',
                                                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(cat.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                                          const SizedBox(height: 2),
                                          Text(cat.brand(st.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: DfwColors.deepCherry, fontSize: 11, fontWeight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 22),

              // Category filter pills + Wholesale Collection
              Text(
                st.tr('الأكثر طلباً بالجملة', 'Wholesale Collection'),
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(st.tr('الكل', 'All')),
                          selected: _selectedCategoryId == null,
                          onSelected: (_) {
                            _selectedCategoryId = null;
                            _reload();
                          },
                        ),
                      ),
                      ...categories.take(8).map(
                            (c) => Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(c.name(st.lang)),
                                selected: _selectedCategoryId == c.id,
                                onSelected: (_) {
                                  _selectedCategoryId = c.id;
                                  _reload();
                                },
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (products.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: Text(st.tr('لا توجد موديلات في هذا القسم', 'No products in this category'))),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: products.length.clamp(0, 14),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.69,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (_, i) {
                    final p = products[i];
                    return DfwProductGridCard(
                      state: st,
                      product: p,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(state: st, api: widget.api, product: p),
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
