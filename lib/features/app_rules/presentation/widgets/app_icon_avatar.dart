import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';

final class AppIconAvatar extends StatelessWidget {
  final String appLabel;
  final Uint8List? iconBytes;
  final double size;
  final bool locked;

  const AppIconAvatar({
    required this.appLabel,
    this.iconBytes,
    this.size = 44.0,
    this.locked = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bytes = iconBytes;
    final hasIcon = bytes != null && bytes.isNotEmpty;
    final initial = appLabel.trim().isEmpty
        ? '?'
        : appLabel.trim().substring(0, 1).toUpperCase();

    final Widget baseTile = DecoratedBox(
      decoration: BoxDecoration(
        color: locked && !hasIcon ? palette.vermilionTint : palette.subtleFill,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(
          color: locked ? palette.vermilionRec : palette.hairlineBorder,
        ),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: hasIcon
            ? ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusSm - 1.0),
                child: Image.memory(
                  bytes,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                ),
              )
            : Center(
                child: locked
                    ? Icon(
                        Icons.lock_outline_rounded,
                        size: AppTokens.iconMd - 2.0,
                        color: palette.vermilionRec,
                      )
                    : Text(
                        initial,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
              ),
      ),
    );

    if (!locked || !hasIcon) {
      return baseTile;
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          baseTile,
          Positioned(
            right: -3.0,
            bottom: -3.0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.vermilionRec,
                shape: BoxShape.circle,
                border: Border.all(color: palette.canvas, width: 1.5),
              ),
              child: const SizedBox(
                width: 18.0,
                height: 18.0,
                child: Icon(
                  Icons.lock_rounded,
                  size: 11.0,
                  color: AppColors.darkTextPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
