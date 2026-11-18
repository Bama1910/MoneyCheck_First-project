import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';
import '../utils/date_formats.dart';

/// Pemilih bulan yang dipakai bersama oleh Beranda dan Statistik.
///
/// Bila [date] diisi, pemilih juga menampilkan informasi tanggal lengkap
/// (hari, tanggal, bulan, dan tahun). Jika [onDateChanged] tersedia, pengguna
/// dapat memundurkan atau memajukan hari lewat tombol panah di samping tanggal.
class MonthSelector extends StatelessWidget {
  final DateTime month;
  final ValueChanged<int> onChanged;
  final String keyPrefix;
  final DateTime? date;
  final ValueChanged<DateTime>? onDateChanged;

  const MonthSelector({
    super.key,
    required this.month,
    required this.onChanged,
    this.keyPrefix = 'month',
    this.date,
    this.onDateChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selectedDate = date;
    final canAdjust = selectedDate != null && onDateChanged != null;

    return Container(
      padding: EdgeInsets.fromLTRB(4, 2, 4, selectedDate == null ? 2 : 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                key: Key('${keyPrefix}_prev_month'),
                onPressed: () => onChanged(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                color: AppColors.textSecondary,
                visualDensity: VisualDensity.compact,
                tooltip: 'Bulan sebelumnya',
              ),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy', 'id_ID').format(month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                key: Key('${keyPrefix}_next_month'),
                onPressed: () => onChanged(1),
                icon: const Icon(Icons.chevron_right_rounded),
                color: AppColors.textSecondary,
                visualDensity: VisualDensity.compact,
                tooltip: 'Bulan berikutnya',
              ),
            ],
          ),
          if (selectedDate != null) ...[
            Container(height: 1, color: AppColors.border),
            Row(
              children: [
                _DayButton(
                  buttonKey: Key('${keyPrefix}_prev_day'),
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Hari sebelumnya',
                  onPressed: canAdjust
                      ? () => onDateChanged!(
                          DateUtils.addDaysToDate(selectedDate, -1),
                        )
                      : null,
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            fullDate(selectedDate),
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _DayButton(
                  buttonKey: Key('${keyPrefix}_next_day'),
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Hari berikutnya',
                  onPressed: canAdjust
                      ? () => onDateChanged!(
                          DateUtils.addDaysToDate(selectedDate, 1),
                        )
                      : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Tombol kecil untuk memundurkan atau memajukan tanggal satu hari.
class _DayButton extends StatelessWidget {
  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _DayButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: buttonKey,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      color: AppColors.primary,
      disabledColor: AppColors.border,
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      style: IconButton.styleFrom(
        minimumSize: const Size(34, 32),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
    );
  }
}
