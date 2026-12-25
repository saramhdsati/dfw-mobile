import 'package:material_ui/material_ui.dart';
import '../../core/api_client.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/theme.dart';
import '../../widgets/shared_widgets.dart';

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

  void _reload() {
    setState(() {
      _future = widget.api.getTickets();
    });
  }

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
      appBar: AppBar(
        title: Text(st.tr('تذاكر الدعم الفني', 'Support Tickets')),
        actions: [
          IconButton(
            tooltip: st.tr('تحديث', 'Reload'),
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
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
          if (list.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                  Center(
                    child: Column(
                      children: [
                        const Icon(Icons.forum_outlined, size: 48, color: DfwColors.muted),
                        const SizedBox(height: 10),
                        Text(st.tr('لا توجد تذاكر دعم حالياً', 'No support tickets yet')),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _reload,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: Text(st.tr('تحديث القائمة', 'Reload')),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final t = list[i];
                return Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TicketChatScreen(state: st, api: widget.api, initialTicket: t),
                        ),
                      );
                      if (mounted) _reload();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: DfwColors.primarySoft,
                                child: Text(
                                  '#${t.id}',
                                  style: const TextStyle(color: DfwColors.deepCherry, fontSize: 11, fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t.subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                                    if (t.createdAt != null && t.createdAt!.isNotEmpty)
                                      Text(formatDfwDateTime(t.createdAt, st.lang), style: const TextStyle(color: DfwColors.muted, fontSize: 11)),
                                  ],
                                ),
                              ),
                              DfwStatusBadge(status: t.status, state: st),
                            ],
                          ),
                          if (t.description != null && t.description!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(t.description!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: DfwColors.muted, fontSize: 13)),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(Icons.chat_bubble_outline, size: 14, color: DfwColors.muted),
                              const SizedBox(width: 5),
                              Text('${t.messagesCount} ${st.tr('رسائل', 'messages')}', style: const TextStyle(fontSize: 12, color: DfwColors.muted, fontWeight: FontWeight.w600)),
                              const Spacer(),
                              Text(
                                t.isPending ? st.tr('فتح المحادثة ←', 'Open Chat ->') : st.tr('عرض السجل ←', 'View Thread ->'),
                                style: const TextStyle(color: DfwColors.deepCherry, fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class TicketChatScreen extends StatefulWidget {
  final AppState state;
  final DfwApiClient api;
  final TicketModel initialTicket;

  const TicketChatScreen({
    super.key,
    required this.state,
    required this.api,
    required this.initialTicket,
  });

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  late TicketModel _ticket;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _ticket = widget.initialTicket;
    _loadTicket();
  }

  @override
  void didUpdateWidget(covariant TicketChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTicket.id != widget.initialTicket.id ||
        oldWidget.initialTicket.status != widget.initialTicket.status) {
      _ticket = widget.initialTicket;
      _loadTicket();
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTicket() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fresh = await widget.api.getTicket(widget.initialTicket.id);
      if (!mounted) return;
      setState(() {
        _ticket = fresh;
        _loading = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendReply() async {
    if (!_ticket.isPending || _sending) return;
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _sending = true);
    try {
      await widget.api.addTicketMessage(_ticket.id, text);
      _msgCtrl.clear();
      await _loadTicket();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_ticket.subject, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text('${st.tr('تذكرة رقم', 'Ticket')} #${_ticket.id}', style: const TextStyle(fontSize: 11.5, color: DfwColors.muted)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: DfwStatusBadge(status: _ticket.status, state: st),
          ),
          IconButton(
            tooltip: st.tr('تحديث المحادثة', 'Reload Messages'),
            onPressed: _loadTicket,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          if (_error != null)
            Container(
              width: double.infinity,
              color: DfwColors.dangerSoft,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 16, color: DfwColors.danger),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!, style: const TextStyle(color: DfwColors.danger, fontSize: 12))),
                  TextButton(onPressed: _loadTicket, child: Text(st.tr('إعادة المحاولة', 'Retry'))),
                ],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadTicket,
              child: ListView(
                controller: _scrollCtrl,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    color: isDark ? DfwColors.darkLinen : DfwColors.surfaceSoft,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.subject_rounded, size: 16, color: DfwColors.deepCherry),
                              const SizedBox(width: 6),
                              Text(st.tr('تفاصيل التذكرة الأصلية', 'Original Ticket Request'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                              const Spacer(),
                              if (_ticket.createdAt != null && _ticket.createdAt!.isNotEmpty)
                                Text(formatDfwDateTime(_ticket.createdAt, st.lang), style: const TextStyle(color: DfwColors.muted, fontSize: 11)),
                            ],
                          ),
                          if (_ticket.description != null && _ticket.description!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(_ticket.description!, style: const TextStyle(height: 1.5)),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_ticket.messages.isEmpty && !_loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(st.tr('بانتظار رد فريق الدعم الفني على تذكرتك.', 'Waiting for support admin response.'), style: const TextStyle(color: DfwColors.muted)),
                      ),
                    ),
                  ..._ticket.messages.map((m) {
                    final isAdmin = m.isAdmin;
                    return Align(
                      alignment: isAdmin ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isAdmin ? (isDark ? DfwColors.darkCard : Colors.white) : DfwColors.deepCherry,
                            borderRadius: BorderRadiusDirectional.only(
                              topStart: const Radius.circular(16),
                              topEnd: const Radius.circular(16),
                              bottomStart: Radius.circular(isAdmin ? 4 : 16),
                              bottomEnd: Radius.circular(isAdmin ? 16 : 4),
                            ),
                            border: isAdmin ? Border.all(color: DfwColors.line) : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(isAdmin ? Icons.support_agent_rounded : Icons.person_outline, size: 13, color: isAdmin ? DfwColors.deepCherry : Colors.white70),
                                  const SizedBox(width: 5),
                                  Text(
                                    isAdmin ? st.tr('فريق الدعم (${m.senderName})', 'Admin (${m.senderName})') : m.senderName,
                                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: isAdmin ? DfwColors.deepCherry : Colors.white70),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(m.message, style: TextStyle(color: isAdmin ? null : Colors.white, height: 1.45, fontSize: 13.5)),
                              if (m.createdAt != null && m.createdAt!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(formatDfwDateTime(m.createdAt, st.lang), style: TextStyle(fontSize: 10, color: isAdmin ? DfwColors.muted : Colors.white60)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: _ticket.isPending
                ? Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    decoration: BoxDecoration(color: Theme.of(context).cardColor, border: const Border(top: BorderSide(color: DfwColors.line))),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _msgCtrl,
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendReply(),
                            decoration: InputDecoration(
                              hintText: st.tr('اكتب رسالتك للدعم الفني...', 'Type your message to support...'),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(shape: const CircleBorder(), padding: const EdgeInsets.all(13)),
                          onPressed: _sending ? null : _sendReply,
                          child: _sending
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.send_rounded, size: 18),
                        ),
                      ],
                    ),
                  )
                : Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: dfwStatusVisual(_ticket.status, st).bg,
                      border: const Border(top: BorderSide(color: DfwColors.line)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.lock_outline_rounded, size: 18, color: dfwStatusVisual(_ticket.status, st).fg),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            st.tr(
                              'التذكرة (${dfwStatusVisual(_ticket.status, st).label}) — إرسال الرسائل متاح فقط عندما تكون حالة التذكرة قيد الانتظار.',
                              'Ticket is ${dfwStatusVisual(_ticket.status, st).label} — sending replies is only available while status is Pending.',
                            ),
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: dfwStatusVisual(_ticket.status, st).fg),
                          ),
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
