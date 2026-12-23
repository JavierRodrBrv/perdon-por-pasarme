import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class FloatingGlassDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  const FloatingGlassDock({
    required this.currentIndex,
    required this.onDestinationSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = <_DockItemData>[
      _DockItemData(
        label: l10n.navControl,
        icon: Icons.shield_outlined,
        activeIcon: Icons.shield_rounded,
      ),
      _DockItemData(
        label: l10n.navRules,
        icon: Icons.tune_outlined,
        activeIcon: Icons.tune_rounded,
      ),
      _DockItemData(
        label: l10n.navGallery,
        icon: Icons.videocam_outlined,
        activeIcon: Icons.videocam_rounded,
      ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.space20,
          AppTokens.space8,
          AppTokens.space20,
          AppTokens.dockBottomSpacing,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppTokens.dockMaxWidth),
            child: LiquidGlassContainer(
              elevated: true,
              borderRadius: AppTokens.radiusPill,
              blurSigma: AppTokens.blurSigmaStrong,
              padding: const EdgeInsets.all(AppTokens.space4 + 2.0),
              child: SizedBox(
                height: AppTokens.dockHeight - AppTokens.space12,
                child: Row(
                  children: [
                    for (var index = 0; index < items.length; index++)
                      Expanded(
                        child: _DockDestinationButton(
                          item: items[index],
                          selected: index == currentIndex,
                          onTap: () => onDestinationSelected(index),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _DockItemData {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _DockItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

final class _DockDestinationButton extends StatelessWidget {
  final _DockItemData item;
  final bool selected;
  final VoidCallback onTap;

  const _DockDestinationButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final foreground = selected ? palette.ctaForeground : palette.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
          child: AnimatedContainer(
            duration: AppTokens.motionFast,
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected ? palette.ctaBackground : AppColors.transparent,
              borderRadius: BorderRadius.circular(AppTokens.radiusPill),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space8,
              vertical: AppTokens.space8,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.activeIcon : item.icon,
                  size: AppTokens.iconSm,
                  color: foreground,
                ),
                const SizedBox(width: AppTokens.space8 - 2.0),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
