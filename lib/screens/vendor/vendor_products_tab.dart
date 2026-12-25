import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../widgets/shared_widgets.dart';
import 'vendor_product_detail_screen.dart';
import 'vendor_product_wizard_screen.dart';
import 'vendor_shared.dart';

class VendorProductsTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorProductsTab({super.key, required this.state, required this.api});

  @override
  State<VendorProductsTab> createState() => _VendorProductsTabState();
}

class _VendorProductsTabState extends State<VendorProductsTab> {
  final _searchCtrl = TextEditingController();
  String _approval = '';
  late Future<List<ProductModel>> _future;
  late String _lastLang;

  @override
  void initState() {
    super.initState();
    _lastLang = widget.state.lang;
    widget.state.addListener(_onStateChanged);
    _future = widget.api.getVendorProducts();
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (widget.state.lang != _lastLang && mounted) {
      _lastLang = widget.state.lang;
      _reload();
    }
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorProducts(search: _searchCtrl.text.trim(), approvalStatus: _approval);
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => VendorProductFormScreen(state: st, api: widget.api)));
          if (created == true) _reload();
        },
        icon: const Icon(Icons.add),
        label: Text(st.tr('إضافة موديل', 'Add Product')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(hintText: st.tr('بحث بالاسم أو SKU...', 'Search products or SKU...'), prefixIcon: const Icon(Icons.search), isDense: true),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                ('', st.tr('الكل', 'All')),
                ('approved', st.tr('معتمد', 'Approved')),
                ('pending', st.tr('قيد المراجعة / مسودة', 'Pending / Draft')),
              ].map((f) {
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: ChoiceChip(
                    label: Text(f.$2),
                    selected: _approval == f.$1,
                    onSelected: (_) {
                      _approval = f.$1;
                      _reload();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _reload(),
              child: FutureBuilder<List<ProductModel>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (snap.hasError) {
                    if (isTrialExpiredError(snap.error!)) {
                      return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reload);
                    }
                    return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
                  }
                  final list = snap.data ?? [];
                  if (list.isEmpty) return Center(child: Text(st.tr('لا توجد منتجات حتى الآن', 'No products yet')));
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.64,
                    ),
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final p = list[i];
                      return DfwProductGridCard(
                        state: st,
                        product: p,
                        showVendorStatus: true,
                        onTap: () async {
                          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => VendorProductDetailScreen(state: st, api: widget.api, product: p)));
                          _reload();
                        },
                        onEdit: () async {
                          final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => VendorProductFormScreen(state: st, api: widget.api, existing: p)));
                          if (saved == true) _reload();
                        },
                        onToggleActive: () async {
                          try {
                            await widget.api.toggleVendorProductActive(p.id);
                            _reload();
                          } catch (e) {
                            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                      );
                    },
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
