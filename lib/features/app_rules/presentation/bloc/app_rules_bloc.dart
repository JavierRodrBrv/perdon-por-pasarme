import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:perdon_por_pasarme/core/error/failures.dart';
import 'package:perdon_por_pasarme/core/usecases/usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/entities/lockout_trigger.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/repositories/app_rules_repository.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/delete_app_rule_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/get_installed_apps_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/get_monitored_rules_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/save_app_rule_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/sync_usage_and_lockouts_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/domain/usecases/trigger_manual_lockout_usecase.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_event.dart';
import 'package:perdon_por_pasarme/features/app_rules/presentation/bloc/app_rules_state.dart';

export 'app_rules_event.dart';
export 'app_rules_state.dart';

final class AppRulesBloc extends Bloc<AppRulesEvent, AppRulesState> {
  final GetMonitoredRulesUseCase _getMonitoredRules;
  final SaveAppRuleUseCase _saveAppRule;
  final DeleteAppRuleUseCase _deleteAppRule;
  final GetInstalledAppsUseCase _getInstalledApps;
  final SyncUsageAndLockoutsUseCase _syncUsageAndLockouts;
  final TriggerManualLockoutUseCase _triggerManualLockout;
  final AppRulesRepository _repository;
  StreamSubscription<LockoutTrigger>? _lockoutSubscription;

  AppRulesBloc({
    required this._getMonitoredRules,
    required this._saveAppRule,
    required this._deleteAppRule,
    required this._getInstalledApps,
    required this._syncUsageAndLockouts,
    required this._triggerManualLockout,
    required this._repository,
  }) : super(const AppRulesState()) {
    on<AppRulesLoaded>(_onLoaded);
    on<AppRulesSynced>(_onSynced);
    on<AppRulesInstalledAppsRequested>(_onInstalledAppsRequested);
    on<AppRulesDraftInitialized>(_onDraftInitialized);
    on<AppRulesDraftAppSelected>(_onDraftAppSelected);
    on<AppRulesDraftLimitChanged>(_onDraftLimitChanged);
    on<AppRulesDraftPunishmentDaysChanged>(_onDraftPunishmentDaysChanged);
    on<AppRulesSaved>(_onSaved);
    on<AppRulesDeleted>(_onDeleted);
    on<AppRulesManualLockoutTriggered>(_onManualLockoutTriggered);
    on<AppRulesPendingLockoutChecked>(_onPendingLockoutChecked);
    on<AppRulesLockoutReceived>(_onLockoutReceived);
    on<AppRulesLockoutHandled>(_onLockoutHandled);
    on<AppRulesFeedbackCleared>(_onFeedbackCleared);

    _lockoutSubscription = _repository.watchLockoutTriggers().listen(
      (trigger) => add(AppRulesLockoutReceived(trigger)),
    );
  }

  Future<void> _onLoaded(
    AppRulesLoaded event,
    Emitter<AppRulesState> emit,
  ) async {
    emit(state.copyWith(status: AppRulesStatus.loading, clearError: true));
    final result = await _getMonitoredRules(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(status: AppRulesStatus.failure, errorMessage: failure.message),
      ),
      (rules) => emit(state.copyWith(status: AppRulesStatus.loaded, rules: rules)),
    );
  }

  Future<void> _onSynced(
    AppRulesSynced event,
    Emitter<AppRulesState> emit,
  ) async {
    final result = await _syncUsageAndLockouts(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (rules) => emit(state.copyWith(status: AppRulesStatus.loaded, rules: rules)),
    );
  }

  Future<void> _onInstalledAppsRequested(
    AppRulesInstalledAppsRequested event,
    Emitter<AppRulesState> emit,
  ) async {
    emit(state.copyWith(loadingInstalledApps: true, clearError: true));
    final result = await _getInstalledApps(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(loadingInstalledApps: false, errorMessage: failure.message),
      ),
      (apps) => emit(state.copyWith(loadingInstalledApps: false, installedApps: apps)),
    );
  }

  void _onDraftInitialized(
    AppRulesDraftInitialized event,
    Emitter<AppRulesState> emit,
  ) {
    emit(state.withDraftFromRule(event.rule));
  }

  void _onDraftAppSelected(
    AppRulesDraftAppSelected event,
    Emitter<AppRulesState> emit,
  ) {
    emit(
      state.copyWith(
        draftPackageName: event.app.packageName,
        draftAppLabel: event.app.appLabel,
        editingExistingRule: false,
        clearDraftLockedUntil: true,
        clearError: true,
      ),
    );
  }

  void _onDraftLimitChanged(
    AppRulesDraftLimitChanged event,
    Emitter<AppRulesState> emit,
  ) {
    emit(state.copyWith(draftDailyLimitMinutes: event.minutes));
  }

  void _onDraftPunishmentDaysChanged(
    AppRulesDraftPunishmentDaysChanged event,
    Emitter<AppRulesState> emit,
  ) {
    emit(state.copyWith(draftPunishmentDays: event.days));
  }

  Future<void> _onSaved(
    AppRulesSaved event,
    Emitter<AppRulesState> emit,
  ) async {
    emit(state.copyWith(status: AppRulesStatus.saving, clearError: true));
    final result = await _saveAppRule(state.toDraftRule());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AppRulesStatus.loaded,
          feedbackType: failure is LockoutActiveFailure
              ? AppRulesFeedbackType.lockoutProtected
              : AppRulesFeedbackType.error,
          errorMessage: failure.message,
        ),
      ),
      (saved) => emit(state.withUpsertedRule(saved)),
    );
  }

  Future<void> _onDeleted(
    AppRulesDeleted event,
    Emitter<AppRulesState> emit,
  ) async {
    emit(state.copyWith(status: AppRulesStatus.saving, clearError: true));
    final result = await _deleteAppRule(event.packageName);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AppRulesStatus.loaded,
          feedbackType: failure is LockoutActiveFailure
              ? AppRulesFeedbackType.lockoutProtected
              : AppRulesFeedbackType.error,
          errorMessage: failure.message,
        ),
      ),
      (_) => emit(state.withDeletedRule(event.packageName)),
    );
  }

  Future<void> _onManualLockoutTriggered(
    AppRulesManualLockoutTriggered event,
    Emitter<AppRulesState> emit,
  ) async {
    final result = await _triggerManualLockout(event.packageName);
    result.fold(
      (failure) => emit(
        state.copyWith(
          feedbackType: AppRulesFeedbackType.error,
          errorMessage: failure.message,
        ),
      ),
      (lockedRule) => emit(state.withManualLockoutRule(lockedRule)),
    );
  }

  Future<void> _onPendingLockoutChecked(
    AppRulesPendingLockoutChecked event,
    Emitter<AppRulesState> emit,
  ) async {
    final result = await _repository.consumePendingLockout();
    result.fold(
      (_) {},
      (trigger) => emit(state.copyWith(pendingLockoutTrigger: trigger)),
    );
  }

  void _onLockoutReceived(
    AppRulesLockoutReceived event,
    Emitter<AppRulesState> emit,
  ) {
    emit(state.copyWith(pendingLockoutTrigger: event.trigger));
  }

  void _onLockoutHandled(
    AppRulesLockoutHandled event,
    Emitter<AppRulesState> emit,
  ) {
    emit(state.copyWith(clearPendingLockout: true));
  }

  void _onFeedbackCleared(
    AppRulesFeedbackCleared event,
    Emitter<AppRulesState> emit,
  ) {
    emit(
      state.copyWith(feedbackType: AppRulesFeedbackType.none, clearError: true),
    );
  }

  @override
  Future<void> close() async {
    await _lockoutSubscription?.cancel();
    return super.close();
  }
}
