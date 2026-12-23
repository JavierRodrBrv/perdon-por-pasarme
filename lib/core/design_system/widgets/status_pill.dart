import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_text_styles.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';

enum StatusPillTone { neutral, onTrack, warning, blocked }

final class StatusPill extends StatelessWidget {
  final String label;
  final StatusPillTone tone;
  final bool forceDarkOptical;

  const StatusPill({
    required this.label,
    required this.tone,
    this.forceDarkOptical = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final palette = forceDarkOptical ? AppPalette.dark : context.palette;
    final (dotColor, tintColor, textColor) = switch (tone) {
      StatusPillTone.onTrack => (
        palette.sageSuccess,
        palette.sageTint,
        palette.sageText,
      ),
      StatusPillTone.warning => (
        palette.amberWarning,
        palette.amberTint,
        palette.amberText,
      ),
      StatusPillTone.blocked => (
        palette.vermilionRec,
        palette.vermilionTint,
        palette.vermilionText,
      ),
      StatusPillTone.neutral => (
        palette.textSecondary,
        palette.subtleFill,
        palette.textPrimary,
      ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: tintColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: AppTokens.space4 + 2.0,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
              child: const SizedBox(
                width: AppTokens.statusDotSize,
                height: AppTokens.statusDotSize,
              ),
            ),
            const SizedBox(width: AppTokens.space8),
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.tabularLabel(textColor),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
