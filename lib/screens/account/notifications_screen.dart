import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';
import '../orders_screen.dart';
import '../product_detail_screen.dart';
import '../vendor_subscreens.dart';
import 'tickets_screen.dart';
import 'wallet_screen.dart';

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

  void _reload() {
    setState(() {
      _future = widget.api.getNotifications();
    });
  }

  IconData _iconFor(NotificationItemModel n) {
    final t = (n.notificationType ?? '').toLowerCase();
    if (n.ticketId != null || t.contains('ticket')) return Icons.support_agent_rounded;
    if (n.vendorOrderId != null || n.orderId != null || t.contains('order')) return Icons.receipt_long_rounded;
    if (n.productId != null || t.contains('product') || t.contains('ai_') || t.contains('inventory')) {
      return Icons.checkroom_rounded;
    }
    if (n.catalogId != null || t.contains('catalog')) return Icons.auto_stories_rounded;
    if (n.withdrawalId != null || t.contains('withdrawal')) return Icons.payments_outlined;
    if (n.inquiryId != null || t.contains('inquiry')) return Icons.request_quote_outlined;
    return Icons.notifications_outlined;
  }

  Future<void> _openTarget(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _reload();
  }

  Future<void> _onTapNotification(NotificationItemModel n) async {
    final st = widget.state;
    if (!n.isRead) {
      try {
        await widget.api.markNotificationRead(n.id);
      } catch (_) {}
    }
    if (!mounted) return;

    if (n.ticketId != null) {
      return _openTarget(
        TicketChatScreen(
          state: st,
          api: widget.api,
          initialTicket: TicketModel(
            id: n.ticketId!,
            subject: n.localizedTitle(st.lang),
            status: 'pending',
          ),
        ),
      );
    }

    if (st.isVendorUser) {
      if (n.vendorOrderId != null) {
        return _openTarget(VendorOrderDetailScreen(state: st, api: widget.api, vendorOrderId: n.vendorOrderId!));
      }
      if (n.productId != null) {
        return _openTarget(
          VendorProductDetailScreen(
            state: st,
            api: widget.api,
            product: ProductModel(
              id: n.productId!,
              vendorId: st.userVendorId ?? 0,
              rawName: n.localizedTitle(st.lang),
              slug: '',
              moq: 1,
              sizes: const [],
            ),
          ),
        );
      }
      if (n.withdrawalId != null || (n.notificationType ?? '').toLowerCase().contains('withdrawal')) {
        return _openTarget(VendorWithdrawalsScreen(state: st, api: widget.api));
      }
      if (n.catalogId != null || (n.notificationType ?? '').toLowerCase().contains('catalog')) {
        try {
          final url = await widget.api.getVendorSsoUrl();
          await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        } catch (_) {
          await launchUrl(Uri.parse('${st.webBaseUrl}/vendor/catalog-studio'), mode: LaunchMode.externalApplication);
        }
        if (mounted) _reload();
        return;
      }
    }

    if (n.orderId != null) {
      return _openTarget(OrderDetailScreen(state: st, api: widget.api, orderId: n.orderId!));
    }

    if (n.productId != null) {
      return _openTarget(
        ProductDetailScreen(
          state: st,
          api: widget.api,
          product: ProductModel(
            id: n.productId!,
            vendorId: 0,
            rawName: n.localizedTitle(st.lang),
            slug: '',
            moq: 1,
            sizes: const [],
          ),
        ),
      );
    }

    final typeLow = (n.notificationType ?? '').toLowerCase();
    if (typeLow.contains('wallet') || typeLow.contains('point')) {
      return _openTarget(WalletScreen(state: st, api: widget.api));
    }

    if (n.targetUrl != null && n.targetUrl!.isNotEmpty) {
      final parsed = Uri.tryParse(n.targetUrl!);
      if (parsed != null && (parsed.scheme == 'http' || parsed.scheme == 'https')) {
        await launchUrl(parsed, mode: LaunchMode.externalApplication);
      }
    }
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return Scaffold(
      appBar: AppBar(
        title: Text(st.tr('الإشعارات', 'Notifications')),
        actions: [
          IconButton(
            tooltip: st.tr('تحديث', 'Reload'),
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
          TextButton(
            onPressed: () async {
              await widget.api.markAllNotificationsRead();
              _reload();
            },
            child: Text(st.tr('قراءة الكل', 'Read All')),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: FutureBuilder<List<NotificationItemModel>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reload);
            final list = snap.data ?? [];
            if (list.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                  Center(child: Text(st.tr('لا توجد إشعارات حالياً', 'No notifications yet'))),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final n = list[i];
                final titleText = n.localizedTitle(st.lang);
                final bodyText = n.localizedBody(st.lang);
                final timeText = formatDfwDateTime(n.createdAt, st.lang);

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: n.isRead ? DfwColors.surfaceSoft : DfwColors.primarySoft,
                      child: Icon(_iconFor(n), color: n.isRead ? DfwColors.muted : DfwColors.deepCherry),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            titleText,
                            style: TextStyle(fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800),
                          ),
                        ),
                        if (!n.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: DfwColors.deepCherry, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (bodyText.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(bodyText, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ),
                        if (timeText.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(timeText, style: const TextStyle(fontSize: 11, color: DfwColors.muted)),
                          ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, color: DfwColors.muted),
                    onTap: () => _onTapNotification(n),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
