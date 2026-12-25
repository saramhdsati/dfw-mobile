import 'package:material_ui/material_ui.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'dfw_network_image.dart';
import 'dfw_status_widgets.dart';

class DfwProductGridCard extends StatelessWidget {
  final AppState state;
  final ProductModel product;
  final VoidCallback onTap;
  final bool showVendorStatus;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleActive;

  const DfwProductGridCard({
    super.key,
    required this.state,
    required this.product,
    required this.onTap,
    this.showVendorStatus = false,
    this.onEdit,
    this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    final st = state;
    final p = product;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: Colors.white,
                    padding: showVendorStatus ? const EdgeInsets.all(10) : EdgeInsets.zero,
                    child: DfwNetworkImage(url: p.bestImage, fit: BoxFit.contain),
                  ),
                  if (showVendorStatus) ...[
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: DfwStatusBadge(
                        status: p.isActive ? 'approved' : 'closed',
                        state: st,
                        showIcon: false,
                      ),
                    ),
                    if (onEdit != null)
                      PositionedDirectional(
                        top: 4,
                        end: 4,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.9),
                          shape: const CircleBorder(),
                          child: IconButton(
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            padding: EdgeInsets.zero,
                            tooltip: st.tr('تعديل', 'Edit'),
                            icon: const Icon(Icons.edit_outlined, size: 17, color: DfwColors.ink),
                            onPressed: onEdit,
                          ),
                        ),
                      ),
                  ] else
                    PositionedDirectional(
                      top: 8,
                      start: 8,
                      child: DfwPillBadge(
                        label: 'MOQ ${p.moq}',
                        background: Colors.black.withValues(alpha: 0.72),
                        foreground: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name(st.lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  const SizedBox(height: 3),
                  if (showVendorStatus)
                    Row(
                      children: [
                        DfwPillBadge(
                          label: 'MOQ ${p.moq}',
                          background: DfwColors.surfaceSoft,
                          foreground: DfwColors.ink,
                        ),
                        if (p.sku != null && p.sku!.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              p.sku!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10, color: DfwColors.muted),
                            ),
                          ),
                        ],
                      ],
                    )
                  else if (p.vendor != null)
                    Text(
                      p.vendor!.name(st.lang),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: DfwColors.muted),
                    ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        p.price != null ? '${p.price!.toStringAsFixed(0)} ${st.currencyLabel}' : '—',
                        style: const TextStyle(
                          color: DfwColors.deepCherry,
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                      if (onToggleActive != null)
                        GestureDetector(
                          onTap: onToggleActive,
                          child: Icon(
                            Icons.power_settings_new_rounded,
                            size: 18,
                            color: p.isActive ? DfwColors.success : DfwColors.muted,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
