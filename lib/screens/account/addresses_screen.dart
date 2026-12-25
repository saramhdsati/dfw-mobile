import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

class AddressesScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const AddressesScreen({super.key, required this.state, required this.api});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  late Future<List<AddressModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getAddresses();
  }

  void _reload() {
    setState(() {
      _future = widget.api.getAddresses();
    });
  }

  Future<void> _showAddDialog() async {
    final st = widget.state;
    final nameCtrl = TextEditingController(text: st.user?['name']?.toString() ?? '');
    final phoneCtrl = TextEditingController(text: st.user?['phone']?.toString() ?? '');
    final addrCtrl = TextEditingController();
    final cityCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setModalState) => Padding(
            padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(st.tr('إضافة عنوان شحن', 'Add Shipping Address'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: st.tr('اسم المستلم / المكتب *', 'Contact Name *'))),
                const SizedBox(height: 10),
                TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: st.tr('رقم الهاتف *', 'Phone *'))),
                const SizedBox(height: 10),
                TextField(controller: cityCtrl, decoration: InputDecoration(labelText: st.tr('المدينة', 'City'))),
                const SizedBox(height: 10),
                TextField(controller: addrCtrl, maxLines: 2, decoration: InputDecoration(labelText: st.tr('العنوان بالتفصيل *', 'Full Address *'))),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setModalState(() => saving = true);
                          try {
                            await widget.api.createAddress(
                              name: nameCtrl.text.trim(),
                              phone: phoneCtrl.text.trim(),
                              address: addrCtrl.text.trim(),
                              city: cityCtrl.text.trim(),
                              isDefault: true,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            _reload();
                          } catch (e) {
                            setModalState(() => saving = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                            }
                          }
                        },
                  child: Text(saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ العنوان', 'Save Address')),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('العناوين المحفوظة', 'Saved Addresses'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(st.tr('إضافة عنوان', 'Add Address')),
      ),
      body: FutureBuilder<List<AddressModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) return Center(child: Text(st.tr('لا توجد عناوين محفوظة', 'No saved addresses')));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final a = list[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.location_on_outlined, color: DfwColors.deepCherry),
                  title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('${a.address}\n${a.city ?? ''} · ${a.phone}'),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: DfwColors.danger),
                    onPressed: () async {
                      await widget.api.deleteAddress(a.id);
                      _reload();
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
