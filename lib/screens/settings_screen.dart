import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/debt_models.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _syncStatusText(SyncStatus status, AppStrings strings) {
    return switch (status) {
      SyncStatus.synced => strings.statusSynced,
      SyncStatus.syncing => strings.statusSyncing,
      SyncStatus.pending => strings.statusPending,
      SyncStatus.offline => strings.statusOffline,
      SyncStatus.notConnected => strings.statusNotConnected,
      SyncStatus.error => strings.statusError,
    };
  }

  Color _syncStatusColor(BuildContext context, SyncStatus status) {
    return switch (status) {
      SyncStatus.synced => AppColors.receivable,
      SyncStatus.syncing => Theme.of(context).colorScheme.primary,
      SyncStatus.pending => AppColors.warning,
      SyncStatus.offline => Theme.of(context).colorScheme.outline,
      SyncStatus.notConnected => Theme.of(context).colorScheme.outline,
      SyncStatus.error => AppColors.debt,
    };
  }

  Future<void> _handleBackup(BuildContext context) async {
    final state = AppStateScope.of(context);
    final ok = await state.backupToDrive(interactive: true);
    if (!context.mounted) return;
    final strings = state.strings;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.backupSuccess)),
      );
    } else if (state.lastSyncError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.lastSyncError!)),
      );
    }
  }

  Future<void> _handleRestore(BuildContext context) async {
    final state = AppStateScope.of(context);
    final strings = state.strings;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.restoreConfirmTitle),
        content: Text(strings.restoreConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(strings.restore),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final result = await state.restoreFromDrive();
    if (!context.mounted) return;

    final message = switch (result) {
      RestoreResult.restored => strings.restoreSuccess,
      RestoreResult.notFound => strings.noBackupFound,
      RestoreResult.offline => strings.offlineCannotSync,
      RestoreResult.busy => strings.statusSyncing,
      RestoreResult.error => state.lastSyncError ?? strings.statusError,
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final scheme = Theme.of(context).colorScheme;
    final user = state.signedInUser;
    final statusColor = _syncStatusColor(context, state.syncStatus);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.settings),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            strings.generalSection,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.languageLabel,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppLanguage.values.map((lang) {
                      return ChoiceChip(
                        label: Text(lang.nativeName),
                        selected: state.language == lang,
                        onSelected: (_) => state.setLanguage(lang),
                      );
                    }).toList(),
                  ),
                  const Divider(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          strings.defaultCurrency,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      DropdownButton<String>(
                        value: state.defaultCurrency,
                        underline: const SizedBox.shrink(),
                        items: supportedCurrencies
                            .map(
                              (c) => DropdownMenuItem<String>(
                                value: c.code,
                                child: Text('${c.code} (${c.symbol})'),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            state.setDefaultCurrency(value);
                          }
                        },
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Text(
                    strings.theme,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          label: Text(strings.themeSystem),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          label: Text(strings.themeLight),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          label: Text(strings.themeDark),
                        ),
                      ],
                      selected: {state.themeMode},
                      onSelectionChanged: (values) =>
                          state.setThemeMode(values.first),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            strings.cloudSection,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            color: scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.cloud_outlined, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          strings.googleDriveBackup,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _syncStatusText(state.syncStatus, strings),
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    strings.googleDriveSubtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 14),
                  if (user == null)
                    FilledButton.icon(
                      onPressed: state.isSyncing
                          ? null
                          : () async {
                              await state.signInToGoogle();
                            },
                      icon: const Icon(Icons.login_rounded),
                      label: Text(strings.signInGoogle),
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            child: Text(
                              user.email.substring(0, 1).toUpperCase(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayName ?? strings.signedInAs,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  user.email,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: state.isSyncing
                                ? null
                                : () => state.signOutFromGoogle(),
                            child: Text(strings.signOut),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(strings.autoBackupTitle),
                      subtitle: Text(strings.autoBackupSubtitle),
                      value: state.autoBackupEnabled,
                      onChanged: state.setAutoBackupEnabled,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${strings.lastBackup}: ${state.lastBackupAt != null ? strings.formatDateTime(state.lastBackupAt!) : strings.neverBackedUp}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: state.isSyncing
                                ? null
                                : () => _handleBackup(context),
                            icon: state.isSyncing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.cloud_upload_outlined),
                            label: Text(strings.backupNow),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: state.isSyncing
                                ? null
                                : () => _handleRestore(context),
                            icon: const Icon(Icons.cloud_download_outlined),
                            label: Text(strings.restoreFromDrive),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (state.lastSyncError != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.debt.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.lastSyncError!,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: AppColors.debt,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          if (state.lastErrorIsConfig) ...[
                            const SizedBox(height: 6),
                            Text(
                              strings.googleSignInSetupHint,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
