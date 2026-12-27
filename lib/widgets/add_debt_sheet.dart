import 'package:material_ui/material_ui.dart';

import '../models/debt_models.dart';
import '../state/app_state_scope.dart';

Future<bool?> showAddDebtSheet(
  BuildContext context, {
  String? fixedPersonId,
  DebtRecord? existingDebt,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _AddDebtSheet(
      fixedPersonId: fixedPersonId,
      existingDebt: existingDebt,
    ),
  );
}

class _AddDebtSheet extends StatefulWidget {
  const _AddDebtSheet({
    this.fixedPersonId,
    this.existingDebt,
  });

  final String? fixedPersonId;
  final DebtRecord? existingDebt;

  @override
  State<_AddDebtSheet> createState() => _AddDebtSheetState();
}

class _AddDebtSheetState extends State<_AddDebtSheet> {
  static const String _newPersonSentinel = '__new_person__';

  final _formKey = GlobalKey<FormState>();
  final _newPersonNameController = TextEditingController();
  final _newPersonPhoneController = TextEditingController();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  String? _selectedPersonId;
  late DebtType _type;
  late String _currency;
  DateTime? _dueDate;
  bool _initializedFromState = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingDebt;
    _type = existing?.type ?? DebtType.lent;
    _currency = existing?.currency ?? 'TMT';
    _dueDate = existing?.dueDate;
    _amountController = TextEditingController(
      text: existing != null ? _formatNumberInput(existing.amount) : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initializedFromState) return;
    _initializedFromState = true;

    final state = AppStateScope.of(context);
    if (widget.existingDebt == null) {
      _currency = state.defaultCurrency;
    }
    if (widget.fixedPersonId != null) {
      _selectedPersonId = widget.fixedPersonId;
    } else if (widget.existingDebt != null) {
      _selectedPersonId = widget.existingDebt!.personId;
    } else if (state.people.isNotEmpty) {
      _selectedPersonId = state.people.first.person.id;
    } else {
      _selectedPersonId = _newPersonSentinel;
    }
  }

  String _formatNumberInput(double value) {
    if ((value - value.roundToDouble()).abs() < 0.005) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _newPersonNameController.dispose();
    _newPersonPhoneController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  double? _parseAmount(String raw) {
    final normalized = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);

    final state = AppStateScope.of(context);
    try {
      String personId;
      if (_selectedPersonId == _newPersonSentinel) {
        final created = await state.addPerson(
          name: _newPersonNameController.text,
          phone: _newPersonPhoneController.text,
        );
        personId = created.id;
      } else {
        personId = _selectedPersonId!;
      }

      final amount = _parseAmount(_amountController.text)!;
      if (widget.existingDebt == null) {
        await state.addDebt(
          personId: personId,
          type: _type,
          amount: amount,
          currency: _currency,
          note: _noteController.text,
          dueDate: _dueDate,
        );
      } else {
        final updated = widget.existingDebt!.copyWith(
          personId: personId,
          type: _type,
          amount: amount,
          currency: _currency,
          note: _noteController.text,
          clearNote: _noteController.text.trim().isEmpty,
          dueDate: _dueDate,
          clearDueDate: _dueDate == null,
        );
        await state.updateDebt(updated);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isCreatingNewPerson = _selectedPersonId == _newPersonSentinel;
    final showPersonPicker = widget.fixedPersonId == null;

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
                widget.existingDebt == null
                    ? strings.addRecord
                    : strings.editRecord,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 16),
              // Debt type toggle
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
                selected: {_type},
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return (_type == DebtType.lent
                              ? AppColors.receivable
                              : AppColors.debt)
                          .withValues(alpha: 0.16);
                    }
                    return null;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return _type == DebtType.lent
                          ? AppColors.receivable
                          : AppColors.debt;
                    }
                    return null;
                  }),
                ),
                onSelectionChanged: (values) {
                  setState(() => _type = values.first);
                },
              ),
              const SizedBox(height: 6),
              Text(
                _type == DebtType.lent
                    ? strings.lentLabel
                    : strings.borrowedLabel,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _type == DebtType.lent
                          ? AppColors.receivable
                          : AppColors.debt,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 16),

              // Person selector (unless fixed to a person's detail page)
              if (showPersonPicker) ...[
                if (state.people.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _selectedPersonId,
                    decoration: InputDecoration(
                      labelText: strings.selectPerson,
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    items: [
                      ...state.people.map(
                        (overview) => DropdownMenuItem<String>(
                          value: overview.person.id,
                          child: Text(overview.person.name),
                        ),
                      ),
                      DropdownMenuItem<String>(
                        value: _newPersonSentinel,
                        child: Text(
                          strings.newPersonOption,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _selectedPersonId = value);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                if (isCreatingNewPerson) ...[
                  TextFormField(
                    controller: _newPersonNameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: strings.personName,
                      hintText: strings.personNameHint,
                      prefixIcon: const Icon(Icons.person_add_alt_1_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return strings.requiredField;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _newPersonPhoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: strings.phoneOptional,
                      prefixIcon: const Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],

              // Amount + Currency row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: strings.amount,
                        prefixIcon: const Icon(Icons.payments_outlined),
                      ),
                      validator: (value) {
                        final parsed = _parseAmount(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return strings.invalidAmount;
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      initialValue: _currency,
                      decoration: InputDecoration(
                        labelText: strings.currency,
                      ),
                      items: supportedCurrencies
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c.code,
                              child: Text(c.code),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _currency = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Due date picker
              InkWell(
                onTap: _pickDueDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: strings.dueDateOptional,
                    prefixIcon: const Icon(Icons.calendar_today_outlined),
                    suffixIcon: _dueDate != null
                        ? IconButton(
                            tooltip: strings.clearDate,
                            icon: const Icon(Icons.clear),
                            onPressed: () => setState(() => _dueDate = null),
                          )
                        : null,
                  ),
                  child: Text(
                    _dueDate != null ? strings.formatDate(_dueDate!) : '-',
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Note
              TextFormField(
                controller: _noteController,
                maxLines: 2,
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
                    child: FilledButton(
                      onPressed: _saving ? null : _submit,
                      child: Text(strings.save),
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
