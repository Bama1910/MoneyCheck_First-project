import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';
import '../models/pocket.dart';
import '../theme/app_theme.dart';
import '../utils/thousands_separator_formatter.dart';

/// Hasil dari sheet pindah saldo.
class TransferResult {
  final Pocket pocket;
  final double amount;

  /// true = Sisa Saldo -> pocket, false = pocket -> Sisa Saldo.
  final bool toPocket;

  const TransferResult({
    required this.pocket,
    required this.amount,
    required this.toPocket,
  });
}

/// Bottom-sheet untuk memindahkan saldo ke/dari tabungan secara real-time.
class TransferSheet extends StatefulWidget {
  final double balance;
  final List<Pocket> pockets;
  final NumberFormat currency;

  const TransferSheet({
    super.key,
    required this.balance,
    required this.pockets,
    required this.currency,
  });

  @override
  State<TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<TransferSheet> {
  late final TextEditingController _amountController;
  late String _selectedId;
  bool _toPocket = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _selectedId = widget.pockets.first.id;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Pocket get _selected => widget.pockets.firstWhere(
    (p) => p.id == _selectedId,
    orElse: () => widget.pockets.first,
  );

  double get _amount =>
      double.tryParse(_amountController.text.replaceAll('.', '')) ?? 0;

  /// Sisa saldo yang akan terlihat saat nominal diketik (real-time).
  double get _previewBalance =>
      _toPocket ? widget.balance - _amount : widget.balance + _amount;

  double get _previewPocket =>
      _toPocket ? _selected.balance + _amount : _selected.balance - _amount;

  String? get _validation {
    if (_amount <= 0) return 'Nominal wajib diisi';
    if (_toPocket && _amount > widget.balance) {
      return 'Melebihi sisa saldo';
    }
    if (!_toPocket && _amount > _selected.balance) {
      return 'Melebihi saldo ${_selected.name}';
    }
    return null;
  }

  void _submit() {
    final error = _validation;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(
      TransferResult(
        pocket: _selected,
        amount: _amount,
        toPocket: _toPocket,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final error = _error ?? _validation;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            key: const Key('transfer_sheet'),
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            gradient: AppColors.gradient,
                            borderRadius: BorderRadius.all(Radius.circular(14)),
                          ),
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TText(
                            t('Pindahkan Saldo'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                          color: AppColors.textSecondary,
                          tooltip: t('Tutup'),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Arah pemindahan.
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _DirectionButton(
                              label: 'Ke Tabungan',
                              selected: _toPocket,
                              onTap: () =>
                                  setState(() => _toPocket = true),
                            ),
                          ),
                          Expanded(
                            child: _DirectionButton(
                              label: 'Ke Saldo',
                              selected: !_toPocket,
                              onTap: () =>
                                  setState(() => _toPocket = false),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Pilihan pocket.
                    TText(
                      'Tabungan Tujuan',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 62,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        itemCount: widget.pockets.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final pocket = widget.pockets[index];
                          final selected = pocket.id == _selectedId;
                          return GestureDetector(
                            onTap: () => setState(() {
                              _selectedId = pocket.id;
                              _error = null;
                            }),
                            child: AnimatedContainer(
                              duration: microDuration,
                              curve: microCurve,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? pocket.color.withValues(alpha: 0.12)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? pocket.color
                                      : AppColors.border,
                                  width: selected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    pocket.icon,
                                    size: 18,
                                    color: pocket.color,
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      TText(
                                        pocket.name,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      TText(
                                        widget.currency.format(pocket.balance),
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Input nominal.
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                      decoration: BoxDecoration(
                        color: AppColors.bg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TText(
                            t('Nominal'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              TText(
                                'Rp',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  key: const Key('transfer_amount_field'),
                                  controller: _amountController,
                                  autofocus: true,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: const [
                                    ThousandsSeparatorFormatter(),
                                  ],
                                  onChanged: (_) => setState(() => _error = null),
                                  style: const TextStyle(
                                    fontSize: 26,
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
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Pratinjau real-time.
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _PreviewRow(
                            label: 'Sisa Saldo',
                            value: widget.currency.format(_previewBalance),
                            highlight: true,
                          ),
                          const SizedBox(height: 8),
                          _PreviewRow(
                            label: _selected.name,
                            value: widget.currency.format(_previewPocket),
                          ),
                        ],
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 8),
                      TText(
                        error,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.expense,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('confirm_transfer_button'),
                        onPressed: _submit,
                        child: TText(
                          _toPocket ? 'Pindahkan ke Tabungan' : 'Tarik ke Saldo',
                        ),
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

class _DirectionButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DirectionButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: microDuration,
      curve: microCurve,
      decoration: BoxDecoration(
        color: selected ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(11),
        boxShadow: selected
            ? const [
                BoxShadow(
                  color: Color(0x12102743),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: TText(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _PreviewRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TText(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const Spacer(),
        TText(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: highlight ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
