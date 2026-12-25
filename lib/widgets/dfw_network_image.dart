import 'package:material_ui/material_ui.dart';
import '../core/env_config.dart';
import '../core/theme.dart';

class DfwNetworkImage extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final IconData fallbackIcon;

  const DfwNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.fallbackIcon = Icons.checkroom_outlined,
  });

  @override
  Widget build(BuildContext context) {
    final clean = EnvConfig.resolveMediaUrl(url);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final placeholderColor = isDark ? DfwColors.darkLinen : DfwColors.surfaceSoft;

    if (clean == null || clean.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: placeholderColor,
        alignment: Alignment.center,
        child: Icon(fallbackIcon, color: DfwColors.muted, size: 28),
      );
    }

    return Image.network(
      clean,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => Container(
        width: width,
        height: height,
        color: placeholderColor,
        alignment: Alignment.center,
        child: Icon(fallbackIcon, color: DfwColors.muted, size: 28),
      ),
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return Container(
          width: width,
          height: height,
          color: placeholderColor,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
  }
}
