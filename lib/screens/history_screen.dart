import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/transaction.dart';
import '../models/transaction_category.dart';
import '../theme/app_theme.dart';
import '../utils/date_formats.dart';

/// Jenis catatan yang ditampilkan pada halaman riwayat.
enum HistoryFilter { all, expense, income }

/// Halaman riwayat lengkap pengeluaran dan pemasukan.
///
/// Berbeda dari ringkasan di Beranda yang hanya menampilkan bulan terpilih,
/// halaman ini menampilkan seluruh catatan yang pernah dibuat beserta hari,
/// tanggal, bulan, tahun, dan waktu transaksi.
class HistoryScreen extends StatefulWidget {
  final List<Transaction> transactions;
  final Future<void> Function() onRefresh;

  const HistoryScreen({
    super.key,
    required this.transactions,
    required this.onRefresh,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final NumberFormat _currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  HistoryFilter _filter = HistoryFilter.all;

  List<Transaction> get _visibleTransactions {
    final items = widget.transactions.where((tx) {
      switch (_filter) {
        case HistoryFilter.all:
          return true;
        case HistoryFilter.expense:
          return !tx.isIncome;
        case HistoryFilter.income:
          return tx.isIncome;
      }
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  double get _income => _visibleTransactions
      .where((tx) => tx.isIncome)
      .fold(0.0, (sum, tx) => sum + tx.amount);

  double get _expense => _visibleTransactions
      .where((tx) => !tx.isIncome)
      .fold(0.0, (sum, tx) => sum + tx.amount);

  List<_HistoryFeedItem> _feed(List<Transaction> items) {
    final feed = <_HistoryFeedItem>[];
    String? lastMonth;
    for (final tx in items) {
      final monthKey = '${tx.date.year}-${tx.date.month}';
      if (monthKey != lastMonth) {
        feed.add(_MonthHeaderItem(DateTime(tx.date.year, tx.date.month)));
        lastMonth = monthKey;
      }
      feed.add(_TransactionHistoryItem(tx));
    }
    return feed;
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleTransactions;
    final feed = _feed(items);

    return Scaffold(
      key: const Key('history_page'),
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: RefreshIndicator(
              onRefresh: widget.onRefresh,
              color: AppColors.primary,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(child: _HistoryTopBar()),
                  SliverToBoxAdapter(
                    child: _HistorySummary(
                      income: _income,
                      expense: _expense,
                      currency: _currency,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _HistoryFilters(
                      selected: _filter,
                      onChanged: (filter) => setState(() => _filter = filter),
                    ),
                  ),
                  if (feed.isEmpty)
                    const SliverToBoxAdapter(child: _HistoryEmpty())
                  else
                    SliverList.builder(
                      itemCount: feed.length,
                      itemBuilder: (context, index) {
                        final item = feed[index];
                        if (item is _MonthHeaderItem) {
                          return _MonthHeader(
                            key: Key(
                              'history_month_'
                              '${item.month.year}-'
                              '${item.month.month.toString().padLeft(2, '0')}',
                            ),
                            month: item.month,
                          );
                        }
                        final tx = (item as _TransactionHistoryItem).transaction;
                        return _HistoryTransactionTile(
                          key: Key('history_page_tx_${tx.id}'),
                          tx: tx,
                          currency: _currency,
                        );
                      },
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryTopBar extends StatelessWidget {
  const _HistoryTopBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.history_rounded,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Riwayat',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Semua pengeluaran & pemasukan',
                  style: TextStyle(
                    fontSize: 12.5,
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

class _HistorySummary extends StatelessWidget {
  final double income;
  final double expense;
  final NumberFormat currency;

  const _HistorySummary({
    required this.income,
    required this.expense,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _HistorySummaryItem(
              key: const Key('history_income_total'),
              color: AppColors.income,
              icon: Icons.south_west_rounded,
              label: 'Pemasukan',
              value: currency.format(income),
            ),
          ),
          Container(width: 1, height: 42, color: AppColors.border),
          const SizedBox(width: 16),
          Expanded(
            child: _HistorySummaryItem(
              key: const Key('history_expense_total'),
              color: AppColors.expense,
              icon: Icons.north_east_rounded,
              label: 'Pengeluaran',
              value: currency.format(expense),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistorySummaryItem extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final String value;

  const _HistorySummaryItem({
    super.key,
    required this.color,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 17, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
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
                child: Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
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

class _HistoryFilters extends StatelessWidget {
  final HistoryFilter selected;
  final ValueChanged<HistoryFilter> onChanged;

  const _HistoryFilters({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
      child: Row(
        children: [
          _HistoryFilterButton(
            buttonKey: const Key('history_filter_all'),
            label: 'Semua',
            selected: selected == HistoryFilter.all,
            onTap: () => onChanged(HistoryFilter.all),
          ),
          const SizedBox(width: 8),
          _HistoryFilterButton(
            buttonKey: const Key('history_filter_expense'),
            label: 'Pengeluaran',
            selected: selected == HistoryFilter.expense,
            onTap: () => onChanged(HistoryFilter.expense),
          ),
          const SizedBox(width: 8),
          _HistoryFilterButton(
            buttonKey: const Key('history_filter_income'),
            label: 'Pemasukan',
            selected: selected == HistoryFilter.income,
            onTap: () => onChanged(HistoryFilter.income),
          ),
        ],
      ),
    );
  }
}

class _HistoryFilterButton extends StatelessWidget {
  final Key buttonKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HistoryFilterButton({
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
            child: Text(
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

class _MonthHeader extends StatelessWidget {
  final DateTime month;

  const _MonthHeader({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: AppColors.accentTint,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.calendar_month_rounded,
              size: 16,
              color: Color(0xFFB07D1A),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            DateFormat('MMMM yyyy', 'id_ID').format(month),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _HistoryTransactionTile extends StatelessWidget {
  final Transaction tx;
  final NumberFormat currency;

  const _HistoryTransactionTile({
    super.key,
    required this.tx,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final groupName = tx.isIncome ? tx.category : expenseGroupOf(tx.category);
    final category = categoryByName(groupName);
    final amountColor = tx.isIncome ? AppColors.income : AppColors.expense;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: category.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(category.icon, color: category.color, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tx.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    groupName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${fullDateTime(tx.date)} WIB',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${tx.isIncome ? '+' : '-'}${currency.format(tx.amount)}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.history_toggle_off_rounded,
            size: 40,
            color: AppColors.textSecondary,
          ),
          SizedBox(height: 12),
          Text(
            'Belum ada riwayat',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          SizedBox(height: 6),
          Text(
            'Catatan pengeluaran dan pemasukan akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

sealed class _HistoryFeedItem {}

class _MonthHeaderItem extends _HistoryFeedItem {
  final DateTime month;

  _MonthHeaderItem(this.month);
}

class _TransactionHistoryItem extends _HistoryFeedItem {
  final Transaction transaction;

  _TransactionHistoryItem(this.transaction);
}
