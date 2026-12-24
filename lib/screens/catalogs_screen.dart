import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'catalog_reader_screen.dart';

class CatalogsScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const CatalogsScreen({
    super.key,
    required this.state,
    required this.api,
  });

  @override
  State<CatalogsScreen> createState() => _CatalogsScreenState();
}

class _CatalogsScreenState extends State<CatalogsScreen> {
  final _searchCtrl = TextEditingController();
  late Future<List<CatalogSummaryModel>> _future;
  List<String> _seasons = [];
  String _selectedSeason = '';

  @override
  void initState() {
    super.initState();
    _future = widget.api.getCatalogs();
    _loadSeasons();
  }

  Future<void> _loadSeasons() async {
    try {
      final s = await widget.api.getCatalogSeasons();
      if (mounted) setState(() => _seasons = s);
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getCatalogs(
        search: _searchCtrl.text.trim(),
        season: _selectedSeason,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _reload(),
            decoration: InputDecoration(
              hintText: st.tr('ابحث في الكتالوجات والمواسم...', 'Search lookbooks & seasons...'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _reload,
              ),
            ),
          ),
        ),
        if (_seasons.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(st.tr('كل المواسم', 'All Seasons')),
                    selected: _selectedSeason.isEmpty,
                    onSelected: (_) {
                      _selectedSeason = '';
                      _reload();
                    },
                  ),
                ),
                ..._seasons.map(
                  (s) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(s),
                      selected: _selectedSeason == s,
                      onSelected: (_) {
                        _selectedSeason = s;
                        _reload();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async => _reload(),
            child: FutureBuilder<List<CatalogSummaryModel>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                }
                final catalogs = snap.data ?? [];
                if (catalogs.isEmpty) {
                  return Center(child: Text(st.tr('لا توجد كتالوجات منشورة حالياً', 'No published catalogs found.')));
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: catalogs.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (_, i) {
                    final c = catalogs[i];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CatalogReaderScreen(state: st, api: widget.api, summary: c),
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
                                  DfwNetworkImage(url: c.coverUrl, fallbackIcon: Icons.book_outlined),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: const Color(0xCC171516),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        '${c.pagesCount} ${st.tr('صفحة', 'p')}',
                                        style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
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
                                  Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                  const SizedBox(height: 2),
                                  Text(c.brand(st.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: DfwColors.deepCherry, fontSize: 11.5, fontWeight: FontWeight.w700)),
                                  if (c.season != null || c.year != null)
                                    Text(
                                      [c.season, c.year?.toString()].whereType<String>().join(' · '),
                                      style: const TextStyle(color: DfwColors.muted, fontSize: 11),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
