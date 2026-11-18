import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';
import '../utils/date_formats.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../models/transaction_category.dart';
import '../theme/app_theme.dart';
import '../utils/thousands_separator_formatter.dart';

class AddTransactionScreen extends StatefulWidget {
  final Transaction? existing;
  final bool? initialIsIncome;
  final double? currentBalance;

  const AddTransactionScreen({
    super.key,
    this.existing,
    this.initialIsIncome,
    this.currentBalance,
  });

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final NumberFormat _currency =
      appCurrency();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late bool _isIncome;
  late DateTime _date;
  late String _category;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null
          ? ThousandsSeparatorFormatter.format(existing.amount.toStringAsFixed(0))
          : '',
    );
    _noteController = TextEditingController(text: existing?.note ?? '');
    _isIncome = existing?.isIncome ?? widget.initialIsIncome ?? false;
    _date = existing?.date ?? DateTime.now();
    _category = existing != null
        ? (existing.isIncome
            ? existing.category
            : expenseGroupOf(existing.category))
        : _categoriesFor(_isIncome).first.name;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  List<TransactionCategory> _categoriesFor(bool income) =>
      income ? incomeCategories : expenseCategories;

  void _setType(bool income) {
    if (_isIncome == income) return;
    setState(() {
      _isIncome = income;
      _category = _categoriesFor(income).first.name;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final note = _noteController.text.trim();
    final tx = Transaction(
      id: widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      amount: double.parse(_amountController.text.replaceAll('.', '')),
      isIncome: _isIncome,
      date: _date,
      note: note.isEmpty ? null : note,
      category: _category,
    );
    Navigator.of(context).pop(tx);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final title = isEdit
        ? (_isIncome ? 'Ubah Pemasukan' : 'Ubah Pengeluaran')
        : (_isIncome ? 'Catat Pemasukan' : 'Catat Pengeluaran');

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: TText(title)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _TypeToggle(isIncome: _isIncome, onChanged: _setType),
                const SizedBox(height: 16),
                _AmountCard(
                  controller: _amountController,
                  isIncome: _isIncome,
                  balance: widget.currentBalance,
                  currency: _currency,
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TText(
                        _isIncome ? 'Sumber Pemasukan' : 'Kelompok Pengeluaran',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TText(
                        _isIncome
                            ? 'Uang masuk akan menambah sisa saldo.'
                            : 'Pengeluaran akan mengurangi sisa saldo bulan ini.',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _categoriesFor(_isIncome)
                            .map(
                              (category) => _CategoryChoice(
                                category: category,
                                selected: _category == category.name,
                                onTap: () =>
                                    setState(() => _category = category.name),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('title_field'),
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: t('Judul catatan'),
                    hintText: t('Contoh: Makan siang'),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Judul wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                _DateTile(
                  label: fullDate(_date),
                  onTap: _pickDate,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _noteController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: t('Catatan (opsional)'),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('save_transaction_button'),
                  onPressed: _save,
                  icon: const Icon(Icons.check_rounded),
                  label: TText(isEdit ? 'Simpan Perubahan' : 'Simpan Catatan'),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeToggle extends StatelessWidget {
  final bool isIncome;
  final ValueChanged<bool> onChanged;

  const _TypeToggle({required this.isIncome, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFECE4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _segment(
            buttonKey: const Key('expense_type_button'),
            label: 'Uang Keluar',
            icon: Icons.north_east_rounded,
            color: AppColors.expense,
            selected: !isIncome,
            onTap: () => onChanged(false),
          ),
          _segment(
            buttonKey: const Key('income_type_button'),
            label: 'Uang Masuk',
            icon: Icons.south_west_rounded,
            color: AppColors.income,
            selected: isIncome,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }

  Widget _segment({
    required Key buttonKey,
    required String label,
    required IconData icon,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        key: buttonKey,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected ? color : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              TText(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? color : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  final TextEditingController controller;
  final bool isIncome;
  final double? balance;
  final NumberFormat currency;
  final VoidCallback onChanged;

  const _AmountCard({
    required this.controller,
    required this.isIncome,
    required this.balance,
    required this.currency,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final amount =
        double.tryParse(controller.text.replaceAll('.', '')) ?? 0;
    final preview = balance == null
        ? null
        : balance! + (isIncome ? amount : -amount);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TText(
            isIncome ? 'Jumlah uang masuk' : 'Jumlah pengeluaran',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              TText(
                'Rp',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  key: const Key('amount_field'),
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [ThousandsSeparatorFormatter()],
                  onChanged: (_) => onChanged(),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0',
                    filled: false,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Nominal wajib diisi';
                    }
                    final parsed = double.tryParse(value.replaceAll('.', ''));
                    if (parsed == null || parsed <= 0) {
                      return 'Nominal tidak valid';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          if (preview != null && amount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: preview < 0
                    ? const Color(0xFFFCEAE4)
                    : AppColors.primaryTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    preview < 0
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 15,
                    color: preview < 0 ? AppColors.expense : AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TText(
                      preview < 0
                          ? 'Melebihi saldo: ${currency.format(preview)}'
                          : 'Sisa saldo jadi ${currency.format(preview)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: preview < 0
                            ? AppColors.expense
                            : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  final TransactionCategory category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? category.color.withValues(alpha: 0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: selected ? category.color : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              category.icon,
              size: 16,
              color: selected ? category.color : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            TText(
              category.name,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? category.color : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _DateTile({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryTint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TText(
                      'Tanggal',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    TText(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
