import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class PermissionsBanner extends StatelessWidget {
  final int missingCount;
  final VoidCallback onTap;

  const PermissionsBanner({
    required this.missingCount,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return LiquidGlassContainer(
      onTap: onTap,
      borderRadius: AppTokens.radiusMd,
      padding: const EdgeInsets.all(AppTokens.space16),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: palette.amberTint,
              borderRadius: BorderRadius.circular(AppTokens.radiusSm),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.space12 - 2.0),
              child: Icon(
                Icons.gpp_maybe_outlined,
                color: palette.amberWarning,
                size: AppTokens.iconMd,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.permissionsBannerTitle,
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppTokens.space4),
                Text(
                  l10n.permissionsBannerSubtitle(missingCount),
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppTokens.space8),
          Icon(
            Icons.chevron_right_rounded,
            color: palette.textSecondary,
            size: AppTokens.iconMd,
          ),
        ],
      ),
    );
  }
}
