import 'package:material_ui/material_ui.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';

class DfwPillBadge extends StatelessWidget {
  final String label;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  const DfwPillBadge({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bg = background ?? DfwColors.primarySoft;
    final fg = foreground ?? DfwColors.deepCherry;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class DfwStatusVisual {
  final String label;
  final Color bg;
  final Color fg;
  final IconData icon;

  const DfwStatusVisual({
    required this.label,
    required this.bg,
    required this.fg,
    required this.icon,
  });
}

DfwStatusVisual dfwStatusVisual(String rawStatus, AppState st) {
  final s = rawStatus.toLowerCase().trim();
  switch (s) {
    case 'pending':
      return DfwStatusVisual(
        label: st.tr('قيد الانتظار', 'Pending'),
        bg: const Color(0xFFFFF3CD),
        fg: const Color(0xFFB45309),
        icon: Icons.schedule_rounded,
      );
    case 'processing':
      return DfwStatusVisual(
        label: st.tr('قيد التجهيز', 'Processing'),
        bg: const Color(0xFFDBEAFE),
        fg: const Color(0xFF1D4ED8),
        icon: Icons.settings_suggest_outlined,
      );
    case 'ready_for_pickup':
      return DfwStatusVisual(
        label: st.tr('جاهز للاستلام', 'Ready for Pickup'),
        bg: const Color(0xFFCCFBF1),
        fg: const Color(0xFF0F766E),
        icon: Icons.inventory_2_outlined,
      );
    case 'shipped':
      return DfwStatusVisual(
        label: st.tr('تم الشحن', 'Shipped'),
        bg: const Color(0xFFEDE9FE),
        fg: const Color(0xFF6D28D9),
        icon: Icons.local_shipping_outlined,
      );
    case 'delivered':
      return DfwStatusVisual(
        label: st.tr('تم التسليم', 'Delivered'),
        bg: DfwColors.successSoft,
        fg: DfwColors.success,
        icon: Icons.verified_rounded,
      );
    case 'cancelled':
      return DfwStatusVisual(
        label: st.tr('ملغي', 'Cancelled'),
        bg: DfwColors.dangerSoft,
        fg: DfwColors.danger,
        icon: Icons.cancel_outlined,
      );
    case 'paid':
      return DfwStatusVisual(
        label: st.tr('مدفوع', 'Paid'),
        bg: const Color(0xFFD1FAE5),
        fg: const Color(0xFF047857),
        icon: Icons.payments_outlined,
      );
    case 'unpaid':
      return DfwStatusVisual(
        label: st.tr('غير مدفوع', 'Unpaid'),
        bg: const Color(0xFFFFEDD5),
        fg: const Color(0xFFC2410C),
        icon: Icons.money_off_csred_outlined,
      );
    case 'refunded':
      return DfwStatusVisual(
        label: st.tr('مسترد', 'Refunded'),
        bg: const Color(0xFFF3E8FF),
        fg: const Color(0xFF7E22CE),
        icon: Icons.replay_rounded,
      );
    case 'failed':
      return DfwStatusVisual(
        label: st.tr('فشل', 'Failed'),
        bg: const Color(0xFFFEE2E2),
        fg: const Color(0xFFB91C1C),
        icon: Icons.error_outline_rounded,
      );
    case 'resolved':
      return DfwStatusVisual(
        label: st.tr('تم الحل', 'Resolved'),
        bg: DfwColors.successSoft,
        fg: DfwColors.success,
        icon: Icons.check_circle_outline,
      );
    case 'closed':
      return DfwStatusVisual(
        label: st.tr('مغلق', 'Closed'),
        bg: const Color(0xFFE2E8F0),
        fg: const Color(0xFF475569),
        icon: Icons.lock_outline,
      );
    case 'in_progress':
    case 'contacted':
      return DfwStatusVisual(
        label: st.tr(s == 'contacted' ? 'تم التواصل' : 'جارٍ العمل', s == 'contacted' ? 'Contacted' : 'In Progress'),
        bg: const Color(0xFFE0F2FE),
        fg: const Color(0xFF0369A1),
        icon: Icons.sync_rounded,
      );
    case 'quoted':
      return DfwStatusVisual(
        label: st.tr('تم التسعير', 'Quoted'),
        bg: const Color(0xFFFAE8FF),
        fg: const Color(0xFFA21CAF),
        icon: Icons.request_quote_outlined,
      );
    case 'published':
    case 'approved':
      return DfwStatusVisual(
        label: st.tr(s == 'published' ? 'منشور' : 'معتمد', s == 'published' ? 'Published' : 'Approved'),
        bg: DfwColors.successSoft,
        fg: DfwColors.success,
        icon: Icons.check_circle_outline,
      );
    case 'pending_approval':
      return DfwStatusVisual(
        label: st.tr('بانتظار الاعتماد', 'Pending Review'),
        bg: const Color(0xFFFFF3CD),
        fg: const Color(0xFFB45309),
        icon: Icons.hourglass_top_rounded,
      );
    case 'rejected':
    case 'changes_requested':
      return DfwStatusVisual(
        label: st.tr(s == 'rejected' ? 'مرفوض' : 'مطلوب تعديل', s == 'rejected' ? 'Rejected' : 'Changes Requested'),
        bg: DfwColors.dangerSoft,
        fg: DfwColors.danger,
        icon: Icons.report_problem_outlined,
      );
    case 'draft':
    default:
      return DfwStatusVisual(
        label: rawStatus.toUpperCase(),
        bg: const Color(0xFFF1EDE8),
        fg: DfwColors.muted,
        icon: Icons.label_outline,
      );
  }
}

class DfwStatusBadge extends StatelessWidget {
  final String status;
  final AppState state;
  final bool showIcon;

  const DfwStatusBadge({
    super.key,
    required this.status,
    required this.state,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final v = dfwStatusVisual(status, state);
    return DfwPillBadge(
      label: v.label,
      background: v.bg,
      foreground: v.fg,
      icon: showIcon ? v.icon : null,
    );
  }
}

class DfwOrderProgressTracker extends StatefulWidget {
  final String status;
  final AppState state;
  final String? createdAt;

  const DfwOrderProgressTracker({
    super.key,
    required this.status,
    required this.state,
    this.createdAt,
  });

  @override
  State<DfwOrderProgressTracker> createState() => _DfwOrderProgressTrackerState();
}

class _DfwOrderProgressTrackerState extends State<DfwOrderProgressTracker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  static const _flow = <String>[
    'pending',
    'processing',
    'ready_for_pickup',
    'shipped',
    'delivered',
  ];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    final current = widget.status.toLowerCase().trim();
    final isCancelled = current == 'cancelled';
    final currentIdx = _flow.indexOf(current);
    final currentVisual = dfwStatusVisual(current, st);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  st.tr('متابعة حالة الطلب', 'Order Progress Tracking'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                DfwStatusBadge(status: current, state: st),
              ],
            ),
            if (widget.createdAt != null && widget.createdAt!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                '${st.tr('تاريخ الإنشاء:', 'Created:')} ${formatDfwDateTime(widget.createdAt, st.lang)}',
                style: const TextStyle(color: DfwColors.muted, fontSize: 11.5),
              ),
            ],
            const SizedBox(height: 18),
            if (isCancelled)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DfwColors.dangerSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: DfwColors.danger.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    _AnimatedBeaconDot(controller: _pulseCtrl, color: DfwColors.danger),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            st.tr('تم إلغاء الطلب', 'Order Cancelled'),
                            style: const TextStyle(
                              color: DfwColors.danger,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            st.tr(
                              'توقف مسار تنفيذ الطلب عند حالة الإلغاء.',
                              'Order fulfillment stopped at cancelled status.',
                            ),
                            style: const TextStyle(color: DfwColors.onDangerSoft, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  Row(
                    children: List.generate(_flow.length * 2 - 1, (rawIdx) {
                      if (rawIdx.isOdd) {
                        final leftIdx = rawIdx ~/ 2;
                        final done = currentIdx > leftIdx;
                        final leftColor = done
                            ? dfwStatusVisual(_flow[leftIdx], st).fg
                            : DfwColors.line;
                        return Expanded(
                          child: Container(
                            height: 3,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: leftColor,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      }
                      final stepIdx = rawIdx ~/ 2;
                      final stepKey = _flow[stepIdx];
                      final vis = dfwStatusVisual(stepKey, st);
                      final isDone = currentIdx > stepIdx || (current == 'delivered' && stepIdx == _flow.length - 1);
                      final isActive = currentIdx == stepIdx && current != 'delivered';

                      if (isActive) {
                        return _AnimatedBeaconDot(controller: _pulseCtrl, color: vis.fg);
                      }
                      return Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDone ? vis.fg : DfwColors.surfaceSoft,
                          border: Border.all(
                            color: isDone ? vis.fg : DfwColors.line,
                            width: 1.5,
                          ),
                        ),
                        child: Icon(
                          isDone ? Icons.check_rounded : vis.icon,
                          size: 14,
                          color: isDone ? Colors.white : DfwColors.muted,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: _flow.map((stepKey) {
                      final idx = _flow.indexOf(stepKey);
                      final vis = dfwStatusVisual(stepKey, st);
                      final isCurrent = currentIdx == idx;
                      final isDone = currentIdx >= idx;
                      return Expanded(
                        child: Text(
                          vis.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isCurrent ? FontWeight.w900 : (isDone ? FontWeight.w700 : FontWeight.w500),
                            color: isCurrent ? vis.fg : (isDone ? null : DfwColors.muted),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: currentVisual.bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        _AnimatedBeaconDot(controller: _pulseCtrl, color: currentVisual.fg, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            st.tr(
                              'الحالة الحالية: ${currentVisual.label}',
                              'Active Stage: ${currentVisual.label}',
                            ),
                            style: TextStyle(
                              color: currentVisual.fg,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedBeaconDot extends StatelessWidget {
  final AnimationController controller;
  final Color color;
  final double size;

  const _AnimatedBeaconDot({
    required this.controller,
    required this.color,
    this.size = 30,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(controller.value);
        final haloAlpha = 0.08 + (0.48 * t);
        final coreColor = Color.lerp(color.withValues(alpha: 0.35), color, 0.35 + 0.65 * t)!;
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: haloAlpha),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.45 * t),
                blurRadius: 8 + 8 * t,
                spreadRadius: 1 + 2.5 * t,
              ),
            ],
          ),
          child: Container(
            width: size * 0.56,
            height: size * 0.56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: coreColor,
              border: Border.all(color: Colors.white, width: 1.5),
            ),
          ),
        );
      },
    );
  }
}
