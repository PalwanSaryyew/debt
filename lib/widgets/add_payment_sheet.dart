import 'package:material_ui/material_ui.dart';

import '../models/debt_models.dart';
import '../state/app_state_scope.dart';

Future<bool?> showAddPaymentSheet(
  BuildContext context, {
  required DebtWithPayments debtWithPayments,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _AddPaymentSheet(item: debtWithPayments),
  );
}

class _AddPaymentSheet extends StatefulWidget {
  const _AddPaymentSheet({required this.item});

  final DebtWithPayments item;

  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}

class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _paidAt = DateTime.now();
  bool _saving = false;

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

  void _fillFraction(double fraction) {
    final value = widget.item.remainingAmount * fraction;
    final formatted = (value - value.roundToDouble()).abs() < 0.005
        ? value.round().toString()
        : value.toStringAsFixed(2);
    _amountController.text = formatted;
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
      await state.addPayment(
        debtId: widget.item.debt.id,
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final currency = widget.item.debt.currency;
    final remaining = widget.item.remainingAmount;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: SingleChildScrollView(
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
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                strings.partialPayment,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                          strings.formatMoney(remaining, currency),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          strings.paid,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.formatMoney(widget.item.paidAmount, currency),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Quick fill chips
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('25%'),
                    onPressed: () => _fillFraction(0.25),
                  ),
                  ActionChip(
                    label: const Text('50%'),
                    onPressed: () => _fillFraction(0.5),
                  ),
                  ActionChip(
                    label: Text(strings.fullAmount),
                    onPressed: () => _fillFraction(1.0),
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
                decoration: InputDecoration(
                  labelText: strings.paymentAmount,
                  suffixText: currency,
                  prefixIcon: const Icon(Icons.attach_money_rounded),
                ),
                validator: (value) {
                  final parsed = _parseAmount(value ?? '');
                  if (parsed == null || parsed <= 0) {
                    return strings.invalidAmount;
                  }
                  if (parsed > remaining + 0.005) {
                    return strings.exceedsRemaining;
                  }
                  return null;
                },
              ),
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
              const SizedBox(height: 20),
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
                      onPressed: _saving ? null : _submit,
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
