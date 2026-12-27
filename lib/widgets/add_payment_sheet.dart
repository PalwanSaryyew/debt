import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/debt_models.dart';
import '../state/app_state_scope.dart';

Future<bool?> showAddPaymentSheet(
  BuildContext context, {
  required PersonOverview personOverview,
  DebtType? initialType,
  String? initialCurrency,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _AddPaymentSheet(
      personOverview: personOverview,
      initialType: initialType,
      initialCurrency: initialCurrency,
    ),
  );
}

class _AddPaymentSheet extends StatefulWidget {
  const _AddPaymentSheet({
    required this.personOverview,
    this.initialType,
    this.initialCurrency,
  });

  final PersonOverview personOverview;
  final DebtType? initialType;
  final String? initialCurrency;

  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late DebtType _selectedType;
  late String _selectedCurrency;
  DateTime _paidAt = DateTime.now();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final openTypes = widget.personOverview.openDebtTypes;
    if (widget.initialType != null && openTypes.contains(widget.initialType)) {
      _selectedType = widget.initialType!;
    } else if (openTypes.isNotEmpty) {
      _selectedType = openTypes.first;
    } else {
      _selectedType = DebtType.lent;
    }

    final openCurrencies = widget.personOverview.openCurrenciesFor(_selectedType);
    if (widget.initialCurrency != null &&
        openCurrencies.contains(widget.initialCurrency)) {
      _selectedCurrency = widget.initialCurrency!;
    } else if (openCurrencies.isNotEmpty) {
      _selectedCurrency = openCurrencies.first;
    } else {
      _selectedCurrency = 'TMT';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double? _parseAmount(String raw) {
    final normalized = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  void _fillFraction(double fraction, double totalRemaining) {
    final value = totalRemaining * fraction;
    final formatted = (value - value.roundToDouble()).abs() < 0.005
        ? value.round().toString()
        : value.toStringAsFixed(2);
    setState(() {
      _amountController.text = formatted;
    });
  }

  void _onTypeChanged(DebtType newType) {
    if (_selectedType == newType) return;
    final currencies = widget.personOverview.openCurrenciesFor(newType);
    setState(() {
      _selectedType = newType;
      if (currencies.isNotEmpty && !currencies.contains(_selectedCurrency)) {
        _selectedCurrency = currencies.first;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _paidAt = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final state = AppStateScope.of(context);
    try {
      final amount = _parseAmount(_amountController.text)!;
      await state.addPersonPayment(
        personId: widget.personOverview.person.id,
        type: _selectedType,
        currency: _selectedCurrency,
        amount: amount,
        paidAt: _paidAt,
        note: _noteController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStateScope.of(context).strings;
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final openTypes = widget.personOverview.openDebtTypes;
    final openCurrencies =
        widget.personOverview.openCurrenciesFor(_selectedType);
    final openDebts = widget.personOverview.openDebtsFor(
      type: _selectedType,
      currency: _selectedCurrency,
    );
    final totalRemaining = widget.personOverview.totalRemainingFor(
      type: _selectedType,
      currency: _selectedCurrency,
    );
    final isLent = _selectedType == DebtType.lent;
    final accentColor = isLent ? AppColors.receivable : AppColors.debt;

    final parsedAmount = _parseAmount(_amountController.text);
    final previewAllocations = (parsedAmount != null &&
            parsedAmount > 0.005 &&
            parsedAmount <= totalRemaining + 0.005)
        ? widget.personOverview.planPaymentAllocation(
            type: _selectedType,
            currency: _selectedCurrency,
            amount: parsedAmount,
          )
        : const <DebtPaymentAllocation>[];

    final maxSheetHeight = MediaQuery.of(context).size.height * 0.9;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                strings.addPayment,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.personOverview.person.name,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Debt type selector if the person has both open receivables and debts
                      if (openTypes.length > 1) ...[
                        SegmentedButton<DebtType>(
                          segments: [
                            ButtonSegment<DebtType>(
                              value: DebtType.lent,
                              label: Text(
                                strings.lentShort,
                                overflow: TextOverflow.ellipsis,
                              ),
                              icon: const Icon(Icons.arrow_downward_rounded),
                            ),
                            ButtonSegment<DebtType>(
                              value: DebtType.borrowed,
                              label: Text(
                                strings.borrowedShort,
                                overflow: TextOverflow.ellipsis,
                              ),
                              icon: const Icon(Icons.arrow_upward_rounded),
                            ),
                          ],
                          selected: {_selectedType},
                          style: ButtonStyle(
                            backgroundColor:
                                WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) {
                                return accentColor.withValues(alpha: 0.16);
                              }
                              return null;
                            }),
                            foregroundColor:
                                WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) {
                                return accentColor;
                              }
                              return null;
                            }),
                          ),
                          onSelectionChanged: (values) =>
                              _onTypeChanged(values.first),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Currency selector if the person has open records in multiple currencies
                      if (openCurrencies.length > 1) ...[
                        Wrap(
                          spacing: 8,
                          children: openCurrencies.map((code) {
                            return ChoiceChip(
                              label: Text(code),
                              selected: code == _selectedCurrency,
                              onSelected: (_) {
                                setState(() => _selectedCurrency = code);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Person remaining summary
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.remaining,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  strings.formatMoney(
                                    totalRemaining,
                                    _selectedCurrency,
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: accentColor,
                                      ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    isLent
                                        ? strings.lentShort
                                        : strings.borrowedShort,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: accentColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${openDebts.length} ${strings.activeRecords}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.paymentForPersonHint,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 10),

                      // Quick fill chips
                      Wrap(
                        spacing: 8,
                        children: [
                          ActionChip(
                            label: const Text('25%'),
                            onPressed: () => _fillFraction(0.25, totalRemaining),
                          ),
                          ActionChip(
                            label: const Text('50%'),
                            onPressed: () => _fillFraction(0.5, totalRemaining),
                          ),
                          ActionChip(
                            label: Text(strings.fullAmount),
                            onPressed: () => _fillFraction(1.0, totalRemaining),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _amountController,
                        autofocus: true,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: strings.paymentAmount,
                          suffixText: _selectedCurrency,
                          prefixIcon: const Icon(Icons.attach_money_rounded),
                        ),
                        validator: (value) {
                          final parsed = _parseAmount(value ?? '');
                          if (parsed == null || parsed <= 0) {
                            return strings.invalidAmount;
                          }
                          if (parsed > totalRemaining + 0.005) {
                            return strings.exceedsRemaining;
                          }
                          return null;
                        },
                      ),

                      // Live FIFO allocation preview
                      if (previewAllocations.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _AllocationPreviewCard(
                          allocations: previewAllocations,
                          currency: _selectedCurrency,
                          strings: strings,
                        ),
                      ],

                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: strings.paymentDate,
                            prefixIcon: const Icon(Icons.event_outlined),
                          ),
                          child: Text(strings.formatDate(_paidAt)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _noteController,
                        decoration: InputDecoration(
                          labelText: strings.noteOptional,
                          prefixIcon: const Icon(Icons.notes_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: Text(strings.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: _saving || totalRemaining <= 0.005
                          ? null
                          : _submit,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(strings.save),
                    ),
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

class _AllocationPreviewCard extends StatelessWidget {
  const _AllocationPreviewCard({
    required this.allocations,
    required this.currency,
    required this.strings,
  });

  final List<DebtPaymentAllocation> allocations;
  final String currency;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.splitscreen_rounded,
                size: 16,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                strings.paymentDistribution,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...List.generate(allocations.length, (index) {
            final alloc = allocations[index];
            final debt = alloc.item.debt;
            final label = (debt.note != null && debt.note!.trim().isNotEmpty)
                ? debt.note!.trim()
                : '#${index + 1} • ${strings.formatDate(debt.createdAt)}';
            final statusText = alloc.willSettle
                ? strings.willSettle
                : '${strings.remaining}: ${strings.formatMoney(alloc.remainingAfter, currency)}';
            final statusColor =
                alloc.willSettle ? AppColors.receivable : AppColors.warning;

            return Padding(
              padding: EdgeInsets.only(
                bottom: index == allocations.length - 1 ? 0 : 8,
              ),
              child: Row(
                children: [
                  Icon(
                    alloc.willSettle
                        ? Icons.check_circle_rounded
                        : Icons.timelapse_rounded,
                    size: 18,
                    color: statusColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        Row(
                          children: [
                            Text(
                              strings.formatMoney(
                                alloc.item.remainingAmount,
                                currency,
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: statusColor,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                statusText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: statusColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    strings.formatMoney(alloc.allocatedAmount, currency),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
