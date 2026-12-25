import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'product_detail_screen.dart';

class CatalogReaderScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final CatalogSummaryModel summary;

  const CatalogReaderScreen({
    super.key,
    required this.state,
    required this.api,
    required this.summary,
  });

  @override
  State<CatalogReaderScreen> createState() => _CatalogReaderScreenState();
}

class _CatalogReaderScreenState extends State<CatalogReaderScreen> {
  late Future<CatalogDetailModel> _future;
  int _currentPage = 0;
  final _pageController = PageController();

  @override
  void initState() {
    super.initState();
    _future = widget.api.getSharedCatalog(widget.summary.shareToken);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openInteractiveFlipbook() async {
    final uri = Uri.parse('${widget.state.webBaseUrl}/catalog/${widget.summary.shareToken}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.summary.title),
        actions: [
          IconButton(
            tooltip: st.tr('فتح Flipbook الكامل', 'Open Interactive Flipbook'),
            icon: const Icon(Icons.auto_stories_outlined),
            onPressed: _openInteractiveFlipbook,
          ),
        ],
      ),
      body: FutureBuilder<CatalogDetailModel>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 42, color: DfwColors.muted),
                    const SizedBox(height: 12),
                    Text(snap.error?.toString() ?? st.tr('تعذر تحميل الكتالوج', 'Unable to load catalog')),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _future = widget.api.getSharedCatalog(widget.summary.shareToken);
                        });
                      },
                      child: Text(st.tr('إعادة المحاولة', 'Retry')),
                    ),
                  ],
                ),
              ),
            );
          }

          final catalog = snap.data!;
          final pages = catalog.pages;
          if (pages.isEmpty) {
            return Center(child: Text(st.tr('لا توجد صفحات في هذا الكتالوج', 'No pages found.')));
          }

          return Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: pages.length,
                  onPageChanged: (idx) => setState(() => _currentPage = idx),
                  itemBuilder: (_, idx) => _buildCatalogPage(catalog, pages[idx], idx, pages.length),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: DfwColors.surface,
                  border: Border(top: BorderSide(color: DfwColors.line)),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _currentPage > 0
                          ? () => _pageController.previousPage(duration: const Duration(milliseconds: 240), curve: Curves.easeOut)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${st.tr('صفحة', 'Page')} ${_currentPage + 1} / ${pages.length}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: _currentPage < pages.length - 1
                          ? () => _pageController.nextPage(duration: const Duration(milliseconds: 240), curve: Curves.easeOut)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCatalogPage(CatalogDetailModel catalog, CatalogPageModel page, int index, int total) {
    final st = widget.state;

    if (page.pageType == 'cover') {
      final coverImg = page.items.isNotEmpty ? page.items.first.imageUrl : catalog.coverUrl;
      return Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: DfwColors.slateDark,
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (coverImg != null) DfwNetworkImage(url: coverImg, fit: BoxFit.cover),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xD9171E26)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    pickLocaleText(catalog.vendorName, st.lang).toUpperCase(),
                    style: const TextStyle(color: DfwColors.gold, letterSpacing: 2, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    page.title ?? catalog.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    page.subtitle ?? [catalog.season, catalog.year?.toString()].whereType<String>().join(' · '),
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (page.pageType == 'closing') {
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: DfwColors.slateDark,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_outlined, color: DfwColors.gold, size: 42),
            const SizedBox(height: 16),
            Text(
              page.title ?? catalog.title,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: DfwColors.crimson),
              icon: const Icon(Icons.auto_stories_outlined),
              label: Text(st.tr('فتح النسخة التفاعلية Flipbook', 'Open Web Flipbook')),
              onPressed: _openInteractiveFlipbook,
            ),
          ],
        ),
      );
    }

    final isPieces = page.layoutVariant == 'pieces_sheet' ||
        page.layoutVariant == 'carousel_box' ||
        page.layoutVariant == 'editorial_list' ||
        page.pageType == 'product_grid';

    if (isPieces) {
      return Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: DfwColors.line),
        ),
        child: Column(
          children: [
            if (page.title != null && page.title!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(page.title!, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
            Expanded(
              child: GridView.builder(
                itemCount: page.items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: page.items.length <= 1 ? 1 : 2,
                  childAspectRatio: 0.75,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (_, i) {
                  final item = page.items[i];
                  final prod = item.product;
                  return InkWell(
                    onTap: prod == null
                        ? null
                        : () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProductDetailScreen(
                                  state: st,
                                  api: widget.api,
                                  product: prod,
                                  vendorName: pickLocaleText(catalog.vendorName, st.lang),
                                ),
                              ),
                            ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: DfwColors.bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: DfwColors.line),
                      ),
                      child: Column(
                        children: [
                          Expanded(child: DfwNetworkImage(url: item.imageUrl, fit: BoxFit.contain)),
                          if (prod != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              prod.name(st.lang),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                            ),
                            if (prod.sku != null)
                              Text(prod.sku!, style: const TextStyle(fontSize: 11, color: DfwColors.muted)),
                            if (prod.price != null)
                              Text(
                                '${prod.price!.toStringAsFixed(0)} EGP',
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: DfwColors.crimson),
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (page.bodyText != null && page.bodyText!.isNotEmpty) ...[
              const Divider(),
              Text(page.bodyText!, textAlign: TextAlign.center, style: const TextStyle(color: DfwColors.muted, fontSize: 12)),
            ],
          ],
        ),
      );
    }

    // Photoshoot full / brand_banner / ready_designed
    final photo = page.items.isNotEmpty ? page.items.first.imageUrl : null;
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DfwColors.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(child: DfwNetworkImage(url: photo, fit: BoxFit.cover)),
          if ((page.title != null && page.title!.isNotEmpty) || (page.bodyText != null && page.bodyText!.isNotEmpty))
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xC2141A21)],
                  ),
                ),
                child: Column(
                  children: [
                    if (page.title != null && page.title!.isNotEmpty)
                      Text(page.title!, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                    if (page.bodyText != null && page.bodyText!.isNotEmpty)
                      Text(page.bodyText!, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
