import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/translated_text.dart';
import '../models/limit_period_record.dart';
import '../models/spending_limits.dart';
import '../models/transaction.dart';
import '../models/transaction_category.dart';
import '../theme/app_theme.dart';
import '../utils/date_formats.dart';

/// Filter jenis periode pada halaman riwayat batas pengeluaran.
enum LimitHistoryFilter { all, weekly, monthly }

/// Halaman riwayat batas pengeluaran mingguan & bulanan.
///
/// Menampilkan periode yang sedang berjalan (live) dan periode yang sudah
/// selesai. Setiap periode mencatat batas, total pengeluaran, dan statusnya
/// (aman, mendekati, atau melewati batas).
class LimitHistoryScreen extends StatefulWidget {
  final List<LimitPeriodRecord> records;
  final List<Transaction> transactions;
  final SpendingLimits limits;
  final NumberFormat currency;

  const LimitHistoryScreen({
    super.key,
    required this.records,
    required this.transactions,
    required this.limits,
    required this.currency,
  });

  @override
  State<LimitHistoryScreen> createState() => _LimitHistoryScreenState();
}

class _LimitHistoryScreenState extends State<LimitHistoryScreen> {
  LimitHistoryFilter _filter = LimitHistoryFilter.all;

  List<LimitPeriodRecord> get _visibleRecords {
    final items = widget.records.where((record) {
      switch (_filter) {
        case LimitHistoryFilter.all:
          return true;
        case LimitHistoryFilter.weekly:
          return record.type == LimitPeriodType.weekly;
        case LimitHistoryFilter.monthly:
          return record.type == LimitPeriodType.monthly;
      }
    }).toList()..sort((a, b) => b.end.compareTo(a.end));
    return items;
  }

  /// Total belanja **makan** pada rentang [start] sampai [end].
  double _spentBetween(DateTime start, DateTime end) {
    return widget.transactions
        .where(
          (tx) =>
              !tx.isIncome &&
              expenseGroupOf(tx.category) == 'Makan' &&
              !tx.date.isBefore(start) &&
              tx.date.isBefore(end),
        )
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Periode berjalan yang dihitung langsung dari transaksi (selalu mulai
  /// dari nol ketika minggu/bulan baru dimulai).
  List<LimitPeriodRecord> _currentPeriods(DateTime now) {
    final items = <LimitPeriodRecord>[];
    final monthStart = DateTime(now.year, now.month);

    if (widget.limits.hasMonthly) {
      final end = DateTime(now.year, now.month + 1);
      items.add(
        LimitPeriodRecord(
          id: 'current-monthly',
          type: LimitPeriodType.monthly,
          start: monthStart,
          end: end,
          limit: widget.limits.monthly,
          spent: _spentBetween(monthStart, end),
          archivedAt: now,
        ),
      );
    }

    if (widget.limits.hasWeekly) {
      final start = _weekStartOf(now);
      final end = start.add(const Duration(days: 7));
      items.add(
        LimitPeriodRecord(
          id: 'current-weekly',
          type: LimitPeriodType.weekly,
          start: start,
          end: end,
          limit: widget.limits.weekly,
          spent: _spentBetween(start, end),
          archivedAt: now,
        ),
      );
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final current = _currentPeriods(now);
    final records = _visibleRecords;

    return Scaffold(
      key: const Key('limit_history_page'),
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _LimitHistoryTopBar(
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                ),
                if (current.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: _SectionTitle(title: 'Periode berjalan'),
                  ),
                  SliverList.builder(
                    itemCount: current.length,
                    itemBuilder: (context, index) => _PeriodCard(
                      record: current[index],
                      currency: widget.currency,
                      isCurrent: true,
                    ),
                  ),
                ],
                const SliverToBoxAdapter(
                  child: _SectionTitle(title: 'Riwayat'),
                ),
                SliverToBoxAdapter(
                  child: _HistoryFilters(
                    selected: _filter,
                    onChanged: (filter) => setState(() => _filter = filter),
                  ),
                ),
                if (records.isEmpty)
                  const SliverToBoxAdapter(child: _LimitHistoryEmpty())
                else
                  SliverList.builder(
                    itemCount: records.length,
                    itemBuilder: (context, index) => _PeriodCard(
                      record: records[index],
                      currency: widget.currency,
                      isCurrent: false,
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

DateTime _weekStartOf(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - 1));
}

String _periodLabel(LimitPeriodRecord record) {
  if (record.type == LimitPeriodType.monthly) {
    return monthYear(record.start);
  }
  final lastDay = record.end.subtract(const Duration(days: 1));
  if (record.start.month == lastDay.month) {
    return '${record.start.day}–${lastDay.day} '
        '${shortMonth(lastDay)} ${lastDay.year}';
  }
  return '${record.start.day} ${shortMonth(record.start)} – '
      '${lastDay.day} ${shortMonth(lastDay)} ${lastDay.year}';
}

String _typeLabel(LimitPeriodType type) =>
    type == LimitPeriodType.monthly ? 'Bulanan' : 'Mingguan';

String _statusLabel(LimitPeriodRecord record) {
  if (record.isExceeded) return 'Melewati';
  if (record.isNear) return 'Mendekati';
  return 'Aman';
}

Color _statusColor(LimitPeriodRecord record) {
  if (record.isExceeded) return AppColors.expense;
  if (record.isNear) return const Color(0xFFB07D1A);
  return AppColors.income;
}

class _LimitHistoryTopBar extends StatelessWidget {
  final VoidCallback onBack;

  const _LimitHistoryTopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 20, 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('limit_history_back'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            color: AppColors.textPrimary,
            tooltip: 'Kembali',
          ),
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TText(
                  'Riwayat Batas Pengeluaran',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                TText(
                  'Pengingat belanja makan',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: TText(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  final LimitPeriodRecord record;
  final NumberFormat currency;
  final bool isCurrent;

  const _PeriodCard({
    required this.record,
    required this.currency,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(record);
    final type = record.type == LimitPeriodType.monthly
        ? Icons.calendar_month_rounded
        : Icons.view_week_rounded;

    return Container(
      key: Key('limit_record_${record.id}'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(type, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: TText(
                            _typeLabel(record.type),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isCurrent) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryTint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: TText(
                              'Berjalan',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _periodLabel(record),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: TText(
                  _statusLabel(record),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TText(
                  '${currency.format(record.spent)} / '
                  '${currency.format(record.limit)}',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TText(
                '${(record.ratio * 100).round()}%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: record.progress,
              minHeight: 6,
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 5),
          TText(
            record.remaining >= 0
                ? 'Sisa batas ${currency.format(record.remaining)}'
                : 'Melewati batas ${currency.format(-record.remaining)}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: record.remaining >= 0
                  ? AppColors.textSecondary
                  : AppColors.expense,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryFilters extends StatelessWidget {
  final LimitHistoryFilter selected;
  final ValueChanged<LimitHistoryFilter> onChanged;

  const _HistoryFilters({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
      child: Row(
        children: [
          _FilterButton(
            buttonKey: const Key('limit_history_filter_all'),
            label: 'Semua',
            selected: selected == LimitHistoryFilter.all,
            onTap: () => onChanged(LimitHistoryFilter.all),
          ),
          const SizedBox(width: 8),
          _FilterButton(
            buttonKey: const Key('limit_history_filter_weekly'),
            label: 'Mingguan',
            selected: selected == LimitHistoryFilter.weekly,
            onTap: () => onChanged(LimitHistoryFilter.weekly),
          ),
          const SizedBox(width: 8),
          _FilterButton(
            buttonKey: const Key('limit_history_filter_monthly'),
            label: 'Bulanan',
            selected: selected == LimitHistoryFilter.monthly,
            onTap: () => onChanged(LimitHistoryFilter.monthly),
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterButton({
    required this.buttonKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected ? AppColors.primary : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: buttonKey,
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: TText(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LimitHistoryEmpty extends StatelessWidget {
  const _LimitHistoryEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.insights_rounded,
              color: AppColors.primary,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          TText(
            'Belum ada riwayat batas',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          TText(
            'Riwayat akan muncul setelah satu minggu atau bulan selesai.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
