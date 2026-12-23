import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:perdon_por_pasarme/core/design_system/app_colors.dart';
import 'package:perdon_por_pasarme/core/design_system/app_tokens.dart';
import 'package:perdon_por_pasarme/core/design_system/widgets/liquid_glass_container.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/installed_app.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_bloc.dart';
import 'package:perdon_por_pasarme/l10n/generated/app_localizations.dart';

final class InstalledAppPickerSheet extends StatefulWidget {
  const InstalledAppPickerSheet({super.key});

  static Future<InstalledApp?> show(BuildContext context) {
    final appRulesBloc = context.read<AppRulesBloc>();
    if (appRulesBloc.state.installedApps.isEmpty &&
        !appRulesBloc.state.loadingInstalledApps) {
      appRulesBloc.add(const AppRulesInstalledAppsRequested());
    }
    return showModalBottomSheet<InstalledApp>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => BlocProvider<AppRulesBloc>.value(
        value: appRulesBloc,
        child: const InstalledAppPickerSheet(),
      ),
    );
  }

  @override
  State<InstalledAppPickerSheet> createState() =>
      _InstalledAppPickerSheetState();
}

final class _InstalledAppPickerSheetState
    extends State<InstalledAppPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppTokens.space12,
          AppTokens.space24,
          AppTokens.space12,
          AppTokens.space12 + viewInsets.bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: AppTokens.maxContentWidth,
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: LiquidGlassContainer(
            elevated: true,
            blurSigma: AppTokens.blurSigmaStrong,
            padding: const EdgeInsets.all(AppTokens.space20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.divider,
                      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
                    ),
                    child: const SizedBox(width: 40.0, height: 4.0),
                  ),
                ),
                const SizedBox(height: AppTokens.space16),
                Text(l10n.ruleSelectApp, style: textTheme.titleLarge),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value.trim()),
                  decoration: InputDecoration(
                    hintText: l10n.ruleSearchApps,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: AppTokens.iconMd - 2.0,
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                Expanded(
                  child: BlocBuilder<AppRulesBloc, AppRulesState>(
                    buildWhen: (previous, current) =>
                        previous.installedApps != current.installedApps ||
                        previous.loadingInstalledApps !=
                            current.loadingInstalledApps,
                    builder: (context, state) {
                      if (state.loadingInstalledApps &&
                          state.installedApps.isEmpty) {
                        return Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: palette.textPrimary,
                          ),
                        );
                      }

                      final normalizedQuery = _query.toLowerCase();
                      final filtered = normalizedQuery.isEmpty
                          ? state.installedApps
                          : state.installedApps
                                .where(
                                  (app) =>
                                      app.appLabel.toLowerCase().contains(
                                        normalizedQuery,
                                      ) ||
                                      app.packageName.toLowerCase().contains(
                                        normalizedQuery,
                                      ),
                                )
                                .toList(growable: false);

                      if (filtered.isEmpty) {
                        return Center(
                          child: Text(
                            l10n.ruleNoInstalledApps,
                            style: textTheme.bodyMedium,
                          ),
                        );
                      }

                      return CustomScrollView(
                        slivers: [
                          SliverList.separated(
                            itemCount: filtered.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: AppTokens.space8),
                            itemBuilder: (context, index) {
                              final app = filtered[index];
                              return _InstalledAppTile(
                                app: app,
                                onTap: () => Navigator.of(context).pop(app),
                              );
                            },
                          ),
                        ],
                      );
                    },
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

final class _InstalledAppTile extends StatelessWidget {
  final InstalledApp app;
  final VoidCallback onTap;

  const _InstalledAppTile({
    required this.app,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final initial = app.appLabel.trim().isEmpty
        ? '?'
        : app.appLabel.trim().substring(0, 1).toUpperCase();

    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.subtleFill,
            borderRadius: BorderRadius.circular(AppTokens.radiusMd),
            border: Border.all(color: palette.hairlineBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space12,
              vertical: AppTokens.space12,
            ),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.glassTop,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(color: palette.hairlineBorder),
                  ),
                  child: SizedBox(
                    width: 40.0,
                    height: 40.0,
                    child: Center(
                      child: Text(initial, style: textTheme.titleMedium),
                    ),
                  ),
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.appLabel,
                        style: textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        app.packageName,
                        style: textTheme.labelSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppTokens.iconMd - 2.0,
                  color: palette.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
