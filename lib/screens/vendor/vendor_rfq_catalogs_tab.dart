import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';
import '../catalog_reader_screen.dart';
import 'vendor_shared.dart';

class VendorRfqAndCatalogsTab extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final Future<void> Function([String? fallback]) onOpenSso;

  const VendorRfqAndCatalogsTab({super.key, required this.state, required this.api, required this.onOpenSso});

  @override
  State<VendorRfqAndCatalogsTab> createState() => _VendorRfqAndCatalogsTabState();
}

class _VendorRfqAndCatalogsTabState extends State<VendorRfqAndCatalogsTab> {
  int _section = 0;
  Future<List<VendorInquiryModel>>? _rfqFuture;
  Future<List<VendorCatalogItemModel>>? _catFuture;
  late String _lastLang;

  @override
  void initState() {
    super.initState();
    _lastLang = widget.state.lang;
    widget.state.addListener(_onStateChanged);
    _rfqFuture = widget.api.getVendorInquiries();
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (widget.state.lang != _lastLang && mounted) {
      _lastLang = widget.state.lang;
      _reloadRfqs();
      if (_catFuture != null) _reloadCats();
    }
  }

  void _reloadRfqs() {
    setState(() {
      _rfqFuture = widget.api.getVendorInquiries();
    });
  }

  void _reloadCats() {
    setState(() {
      _catFuture = widget.api.getVendorCatalogs();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(st.tr('صندوق عروض الأسعار (RFQ)', 'RFQ Inbox'))),
              ButtonSegment(value: 1, label: Text(st.tr('الكتالوجات', 'Catalogs'))),
            ],
            selected: {_section},
            onSelectionChanged: (s) {
              setState(() {
                _section = s.first;
                if (_section == 1 && _catFuture == null) {
                  _catFuture = widget.api.getVendorCatalogs();
                }
              });
            },
          ),
        ),
        Expanded(child: _section == 0 ? _buildRfqs(st) : _buildCatalogs(st)),
      ],
    );
  }

  Widget _buildRfqs(AppState st) {
    return RefreshIndicator(
      onRefresh: () async => _reloadRfqs(),
      child: FutureBuilder<List<VendorInquiryModel>>(
        future: _rfqFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            if (isTrialExpiredError(snap.error!)) {
              return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reloadRfqs);
            }
            return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reloadRfqs);
          }
          final list = snap.data ?? [];
          if (list.isEmpty) return Center(child: Text(st.tr('لا توجد استفسارات أو طلبات RFQ', 'No inquiries yet')));
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final inq = list[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(inq.subject, style: const TextStyle(fontWeight: FontWeight.w800))),
                          DfwStatusBadge(status: inq.status, state: st),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('${inq.name} · ${inq.company ?? inq.email}', style: const TextStyle(fontSize: 12, color: DfwColors.muted)),
                      const SizedBox(height: 6),
                      Text(inq.message, style: const TextStyle(fontSize: 13)),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: ['contacted', 'quoted', 'closed'].map((s) {
                          return ActionChip(
                            label: Text(dfwStatusVisual(s, st).label),
                            onPressed: () async {
                              try {
                                await widget.api.updateVendorInquiryStatus(inq.id, s);
                                _reloadRfqs();
                              } catch (e) {
                                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                              }
                            },
                          );
                        }).toList(),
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

  Widget _buildCatalogs(AppState st) {
    return RefreshIndicator(
      onRefresh: () async => _reloadCats(),
      child: FutureBuilder<List<VendorCatalogItemModel>>(
        future: _catFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snap.hasError) {
            if (isTrialExpiredError(snap.error!)) {
              return TrialExpiredBanner(state: st, api: widget.api, message: snap.error.toString(), onSubscribed: _reloadCats);
            }
            return DfwErrorState(state: st, message: snap.error.toString(), onRetry: _reloadCats);
          }
          final list = snap.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.auto_stories_outlined, size: 18),
                label: Text(st.tr('فتح استوديو الكتالوجات الكامل (SSO)', 'Open Catalog Studio (SSO)')),
                onPressed: () => widget.onOpenSso('${st.webBaseUrl}/vendor/catalog-studio'),
              ),
              const SizedBox(height: 14),
              if (list.isEmpty)
                Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(st.tr('لا توجد كتالوجات مصممة بعد', 'No catalogs yet'))))
              else
                ...list.map(
                  (c) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: ClipRRect(borderRadius: BorderRadius.circular(10), child: DfwNetworkImage(url: c.coverUrl, width: 52, height: 60, fallbackIcon: Icons.book_outlined)),
                      title: Text(c.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Text('${c.pagesCount} ${st.tr('صفحة', 'pages')}'),
                            const SizedBox(width: 8),
                            DfwStatusBadge(status: c.status, state: st, showIcon: false),
                          ],
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          try {
                            if (c.status == 'published' || c.status == 'pending_approval') {
                              await widget.api.unpublishVendorCatalog(c.id);
                            } else {
                              await widget.api.publishVendorCatalog(c.id);
                            }
                            _reloadCats();
                          } catch (e) {
                            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        },
                        child: Text(c.status == 'published' || c.status == 'pending_approval' ? st.tr('سحب', 'Unpublish') : st.tr('نشر', 'Publish')),
                      ),
                      onTap: c.shareToken != null && c.shareToken!.isNotEmpty
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CatalogReaderScreen(
                                    state: st,
                                    api: widget.api,
                                    summary: CatalogSummaryModel(id: c.id, title: c.title, shareToken: c.shareToken!, pagesCount: c.pagesCount, coverUrl: c.coverUrl, vendorId: st.userVendorId ?? 0),
                                  ),
                                ),
                              )
                          : null,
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
