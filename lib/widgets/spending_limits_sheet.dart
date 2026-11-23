import 'package:flutter/material.dart';
import '../l10n/translated_text.dart';

import '../models/spending_limits.dart';
import '../theme/app_theme.dart';
import '../utils/thousands_separator_formatter.dart';

/// Bottom sheet untuk mengatur batas pengeluaran mingguan dan bulanan.
///
/// Batas dipakai untuk menampilkan peringatan ketika total pengeluaran sudah
/// mendekati (80%) atau melewati batas. Kosongkan salah satu kolom untuk
/// menonaktifkan pengingat pada periode tersebut.
class SpendingLimitsSheet extends StatefulWidget {
  final SpendingLimits limits;

  const SpendingLimitsSheet({super.key, required this.limits});

  @override
  State<SpendingLimitsSheet> createState() => _SpendingLimitsSheetState();
}

class _SpendingLimitsSheetState extends State<SpendingLimitsSheet> {
  late final TextEditingController _weekly = TextEditingController(
    text: _formatted(widget.limits.weekly),
  );
  late final TextEditingController _monthly = TextEditingController(
    text: _formatted(widget.limits.monthly),
  );

  static String _formatted(double value) {
    if (value <= 0) return '';
    return ThousandsSeparatorFormatter.format(value.toStringAsFixed(0));
  }

  static double _parse(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) return 0;
    return double.tryParse(text.replaceAll('.', '')) ?? 0;
  }

  @override
  void dispose() {
    _weekly.dispose();
    _monthly.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(
      SpendingLimits(weekly: _parse(_weekly), monthly: _parse(_monthly)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            key: const Key('spending_limits_sheet'),
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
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
                    SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.accentTint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.notifications_active_outlined,
                            color: Color(0xFFB07D1A),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TText(
                                'Batas Pengeluaran',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 2),
                              TText(
                                'Pengingat mingguan & bulanan',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    _LimitField(
                      fieldKey: const Key('weekly_limit_field'),
                      label: 'Batas mingguan',
                      hint: 'Contoh: 500.000',
                      controller: _weekly,
                    ),
                    SizedBox(height: 12),
                    _LimitField(
                      fieldKey: const Key('monthly_limit_field'),
                      label: 'Batas bulanan',
                      hint: 'Contoh: 3.000.000',
                      controller: _monthly,
                    ),
                    SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.accentTint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 18,
                            color: Color(0xFFB07D1A),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: TText(
                              'Pengingat hanya menghitung belanja kategori '
                              'Makan. Peringatan muncul saat mencapai 80% '
                              'dari batas, dan batas dipakai ulang otomatis '
                              'setiap minggu/bulan. Kosongkan kolom untuk '
                              'menonaktifkan.',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.4,
                                color: Color(0xFF8A6212),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('save_limits_button'),
                        onPressed: _save,
                        child: TText('Simpan Batas'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: TText('Batal'),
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

class _LimitField extends StatelessWidget {
  final Key fieldKey;
  final String label;
  final String hint;
  final TextEditingController controller;

  const _LimitField({
    required this.fieldKey,
    required this.label,
    required this.hint,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TText(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              TText(
                'Rp',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  key: fieldKey,
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: const [ThousandsSeparatorFormatter()],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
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
    );
  }
}
