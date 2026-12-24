import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'factory_detail_screen.dart';

class FactoriesScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const FactoriesScreen({
    super.key,
    required this.state,
    required this.api,
  });

  @override
  State<FactoriesScreen> createState() => _FactoriesScreenState();
}

class _FactoriesScreenState extends State<FactoriesScreen> {
  final _searchCtrl = TextEditingController();
  late Future<List<VendorModel>> _future;
  List<CategoryModel> _categories = [];
  int? _categoryId;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendors();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await widget.api.getCategories();
      if (mounted) setState(() => _categories = cats);
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendors(
        search: _searchCtrl.text.trim(),
        categoryId: _categoryId,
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
              hintText: st.tr('ابحث باسم المصنع أو نوع القماش...', 'Search factories or specialties...'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _reload,
              ),
            ),
          ),
        ),
        if (_categories.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(st.tr('الكل', 'All')),
                    selected: _categoryId == null,
                    onSelected: (_) {
                      _categoryId = null;
                      _reload();
                    },
                  ),
                ),
                ..._categories.take(8).map(
                      (c) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(c.name(st.lang)),
                          selected: _categoryId == c.id,
                          onSelected: (_) {
                            _categoryId = c.id;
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
            child: FutureBuilder<List<VendorModel>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                }
                final vendors = snap.data ?? [];
                if (vendors.isEmpty) {
                  return Center(child: Text(st.tr('لا توجد مصانع مطابقة للبحث', 'No factories found.')));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: vendors.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final v = vendors[i];
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => FactoryDetailScreen(state: st, api: widget.api, vendor: v),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: DfwNetworkImage(url: v.image, width: 62, height: 62, fallbackIcon: Icons.factory_outlined),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            v.name(st.lang),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                          ),
                                        ),
                                        DfwPillBadge(
                                          label: v.showroomSize == 'large' ? '3D Pro' : '3D',
                                          background: DfwColors.successSoft,
                                          foreground: DfwColors.onSuccessSoft,
                                        ),
                                      ],
                                    ),
                                    if (v.shortDesc(st.lang).isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        v.shortDesc(st.lang),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: DfwColors.muted, fontSize: 12.5),
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(Icons.star, size: 14, color: Colors.amber),
                                        const SizedBox(width: 4),
                                        Text('${v.ratingAvg.toStringAsFixed(1)} (${v.ratingCount})', style: const TextStyle(fontSize: 12)),
                                        const Spacer(),
                                        Text(
                                          st.tr('عرض المصنع ←', 'View Factory →'),
                                          style: const TextStyle(fontSize: 12, color: DfwColors.deepCherry, fontWeight: FontWeight.w700),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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
