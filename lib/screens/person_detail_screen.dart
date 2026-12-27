import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../models/debt_models.dart';
import '../state/app_state_scope.dart';
import '../widgets/add_debt_sheet.dart';
import '../widgets/add_payment_sheet.dart';
import '../widgets/person_form_sheet.dart';

class PersonDetailScreen extends StatelessWidget {
  const PersonDetailScreen({
    super.key,
    required this.personId,
  });

  final String personId;

  Future<void> _confirmDeletePerson(
    BuildContext context,
    Person person,
  ) async {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deletePerson),
        content: Text(strings.deletePersonConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.debt),
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await state.deletePerson(person.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _confirmDeleteDebt(
    BuildContext context,
    DebtRecord debt,
  ) async {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deleteRecord),
        content: Text(strings.deleteRecordConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.debt),
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.deleteDebt(debt.id);
    }
  }

  void _showPaymentHistorySheet(
    BuildContext context,
    DebtWithPayments item,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return _PaymentHistorySheet(debtId: item.debt.id, personId: personId);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final overview = state.findPersonById(personId);

    if (overview == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(strings.noRecordsForPerson)),
      );
    }

    final person = overview.person;
    final totalsList = overview.totalsByCurrency.values.toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(person.name),
        actions: [
          IconButton(
            tooltip: strings.editPerson,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showPersonFormSheet(context, existing: person),
          ),
          IconButton(
            tooltip: strings.deletePerson,
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDeletePerson(context, person),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Person profile & currency balances header
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (person.phone != null && person.phone!.isNotEmpty)
                    InkWell(
                      onTap: () async {
                        await Clipboard.setData(
                          ClipboardData(text: person.phone!),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.phoneCopied)),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.phone_outlined, size: 18),
                            const SizedBox(width: 8),
                            Text(
                              person.phone!,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.copy_rounded, size: 14),
                          ],
                        ),
                      ),
                    ),
                  if (person.note != null && person.note!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notes_outlined, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            person.note!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if ((person.phone != null && person.phone!.isNotEmpty) ||
                      (person.note != null && person.note!.isNotEmpty))
                    const Divider(height: 22),
                  if (totalsList.isEmpty)
                    Text(
                      strings.noRecordsForPerson,
                      style: Theme.of(context).textTheme.bodyMedium,
                    )
                  else
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: totalsList.map((t) {
                        final net = t.netBalance;
                        final color = net > 0.005
                            ? AppColors.receivable
                            : (net < -0.005
                                ? AppColors.debt
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant);
                        final sign = net > 0.005 ? '+' : '';
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.netBalance,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: color),
                              ),
                              Text(
                                '$sign${strings.formatMoney(net, t.currency)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: color,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (overview.debts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  strings.noRecordsForPerson,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            )
          else
            ...overview.debts.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _DebtItemCard(
                  item: item,
                  strings: strings,
                  onAddPayment: () async {
                    final added = await showAddPaymentSheet(
                      context,
                      debtWithPayments: item,
                    );
                    if (added == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.paymentAdded)),
                      );
                    }
                  },
                  onViewHistory: () => _showPaymentHistorySheet(context, item),
                  onMarkFullyPaid: () async {
                    await state.markDebtFullyPaid(item);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.paymentAdded)),
                      );
                    }
                  },
                  onEdit: () => showAddDebtSheet(
                    context,
                    fixedPersonId: person.id,
                    existingDebt: item.debt,
                  ),
                  onDelete: () => _confirmDeleteDebt(context, item.debt),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final saved = await showAddDebtSheet(
            context,
            fixedPersonId: person.id,
          );
          if (saved == true && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(strings.recordSaved)),
            );
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: Text(strings.addRecord),
      ),
    );
  }
}

class _DebtItemCard extends StatelessWidget {
  const _DebtItemCard({
    required this.item,
    required this.strings,
    required this.onAddPayment,
    required this.onViewHistory,
    required this.onMarkFullyPaid,
    required this.onEdit,
    required this.onDelete,
  });

  final DebtWithPayments item;
  final AppStrings strings;
  final VoidCallback onAddPayment;
  final VoidCallback onViewHistory;
  final VoidCallback onMarkFullyPaid;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final debt = item.debt;
    final scheme = Theme.of(context).colorScheme;
    final isLent = debt.type == DebtType.lent;
    final accentColor = isLent ? AppColors.receivable : AppColors.debt;
    final percent = (item.progress * 100).round();

    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: item.isOverdue
              ? AppColors.debt.withValues(alpha: 0.6)
              : scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: InkWell(
        onTap: onViewHistory,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLent
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          size: 14,
                          color: accentColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isLent ? strings.lentShort : strings.borrowedShort,
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (item.isSettled)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.receivable.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        strings.settled,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.receivable,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    )
                  else if (item.isOverdue)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.debt.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        strings.overdue,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.debt,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    onSelected: (action) {
                      switch (action) {
                        case 'history':
                          onViewHistory();
                        case 'full':
                          onMarkFullyPaid();
                        case 'edit':
                          onEdit();
                        case 'delete':
                          onDelete();
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'history',
                        child: Text(strings.paymentHistory),
                      ),
                      if (!item.isSettled)
                        PopupMenuItem(
                          value: 'full',
                          child: Text(strings.markFullyPaid),
                        ),
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(strings.edit),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          strings.delete,
                          style: const TextStyle(color: AppColors.debt),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.remaining,
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                        ),
                        Text(
                          strings.formatMoney(
                            item.remainingAmount,
                            debt.currency,
                          ),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: item.isSettled
                                        ? scheme.onSurfaceVariant
                                        : accentColor,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${strings.total}: ${strings.formatMoney(debt.amount, debt.currency)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      Text(
                        '${strings.paid}: ${strings.formatMoney(item.paidAmount, debt.currency)} ($percent%)',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: item.progress,
                  minHeight: 7,
                  backgroundColor: scheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              ),
              if (debt.note != null && debt.note!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  debt.note!,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${strings.createdOn}: ${strings.formatDate(debt.createdAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  if (debt.dueDate != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      '${strings.dueOn}: ${strings.formatDate(debt.dueDate!)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: item.isOverdue
                                ? AppColors.debt
                                : scheme.onSurfaceVariant,
                            fontWeight: item.isOverdue
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: onViewHistory,
                    icon: const Icon(Icons.history_rounded, size: 18),
                    label: Text(
                      '${strings.paymentHistory} (${item.payments.length})',
                    ),
                  ),
                  const Spacer(),
                  if (!item.isSettled)
                    FilledButton.tonalIcon(
                      onPressed: onAddPayment,
                      icon: const Icon(Icons.payments_outlined, size: 18),
                      label: Text(strings.addPayment),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentHistorySheet extends StatelessWidget {
  const _PaymentHistorySheet({
    required this.debtId,
    required this.personId,
  });

  final String debtId;
  final String personId;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final person = state.findPersonById(personId);
    DebtWithPayments? item;
    if (person != null) {
      for (final d in person.debts) {
        if (d.debt.id == debtId) {
          item = d;
          break;
        }
      }
    }

    if (item == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(strings.noPaymentsYet),
      );
    }

    final currentItem = item;
    final currency = currentItem.debt.currency;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.paymentHistory,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (!currentItem.isSettled)
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final added = await showAddPaymentSheet(
                      context,
                      debtWithPayments: currentItem,
                    );
                    if (added == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.paymentAdded)),
                      );
                    }
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(strings.addPayment),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${strings.paid}: ${strings.formatMoney(currentItem.paidAmount, currency)} / ${strings.formatMoney(currentItem.debt.amount, currency)}  •  ${strings.remaining}: ${strings.formatMoney(currentItem.remainingAmount, currency)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 12),
          if (currentItem.payments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  strings.noPaymentsYet,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 340),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: currentItem.payments.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final payment = currentItem.payments[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.receivable.withValues(alpha: 0.14),
                      foregroundColor: AppColors.receivable,
                      child: const Icon(Icons.check_rounded, size: 20),
                    ),
                    title: Text(
                      strings.formatMoney(payment.amount, currency),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      payment.note != null && payment.note!.isNotEmpty
                          ? '${strings.formatDate(payment.paidAt)} • ${payment.note}'
                          : strings.formatDate(payment.paidAt),
                    ),
                    trailing: IconButton(
                      tooltip: strings.delete,
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            content: Text(strings.deletePaymentConfirm),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(strings.cancel),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.debt,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(strings.delete),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await state.deletePayment(payment.id);
                        }
                      },
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
