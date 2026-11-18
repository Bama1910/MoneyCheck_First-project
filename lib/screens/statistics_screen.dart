import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';
import '../utils/date_formats.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../models/transaction_category.dart';
import '../theme/app_theme.dart';
import '../widgets/month_selector.dart';

class StatisticsScreen extends StatelessWidget {
  final List<Transaction> transactions;
  final Map<String, double> adjustments;
  final DateTime month;
  final ValueChanged<int> onMonthChanged;

  const StatisticsScreen({
    super.key,
    required this.transactions,
    required this.adjustments,
    required this.month,
    required this.onMonthChanged,
  });

  static String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final NumberFormat currency =
        appCurrency();

    final monthTransactions = transactions
        .where((tx) => tx.date.year == month.year && tx.date.month == month.month)
        .toList();
    final income = monthTransactions
        .where((tx) => tx.isIncome)
        .fold(0.0, (sum, tx) => sum + tx.amount);
    final expense = monthTransactions
        .where((tx) => !tx.isIncome)
        .fold(0.0, (sum, tx) => sum + tx.amount);
    final adjustment = adjustments[_monthKey(month)] ?? 0;
    final balance = income - expense + adjustment;

    final totalIn = income + adjustment;
    final used = expense <= 0
        ? 0.0
        : totalIn <= 0
            ? 1.0
            : (expense / totalIn).clamp(0.0, 1.0).toDouble();

    final now = DateTime.now();
    final isCurrentMonth = month.year == now.year && month.month == now.month;
    final days = isCurrentMonth
        ? now.day
        : DateUtils.getDaysInMonth(month.year, month.month);
    final averagePerDay = days == 0 ? 0.0 : expense / days;

    final groupTotals = <String, double>{};
    for (final tx in monthTransactions.where((tx) => !tx.isIncome)) {
      final group = expenseGroupOf(tx.category);
      groupTotals[group] = (groupTotals[group] ?? 0) + tx.amount;
    }
    final groups = groupTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: TText('Statistik')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              MonthSelector(
                month: month,
                onChanged: onMonthChanged,
                keyPrefix: 'stats',
              ),
              const SizedBox(height: 14),
              _SummaryCard(
                adjustment: adjustment,
                income: income,
                expense: expense,
                balance: balance,
                used: used,
                currency: currency,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _InsightCard(
                      icon: Icons.calendar_today_rounded,
                      color: AppColors.primary,
                      label: 'Rata-rata per hari',
                      value: currency.format(averagePerDay),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _InsightCard(
                      icon: Icons.receipt_long_rounded,
                      color: AppColors.accent,
                      label: 'Jumlah catatan',
                      value: '${monthTransactions.length} transaksi',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _CategoryCard(
                groups: groups,
                total: expense,
                currency: currency,
              ),
              const SizedBox(height: 14),
              _CashFlowCard(
                transactions: transactions,
                selectedMonth: month,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double adjustment;
  final double income;
  final double expense;
  final double balance;
  final double used;
  final NumberFormat currency;

  const _SummaryCard({
    required this.adjustment,
    required this.income,
    required this.expense,
    required this.balance,
    required this.used,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final over = balance < 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.gradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: elevatedShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TText(
                'Sisa Saldo',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: TText(
                  over ? 'Melebihi saldo' : 'Terpakai ${(used * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: TText(
              currency.format(balance),
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 4),
          TText(
            income > 0
                ? 'Dari uang masuk ${currency.format(income)}'
                : 'Belum ada uang masuk bulan ini',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
          if (adjustment != 0) ...[
            const SizedBox(height: 2),
            TText(
              'Koreksi saldo ${currency.format(adjustment)}',
              style: TextStyle(
                fontSize: 11.5,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: used,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.22),
              valueColor: AlwaysStoppedAnimation<Color>(
                over ? const Color(0xFFFFC9C9) : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.2)),
          const SizedBox(height: 14),
          DefaultTextStyle(
            style: const TextStyle(color: Colors.white),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryStat(
                    label: 'Uang Masuk',
                    value: currency.format(income),
                    color: const Color(0xFFB9F2E6),
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _SummaryStat(
                    label: 'Uang Keluar',
                    value: currency.format(expense),
                    color: const Color(0xFFFFC9C9),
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

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TText(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: TText(
                  value,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _InsightCard({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(height: 10),
          TText(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: TText(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final List<MapEntry<String, double>> groups;
  final double total;
  final NumberFormat currency;

  const _CategoryCard({
    required this.groups,
    required this.total,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TText(
            'Pengeluaran per Kategori',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          TText(
            'Kelompok: makan, gaya hidup, hiburan, dan lainnya.',
            style: TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          if (groups.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: TText(
                'Belum ada pengeluaran bulan ini.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            ...groups.map((entry) {
              final category = categoryByName(entry.key);
              final ratio =
                  total <= 0 ? 0.0 : (entry.value / total).clamp(0.0, 1.0);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: category.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        category.icon,
                        size: 18,
                        color: category.color,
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
                                child: TText(
                                  entry.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              TText(
                                '${(ratio * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              TText(
                                currency.format(entry.value),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 6,
                              backgroundColor:
                                  category.color.withValues(alpha: 0.12),
                              valueColor: AlwaysStoppedAnimation<Color>(
                                category.color,
                              ),
                            ),
                          ),
                        ],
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

class _CashFlowCard extends StatelessWidget {
  final List<Transaction> transactions;
  final DateTime selectedMonth;

  const _CashFlowCard({
    required this.transactions,
    required this.selectedMonth,
  });

  @override
  Widget build(BuildContext context) {
    final months = List.generate(
      6,
      (index) => DateTime(
        selectedMonth.year,
        selectedMonth.month - 5 + index,
      ),
    );

    final data = months.map((month) {
      var income = 0.0;
      var expense = 0.0;
      for (final tx in transactions) {
        if (tx.date.year == month.year && tx.date.month == month.month) {
          if (tx.isIncome) {
            income += tx.amount;
          } else {
            expense += tx.amount;
          }
        }
      }
      return _MonthData(month: month, income: income, expense: expense);
    }).toList();

    final maxValue = data.fold<double>(
      0,
      (max, item) => math.max(max, math.max(item.income, item.expense)),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TText(
                'Tren 6 Bulan',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              const _LegendDot(color: AppColors.income, label: 'Masuk'),
              const SizedBox(width: 10),
              const _LegendDot(color: AppColors.expense, label: 'Keluar'),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: data.map((item) {
                final isSelected = item.month.year == selectedMonth.year &&
                    item.month.month == selectedMonth.month;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          height: 118,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _Bar(
                                value: item.income,
                                maxValue: maxValue,
                                color: AppColors.income,
                              ),
                              const SizedBox(width: 3),
                              _Bar(
                                value: item.expense,
                                maxValue: maxValue,
                                color: AppColors.expense,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        TText(
                          shortMonth(item.month),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          if (maxValue == 0)
            Padding(
              padding: EdgeInsets.only(top: 12),
              child: Center(
                child: TText(
                  'Belum ada data untuk ditampilkan.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double value;
  final double maxValue;
  final Color color;

  const _Bar({
    required this.value,
    required this.maxValue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = maxValue == 0 ? 0.0 : value / maxValue;
    final height = value == 0 ? 3.0 : 8.0 + ratio * 110.0;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      width: 9,
      height: height,
      decoration: BoxDecoration(
        color: value == 0 ? color.withValues(alpha: 0.18) : color,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(5),
          bottom: Radius.circular(2),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        TText(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _MonthData {
  final DateTime month;
  final double income;
  final double expense;

  const _MonthData({
    required this.month,
    required this.income,
    required this.expense,
  });
}
