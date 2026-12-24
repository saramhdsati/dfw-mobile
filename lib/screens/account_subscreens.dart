import 'package:material_ui/material_ui.dart';
import '../core/api_client.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/shared_widgets.dart';
import 'product_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const NotificationsScreen({super.key, required this.state, required this.api});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<NotificationItemModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getNotifications();
  }

  void _reload() => setState(() => _future = widget.api.getNotifications());

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: Text(st.tr('الإشعارات', 'Notifications')),
        actions: [
          TextButton(
            onPressed: () async {
              await widget.api.markAllNotificationsRead();
              _reload();
            },
            child: Text(st.tr('قراءة الكل', 'Read All')),
          ),
        ],
      ),
      body: FutureBuilder<List<NotificationItemModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return Center(child: Text(st.tr('لا توجد إشعارات حالياً', 'No notifications yet')));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final n = list[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: n.isRead ? DfwColors.surfaceSoft : DfwColors.primarySoft,
                    child: Icon(
                      Icons.notifications_outlined,
                      color: n.isRead ? DfwColors.muted : DfwColors.deepCherry,
                    ),
                  ),
                  title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800)),
                  subtitle: Text(n.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () async {
                    if (!n.isRead) {
                      await widget.api.markNotificationRead(n.id);
                      _reload();
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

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

  void _reload() => setState(() => _future = widget.api.getFavorites());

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
              return Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ProductDetailScreen(state: st, api: widget.api, product: p)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Container(color: Colors.white, child: DfwNetworkImage(url: p.bestImage, fit: BoxFit.contain))),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name(st.lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(
                              p.price != null ? '${p.price!.toStringAsFixed(0)} ${st.currencyLabel}' : '—',
                              style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w800),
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
    );
  }
}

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

  void _reload() => setState(() => _future = widget.api.getAddresses());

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

class WalletScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const WalletScreen({super.key, required this.state, required this.api});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late Future<(List<WalletTxModel>, List<WalletTxModel>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<WalletTxModel>, List<WalletTxModel>)> _load() async {
    final res = await Future.wait([
      widget.api.getWalletHistory(),
      widget.api.getPointsHistory(),
    ]);
    return (res[0], res[1]);
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('المحفظة التجارية والنقاط', 'Wallet & Points'))),
      body: FutureBuilder<(List<WalletTxModel>, List<WalletTxModel>)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            return DfwErrorState(state: st, message: snap.error.toString(), onRetry: () => setState(() => _future = _load()));
          }
          final (walletTx, pointsTx) = snap.data!;
          final balance = walletTx.isNotEmpty ? walletTx.first.balanceAfter : 0.0;
          final points = pointsTx.isNotEmpty ? pointsTx.first.balanceAfter.toInt() : 0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(colors: [DfwColors.deepCherry, Color(0xFF421821)]),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(st.tr('الرصيد المتاح', 'Available Balance'), style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 6),
                    Text(
                      '${balance.toStringAsFixed(0)} ${st.currencyLabel}',
                      style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    DfwPillBadge(
                      label: '${st.tr('نقاط الولاء:', 'Loyalty Points:')} $points',
                      background: Colors.white.withValues(alpha: 0.16),
                      foreground: Colors.white,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(st.tr('سجل معاملات المحفظة', 'Wallet Transactions'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (walletTx.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text(st.tr('لا توجد معاملات بعد', 'No wallet transactions yet'))),
                )
              else
                ...walletTx.map(
                  (tx) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: Icon(
                        tx.type == 'addition' ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                        color: tx.type == 'addition' ? DfwColors.success : DfwColors.danger,
                      ),
                      title: Text(tx.notes?.isNotEmpty == true ? tx.notes! : tx.typeLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(tx.createdAtFormatted ?? ''),
                      trailing: Text(
                        '${tx.type == 'addition' ? '+' : '-'}${tx.amount.toStringAsFixed(0)} ${st.currencyLabel}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: tx.type == 'addition' ? DfwColors.success : DfwColors.danger,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const EditProfileScreen({super.key, required this.state, required this.api});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.state.user?['name']?.toString() ?? '');
    _emailCtrl = TextEditingController(text: widget.state.user?['email']?.toString() ?? '');
    _phoneCtrl = TextEditingController(text: widget.state.user?['phone']?.toString() ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(title: Text(st.tr('تعديل الملف الشخصي', 'Edit Profile'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: st.tr('الاسم *', 'Name *'))),
                  const SizedBox(height: 12),
                  TextField(controller: _emailCtrl, decoration: InputDecoration(labelText: st.tr('البريد الإلكتروني *', 'Email *'))),
                  const SizedBox(height: 12),
                  TextField(controller: _phoneCtrl, decoration: InputDecoration(labelText: st.tr('رقم الهاتف', 'Phone'))),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            setState(() => _saving = true);
                            try {
                              await widget.api.updateProfile(
                                name: _nameCtrl.text.trim(),
                                email: _emailCtrl.text.trim(),
                                phone: _phoneCtrl.text.trim(),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(st.tr('تم تحديث البيانات', 'Profile updated'))),
                                );
                                Navigator.of(context).pop();
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                              }
                            } finally {
                              if (mounted) setState(() => _saving = false);
                            }
                          },
                    child: Text(_saving ? st.tr('جارٍ الحفظ...', 'Saving...') : st.tr('حفظ التعديلات', 'Save Changes')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TicketsScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;

  const TicketsScreen({super.key, required this.state, required this.api});

  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  late Future<List<TicketModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.api.getTickets();
  }

  void _reload() => setState(() => _future = widget.api.getTickets());

  Future<void> _openCreate() async {
    final st = widget.state;
    final subCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(st.tr('فتح تذكرة دعم جديدة', 'New Support Ticket'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: subCtrl, decoration: InputDecoration(labelText: st.tr('الموضوع *', 'Subject *'))),
            const SizedBox(height: 10),
            TextField(controller: descCtrl, maxLines: 3, decoration: InputDecoration(labelText: st.tr('التفاصيل *', 'Message *'))),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                try {
                  await widget.api.createTicket(subject: subCtrl.text.trim(), description: descCtrl.text.trim());
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _reload();
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              },
              child: Text(st.tr('إرسال التذكرة', 'Submit Ticket')),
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
      appBar: AppBar(title: Text(st.tr('تذاكر الدعم الفني', 'Support Tickets'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.support_agent),
        label: Text(st.tr('تذكرة جديدة', 'New Ticket')),
      ),
      body: FutureBuilder<List<TicketModel>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) return Center(child: Text(st.tr('لا توجد تذاكر دعم حالياً', 'No support tickets yet')));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final t = list[i];
              return Card(
                child: ListTile(
                  title: Text(t.subject, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(t.description ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: DfwPillBadge(label: t.status),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class InfoPagesScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final bool showPolicies;

  const InfoPagesScreen({
    super.key,
    required this.state,
    required this.api,
    this.showPolicies = false,
  });

  @override
  State<InfoPagesScreen> createState() => _InfoPagesScreenState();
}

class _InfoPagesScreenState extends State<InfoPagesScreen> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.showPolicies ? widget.api.getPolicies() : widget.api.getSupportInfo();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.showPolicies ? st.tr('الخصوصية والسياسات', 'Privacy & Policies') : st.tr('عن منصة DFW والدعم', 'About DFW & Support')),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            return DfwErrorState(
              state: st,
              message: snap.error.toString(),
              onRetry: () => setState(() => _future = widget.showPolicies ? widget.api.getPolicies() : widget.api.getSupportInfo()),
            );
          }
          final data = snap.data ?? {};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: data.entries.map((e) {
                      final text = pickLocaleText(e.value, st.lang).replaceAll(RegExp(r'<[^>]*>'), '').trim();
                      if (text.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.key.toUpperCase(), style: const TextStyle(color: DfwColors.deepCherry, fontSize: 12, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Text(text, style: const TextStyle(height: 1.55)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
