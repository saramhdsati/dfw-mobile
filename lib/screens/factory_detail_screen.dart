import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'catalog_reader_screen.dart';
import 'product_detail_screen.dart';

class FactoryDetailScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final VendorModel vendor;

  const FactoryDetailScreen({
    super.key,
    required this.state,
    required this.api,
    required this.vendor,
  });

  @override
  State<FactoryDetailScreen> createState() => _FactoryDetailScreenState();
}

class _FactoryDetailScreenState extends State<FactoryDetailScreen> {
  late Future<(List<CatalogSummaryModel>, List<ProductModel>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<CatalogSummaryModel>, List<ProductModel>)> _load() async {
    final results = await Future.wait([
      widget.api.getCatalogs(vendorId: widget.vendor.id),
      widget.api.getProducts(vendorId: widget.vendor.id),
    ]);
    return (results[0] as List<CatalogSummaryModel>, results[1] as List<ProductModel>);
  }

  Future<void> _openShowroom3D() async {
    final uri = Uri.parse('${widget.state.webBaseUrl}/vendors/${widget.vendor.slug}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final v = widget.vendor;
    final name = v.name(st.lang);
    final bio = v.description(st.lang).isNotEmpty ? v.description(st.lang) : v.shortDesc(st.lang);

    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _future = _load();
          });
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: DfwNetworkImage(url: v.image, width: 68, height: 68, fallbackIcon: Icons.factory_outlined),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.star, size: 16, color: Colors.amber),
                                  const SizedBox(width: 4),
                                  Text('${v.ratingAvg.toStringAsFixed(1)} (${v.ratingCount})',
                                      style: const TextStyle(fontSize: 13, color: DfwColors.muted)),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: DfwColors.surfaceSoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      v.showroomSize == 'large' ? st.tr('صالة كبيرة 3D', 'Large 3D Hall') : st.tr('صالة قياسية 3D', 'Standard 3D'),
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (bio.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(bio, style: const TextStyle(color: DfwColors.muted, height: 1.5)),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: DfwColors.slateDark),
                            icon: const Icon(Icons.view_in_ar_outlined, size: 18),
                            label: Text(st.tr('دخول الغرفة 3D', 'Enter 3D Room')),
                            onPressed: _openShowroom3D,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: DfwColors.crimson),
                            icon: const Icon(Icons.mail_outline, size: 18),
                            label: Text(st.tr('تواصل جملة', 'Wholesale Quote')),
                            onPressed: () => showWholesaleInquirySheet(
                              context: context,
                              state: st,
                              api: widget.api,
                              vendorId: v.id,
                              vendorName: name,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            FutureBuilder<(List<CatalogSummaryModel>, List<ProductModel>)>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return Text(snap.error.toString(), style: const TextStyle(color: Colors.red));
                }
                final (catalogs, products) = snap.data!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (catalogs.isNotEmpty) ...[
                      Text(
                        st.tr('كتالوجات المصنع (${catalogs.length})', 'Factory Lookbooks (${catalogs.length})'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 210,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: catalogs.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (_, i) {
                            final cat = catalogs[i];
                            return SizedBox(
                              width: 145,
                              child: InkWell(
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
                                      Expanded(child: DfwNetworkImage(url: cat.coverUrl, width: double.infinity, fallbackIcon: Icons.book_outlined)),
                                      Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: Text(cat.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                    Text(
                      st.tr('موديلات المصنع (${products.length})', 'Wholesale Collection (${products.length})'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    if (products.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(st.tr('لا توجد موديلات منشورة حالياً', 'No published items yet.'), style: const TextStyle(color: DfwColors.muted)),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: products.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemBuilder: (_, i) {
                          final p = products[i];
                          return InkWell(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProductDetailScreen(state: st, api: widget.api, product: p, vendorName: name),
                              ),
                            ),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Container(
                                      color: Colors.white,
                                      width: double.infinity,
                                      child: DfwNetworkImage(url: p.bestImage, fit: BoxFit.contain),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(p.name(st.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              p.price != null ? '${p.price!.toStringAsFixed(0)} EGP' : '—',
                                              style: const TextStyle(color: DfwColors.crimson, fontWeight: FontWeight.w800, fontSize: 12),
                                            ),
                                            Text('MOQ ${p.moq}', style: const TextStyle(fontSize: 11, color: DfwColors.muted)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
