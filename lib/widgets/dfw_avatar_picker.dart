import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import 'dfw_network_image.dart';

class DfwAvatarPicker extends StatelessWidget {
  final String? localPath;
  final String? remoteUrl;
  final String buttonLabel;
  final VoidCallback onPick;
  final IconData fallbackIcon;
  final bool isCircle;

  const DfwAvatarPicker({
    super.key,
    required this.localPath,
    required this.remoteUrl,
    required this.buttonLabel,
    required this.onPick,
    this.fallbackIcon = Icons.person_outline,
    this.isCircle = true,
  });

  @override
  Widget build(BuildContext context) {
    final Widget imageWidget = (localPath != null && localPath!.isNotEmpty)
        ? Image.file(File(localPath!), fit: BoxFit.cover)
        : (remoteUrl != null && remoteUrl!.isNotEmpty)
            ? DfwNetworkImage(url: remoteUrl, fit: BoxFit.cover, fallbackIcon: fallbackIcon)
            : Container(
                color: DfwColors.primarySoft,
                alignment: Alignment.center,
                child: Icon(fallbackIcon, size: 38, color: DfwColors.deepCherry),
              );

    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              SizedBox(
                width: 94,
                height: 94,
                child: isCircle
                    ? ClipOval(child: imageWidget)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: imageWidget,
                      ),
              ),
              PositionedDirectional(
                bottom: 0,
                end: 0,
                child: InkWell(
                  onTap: onPick,
                  child: const CircleAvatar(
                    radius: 15,
                    backgroundColor: DfwColors.deepCherry,
                    child: Icon(Icons.camera_alt_outlined, size: 15, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onPick,
            icon: const Icon(Icons.photo_camera_outlined, size: 18),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}
