import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../widgets/shared_widgets.dart';
import '../product_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const FavoritesScreen({super.key, required this.state, required this.api});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<ProductModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getFavorites();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getFavorites();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('الموديلات المحفوظة', 'Saved Favorites'))),
      body: FutureBuilder<List<ProductModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return Center(child: Text(st.tr('لا توجد موديلات في المفضلة', 'No favorite products yet')));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.70,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (_, i) {
              final p = list[i];
              return DfwProductGridCard(
                state: st,
                product: p,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => ProductDetailScreen(state: st, api: widget.api, product: p)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
