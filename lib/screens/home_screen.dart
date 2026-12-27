import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/debt_models.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../widgets/add_debt_sheet.dart';
import '../widgets/person_form_sheet.dart';
import 'person_detail_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  String? _selectedSummaryCurrency;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddRecord() async {
    final saved = await showAddDebtSheet(context);
    if (saved == true && mounted) {
      final strings = AppStateScope.of(context).strings;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.recordSaved)),
      );
    }
  }

  Future<void> _openAddPerson() async {
    final created = await showPersonFormSheet(context);
    if (created != null && mounted) {
      final strings = AppStateScope.of(context).strings;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.personSaved)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final totalsMap = state.globalTotalsByCurrency;
    final currencies = totalsMap.keys.toList();
    final activeCurrency =
        currencies.contains(_selectedSummaryCurrency)
            ? _selectedSummaryCurrency!
            : currencies.first;
    final currentTotals = totalsMap[activeCurrency]!;
    final people = state.filteredPeople;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          strings.appTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          _SyncStatusPill(
            status: state.syncStatus,
            strings: strings,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(),
              ),
            ),
          ),
          IconButton(
            tooltip: strings.addPerson,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onPressed: _openAddPerson,
          ),
          IconButton(
            tooltip: strings.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async {
                if (state.signedInUser != null && state.isOnline) {
                  await state.backupToDrive(interactive: false);
                }
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: _SummaryCard(
                        totals: currentTotals,
                        currencies: currencies,
                        selectedCurrency: activeCurrency,
                        strings: strings,
                        onSelectCurrency: (code) =>
                            setState(() => _selectedSummaryCurrency = code),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: _searchController,
                        onChanged: state.setSearchQuery,
                        decoration: InputDecoration(
                          hintText: strings.searchHint,
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: state.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    state.setSearchQuery('');
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Row(
                        children: [
                          _FilterChipItem(
                            label: strings.filterAll,
                            selected: state.activeFilter == HomeFilter.all,
                            onSelected: () => state.setFilter(HomeFilter.all),
                          ),
                          const SizedBox(width: 8),
                          _FilterChipItem(
                            label: strings.filterReceivable,
                            selected:
                                state.activeFilter == HomeFilter.receivable,
                            onSelected: () =>
                                state.setFilter(HomeFilter.receivable),
                          ),
                          const SizedBox(width: 8),
                          _FilterChipItem(
                            label: strings.filterDebt,
                            selected: state.activeFilter == HomeFilter.debt,
                            onSelected: () => state.setFilter(HomeFilter.debt),
                          ),
                          const SizedBox(width: 8),
                          _FilterChipItem(
                            label: strings.filterSettled,
                            selected: state.activeFilter == HomeFilter.settled,
                            onSelected: () =>
                                state.setFilter(HomeFilter.settled),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (people.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _EmptyPeopleView(
                        hasAnyPeople: state.people.isNotEmpty,
                        strings: strings,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      sliver: SliverList.separated(
                        itemCount: people.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final overview = people[index];
                          return _PersonCard(
                            overview: overview,
                            strings: strings,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PersonDetailScreen(
                                  personId: overview.person.id,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddRecord,
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.addRecord),
      ),
    );
  }
}

class _SyncStatusPill extends StatelessWidget {
  const _SyncStatusPill({
    required this.status,
    required this.strings,
    required this.onTap,
  });

  final SyncStatus status;
  final AppStrings strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color, tooltip) = switch (status) {
      SyncStatus.synced => (
          Icons.cloud_done_outlined,
          AppColors.receivable,
          strings.statusSynced,
        ),
      SyncStatus.syncing => (
          Icons.cloud_sync_outlined,
          Theme.of(context).colorScheme.primary,
          strings.statusSyncing,
        ),
      SyncStatus.pending => (
          Icons.cloud_upload_outlined,
          AppColors.warning,
          strings.statusPending,
        ),
      SyncStatus.offline => (
          Icons.cloud_off_outlined,
          Theme.of(context).colorScheme.outline,
          strings.statusOffline,
        ),
      SyncStatus.notConnected => (
          Icons.cloud_outlined,
          Theme.of(context).colorScheme.outline,
          strings.statusNotConnected,
        ),
      SyncStatus.error => (
          Icons.error_outline_rounded,
          AppColors.debt,
          strings.statusError,
        ),
    };

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: status == SyncStatus.syncing
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              : Icon(icon, size: 22, color: color),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.totals,
    required this.currencies,
    required this.selectedCurrency,
    required this.strings,
    required this.onSelectCurrency,
  });

  final CurrencyTotals totals;
  final List<String> currencies;
  final String selectedCurrency;
  final AppStrings strings;
  final ValueChanged<String> onSelectCurrency;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final net = totals.netBalance;
    final netColor = net > 0.005
        ? AppColors.receivable
        : (net < -0.005 ? AppColors.debt : scheme.onSurface);
    final netPrefix = net > 0.005 ? '+' : '';

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  strings.netBalance,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
                const Spacer(),
                if (currencies.length > 1)
                  Wrap(
                    spacing: 6,
                    children: currencies.map((code) {
                      final isSelected = code == selectedCurrency;
                      return ChoiceChip(
                        label: Text(code),
                        selected: isSelected,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => onSelectCurrency(code),
                      );
                    }).toList(),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      selectedCurrency,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$netPrefix${strings.formatMoney(net, selectedCurrency)}',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: netColor,
                  ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SummaryMetricTile(
                    icon: Icons.arrow_downward_rounded,
                    color: AppColors.receivable,
                    label: strings.totalReceivable,
                    value: strings.formatMoney(
                      totals.lentRemaining,
                      selectedCurrency,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryMetricTile(
                    icon: Icons.arrow_upward_rounded,
                    color: AppColors.debt,
                    label: strings.totalDebt,
                    value: strings.formatMoney(
                      totals.borrowedRemaining,
                      selectedCurrency,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricTile extends StatelessWidget {
  const _SummaryMetricTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.overview,
    required this.strings,
    required this.onTap,
  });

  final PersonOverview overview;
  final AppStrings strings;
  final VoidCallback onTap;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final totals = overview.totalsByCurrency.values.toList();
    final activeTotals =
        totals.where((t) => t.netBalance.abs() > 0.005).toList();

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: Text(
                  _initials(overview.person.name),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            overview.person.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (overview.hasAnyOverdue)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.debt.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              strings.overdue,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppColors.debt,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      overview.isAllSettled
                          ? strings.settled
                          : '${overview.activeDebtsCount} ${strings.activeRecords}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (activeTotals.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        strings.settled,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    )
                  else
                    ...activeTotals.take(2).map((t) {
                      final isReceivable = t.netBalance > 0;
                      final color =
                          isReceivable ? AppColors.receivable : AppColors.debt;
                      final sign = isReceivable ? '+' : '-';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '$sign${strings.formatMoney(t.netBalance.abs(), t.currency)}',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      );
                    }),
                ],
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPeopleView extends StatelessWidget {
  const _EmptyPeopleView({
    required this.hasAnyPeople,
    required this.strings,
  });

  final bool hasAnyPeople;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hasAnyPeople
                  ? Icons.search_off_rounded
                  : Icons.account_balance_wallet_outlined,
              size: 64,
              color: scheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              hasAnyPeople ? strings.noSearchResults : strings.noPeopleTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            if (!hasAnyPeople) ...[
              const SizedBox(height: 8),
              Text(
                strings.noPeopleSubtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
