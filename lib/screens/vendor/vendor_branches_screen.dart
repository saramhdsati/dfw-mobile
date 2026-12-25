import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class VendorBranchesScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const VendorBranchesScreen({super.key, required this.state, required this.api});

  @override
  State<VendorBranchesScreen> createState() => _VendorBranchesScreenState();
}

class _VendorBranchesScreenState extends State<VendorBranchesScreen> {
  late Future<List<BranchModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getVendorBranches();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getVendorBranches();
    });
  }

  Future<void> _openCreate() async {
    final st = widget.state;
    final nameEnCtrl = TextEditingController();
    final nameArCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(st.tr('إضافة فرع جديد', 'Add Factory Branch'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: nameEnCtrl, decoration: InputDecoration(labelText: st.tr('اسم الفرع (EN) *', 'Branch Name (EN) *'))),
            const SizedBox(height: 10),
            TextField(controller: nameArCtrl, decoration: InputDecoration(labelText: st.tr('اسم الفرع (AR)', 'Branch Name (AR)'))),
            const SizedBox(height: 10),
            TextField(controller: addrCtrl, decoration: InputDecoration(labelText: st.tr('العنوان *', 'Address *'))),
            const SizedBox(height: 10),
            TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: st.tr('رقم الهاتف', 'Phone'))),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                try {
                  await widget.api.createVendorBranch(
                    nameEn: nameEnCtrl.text.trim(),
                    nameAr: nameArCtrl.text.trim(),
                    address: addrCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _reload();
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Text(st.tr('حفظ الفرع', 'Save Branch')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('فروع المصنع', 'Factory Branches'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add_business_outlined),
        label: Text(st.tr('إضافة فرع', 'Add Branch')),
      ),
      body: FutureBuilder<List<BranchModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) return Center(child: Text(st.tr('لا توجد فروع مسجلة', 'No branches yet')));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final b = list[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.store_mall_directory_outlined, color: DfwColors.deepCherry),
                  title: Text(b.name(st.lang), style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${b.address}${b.phone != null ? '\n${b.phone}' : ''}'),
                  trailing: Switch(
                    value: b.isActive,
                    onChanged: (_) async {
                      try {
                        await widget.api.toggleVendorBranchActive(b.id);
                        _reload();
                      } catch (e) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                      }
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
