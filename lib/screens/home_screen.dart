import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';
import '../utils/date_formats.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/pocket.dart';
import '../models/spending_limits.dart';
import '../models/transaction.dart';
import '../models/transaction_category.dart';
import '../theme/app_theme.dart';
import '../widgets/month_selector.dart';
import '../widgets/set_balance_sheet.dart';
import '../widgets/spending_limits_sheet.dart';

/// Beranda pencatat anggaran bulanan.
///
/// Saldo bulan ini berasal dari uang masuk yang dicatat pengguna, lalu setiap
/// pengeluaran langsung menguranginya tanpa refresh. Tombol edit saldo
/// disediakan untuk mengoreksi nominal bila terjadi kesalahan input. Riwayat
/// dipisah menjadi bagian pengeluaran dan pemasukan.
class HomeScreen extends StatefulWidget {
  final List<Transaction> transactions;
  final DateTime month;
  final DateTime selectedDate;
  final double adjustment;
  final double income;
  final double expense;

  /// Total belanja kategori Makan bulan ini (dasar pengingat batas).
  final double foodExpense;
  final double balance;
  final String userName;
  final Uint8List? profileImage;
  final VoidCallback onAddIncome;
  final VoidCallback onAddExpense;
  final VoidCallback onOpenStats;
  final VoidCallback onOpenProfile;
  final ValueChanged<Transaction> onEdit;
  final ValueChanged<Transaction> onDelete;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<DateTime> onDateChanged;
  final Future<void> Function() onRefresh;
  final Future<void> Function(double amount) onAdjustBalance;
  final double weeklyExpense;
  final bool showWeekly;
  final SpendingLimits limits;
  final Future<void> Function(SpendingLimits limits) onUpdateLimits;
  final VoidCallback onOpenLimitHistory;
  final List<Pocket> pockets;
  final VoidCallback onTransfer;

  const HomeScreen({
    super.key,
    required this.transactions,
    required this.month,
    required this.selectedDate,
    required this.adjustment,
    required this.income,
    required this.expense,
    required this.foodExpense,
    required this.balance,
    required this.userName,
    required this.profileImage,
    required this.onAddIncome,
    required this.onAddExpense,
    required this.onOpenStats,
    required this.onOpenProfile,
    required this.onEdit,
    required this.onDelete,
    required this.onMonthChanged,
    required this.onDateChanged,
    required this.onRefresh,
    required this.onAdjustBalance,
    required this.weeklyExpense,
    required this.showWeekly,
    required this.limits,
    required this.onUpdateLimits,
    required this.onOpenLimitHistory,
    required this.pockets,
    required this.onTransfer,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final NumberFormat _currency = appCurrency();

  bool _hideBalance = false;

  Map<String, double> get _groupTotals {
    final totals = <String, double>{};
    for (final tx in widget.transactions.where((tx) => !tx.isIncome)) {
      final group = expenseGroupOf(tx.category);
      totals[group] = (totals[group] ?? 0) + tx.amount;
    }
    return totals;
  }

  List<MapEntry<String, double>> get _groups {
    final entries = _groupTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  List<_FeedItem> _feedFor({required bool income}) {
    final items = <_FeedItem>[];
    DateTime? lastDate;
    for (final tx in widget.transactions.where((tx) => tx.isIncome == income)) {
      final day = DateUtils.dateOnly(tx.date);
      if (lastDate == null || day != lastDate) {
        items.add(_DateHeaderItem(day));
        lastDate = day;
      }
      items.add(_TransactionItem(tx));
    }
    return items;
  }

  /// Pengeluaran bulan ini yang dikelompokkan per kategori.
  ///
  /// Setiap kategori menyimpan catatan pengeluaran terbaru beserta hari,
  /// tanggal, bulan, dan tahun terjadinya pengeluaran.
  List<_HistoryGroup> get _historyGroups {
    final grouped = <String, List<Transaction>>{};
    for (final tx in widget.transactions.where((tx) => !tx.isIncome)) {
      final group = expenseGroupOf(tx.category);
      grouped.putIfAbsent(group, () => []).add(tx);
    }

    final groups = grouped.entries.map((entry) {
      final items = [...entry.value]..sort((a, b) => b.date.compareTo(a.date));
      final total = items.fold(0.0, (sum, tx) => sum + tx.amount);
      return _HistoryGroup(name: entry.key, items: items, total: total);
    }).toList()..sort((a, b) => b.total.compareTo(a.total));
    return groups;
  }

  String _dateLabel(DateTime date) {
    final today = DateUtils.dateOnly(DateTime.now());
    final day = DateUtils.dateOnly(date);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Hari ini • ${fullDate(date)}';
    if (diff == 1) return 'Kemarin • ${fullDate(date)}';
    return fullDate(date);
  }

  Future<void> _openEditBalance() async {
    final target = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          SetBalanceSheet(month: widget.month, currentBalance: widget.balance),
    );
    if (target == null) return;
    await widget.onAdjustBalance(target);
  }

  Future<void> _openLimits() async {
    final limits = await showModalBottomSheet<SpendingLimits>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SpendingLimitsSheet(limits: widget.limits),
    );
    if (limits == null) return;
    await widget.onUpdateLimits(limits);
  }

  /// Membuka sheet pindah saldo lalu meneruskan hasil ke shell.
  void _openTransfer() => widget.onTransfer();

  Future<bool> _confirmDelete(Transaction tx) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: TText('Hapus transaksi?'),
        content: TText('Yakin ingin menghapus "${tx.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: TText('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.expense,
              minimumSize: const Size(0, 40),
            ),
            child: TText('Hapus'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  List<Widget> _feedSlivers(List<_FeedItem> feed, String emptyText) {
    if (feed.isEmpty) {
      return [SliverToBoxAdapter(child: _InlineEmpty(text: emptyText))];
    }
    return [
      SliverList.builder(
        itemCount: feed.length,
        itemBuilder: (context, index) {
          final item = feed[index];
          if (item is _DateHeaderItem) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
              child: TText(
                _dateLabel(item.date),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            );
          }
          final tx = (item as _TransactionItem).transaction;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Dismissible(
              key: ValueKey(tx.id),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 22),
                decoration: BoxDecoration(
                  color: AppColors.expense,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.white,
                ),
              ),
              confirmDismiss: (_) => _confirmDelete(tx),
              onDismissed: (_) => widget.onDelete(tx),
              child: _TransactionTile(
                tx: tx,
                currency: _currency,
                onEdit: () => widget.onEdit(tx),
              ),
            ),
          );
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final expenseFeed = _feedFor(income: false);
    final incomeFeed = _feedFor(income: true);
    final historyGroups = _historyGroups;
    final hasTransactions = widget.transactions.isNotEmpty;
    final expenseCount = widget.transactions.where((tx) => !tx.isIncome).length;
    final incomeCount = widget.transactions.where((tx) => tx.isIncome).length;
    // Pengingat batas hanya memantau belanja kategori Makan.
    final monthlyStatus = SpendingLimitStatus(
      spent: widget.foodExpense,
      limit: widget.limits.monthly,
    );
    final weeklyStatus = SpendingLimitStatus(
      spent: widget.weeklyExpense,
      limit: widget.limits.weekly,
    );
    final showWeekly = widget.showWeekly && weeklyStatus.isConfigured;
    final hasAlert =
        monthlyStatus.level != SpendingAlertLevel.none ||
        (showWeekly && weeklyStatus.level != SpendingAlertLevel.none);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: RefreshIndicator(
            onRefresh: widget.onRefresh,
            color: AppColors.primary,
            child: CustomScrollView(
              // Selalu scrollable untuk RefreshIndicator, dengan parent
              // clamping agar scroll 120Hz terasa stabil tanpa overscroll.
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _TopBar(
                    userName: widget.userName,
                    profileImage: widget.profileImage,
                    month: widget.month,
                    selectedDate: widget.selectedDate,
                    onMonthChanged: widget.onMonthChanged,
                    onDateChanged: widget.onDateChanged,
                    onOpenProfile: widget.onOpenProfile,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _BalanceCard(
                    adjustment: widget.adjustment,
                    income: widget.income,
                    expense: widget.expense,
                    balance: widget.balance,
                    currency: _currency,
                    hideBalance: _hideBalance,
                    onToggleHide: () =>
                        setState(() => _hideBalance = !_hideBalance),
                    onEditBalance: _openEditBalance,
                  ),
                ),
                if (hasAlert)
                  SliverToBoxAdapter(
                    child: _LimitAlertBanner(
                      monthlyStatus: monthlyStatus,
                      weeklyStatus: weeklyStatus,
                      showWeekly: showWeekly,
                      currency: _currency,
                    ),
                  ),
                SliverToBoxAdapter(
                  child: _ActionRow(
                    onAddExpense: widget.onAddExpense,
                    onAddIncome: widget.onAddIncome,
                    onTransfer: _openTransfer,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _PocketsSection(
                    pockets: widget.pockets,
                    currency: _currency,
                    onTransfer: _openTransfer,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _CategoryOverview(
                    groups: _groups,
                    total: widget.expense,
                    currency: _currency,
                    onOpenStats: widget.onOpenStats,
                  ),
                ),
                SliverToBoxAdapter(
                  child: _LimitsCard(
                    monthlyStatus: monthlyStatus,
                    weeklyStatus: weeklyStatus,
                    showWeekly: showWeekly,
                    currency: _currency,
                    onEdit: _openLimits,
                    onOpenHistory: widget.onOpenLimitHistory,
                  ),
                ),
                if (!hasTransactions)
                  SliverToBoxAdapter(
                    child: _EmptyState(onAdd: widget.onAddExpense),
                  )
                else ...[
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.history_rounded,
                      color: AppColors.primary,
                      title: 'Riwayat',
                      count: expenseCount,
                      total: widget.expense,
                      currency: _currency,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _HistorySection(
                      groups: historyGroups,
                      currency: _currency,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.north_east_rounded,
                      color: AppColors.expense,
                      title: 'Daftar Pengeluaran',
                      count: expenseCount,
                      total: widget.expense,
                      currency: _currency,
                    ),
                  ),
                  ..._feedSlivers(
                    expenseFeed,
                    'Belum ada pengeluaran bulan ini.',
                  ),
                  SliverToBoxAdapter(
                    child: _SectionHeader(
                      icon: Icons.south_west_rounded,
                      color: AppColors.income,
                      title: 'Daftar Pemasukan',
                      count: incomeCount,
                      total: widget.income,
                      currency: _currency,
                    ),
                  ),
                  ..._feedSlivers(incomeFeed, 'Belum ada pemasukan bulan ini.'),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 36)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String userName;
  final Uint8List? profileImage;
  final DateTime month;
  final DateTime selectedDate;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onOpenProfile;

  const _TopBar({
    required this.userName,
    required this.profileImage,
    required this.month,
    required this.selectedDate,
    required this.onMonthChanged,
    required this.onDateChanged,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final initial = userName.trim().isEmpty
        ? 'P'
        : userName.trim().substring(0, 1).toUpperCase();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TText(
                          'Halo, $userName 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        TText(
                          dashboardDate(selectedDate),
                          key: const Key('home_greeting_date'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: onOpenProfile,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryTint,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: profileImage == null
                            ? TText(
                                initial,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              )
                            : ClipOval(
                                child: Image.memory(
                                  profileImage!,
                                  key: const Key('home_avatar_image'),
                                  width: 42,
                                  height: 42,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => TText(
                                    initial,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              MonthSelector(
                month: month,
                date: selectedDate,
                onChanged: onMonthChanged,
                onDateChanged: onDateChanged,
                keyPrefix: 'home',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final double adjustment;
  final double income;
  final double expense;
  final double balance;
  final NumberFormat currency;
  final bool hideBalance;
  final VoidCallback onToggleHide;
  final VoidCallback onEditBalance;

  const _BalanceCard({
    required this.adjustment,
    required this.income,
    required this.expense,
    required this.balance,
    required this.currency,
    required this.hideBalance,
    required this.onToggleHide,
    required this.onEditBalance,
  });

  @override
  Widget build(BuildContext context) {
    final totalIn = income + adjustment;
    final used = expense <= 0
        ? 0.0
        : totalIn <= 0
        ? 1.0
        : (expense / totalIn).clamp(0.0, 1.0).toDouble();
    final over = balance < 0;
    final info = income > 0
        ? 'Dari uang masuk ${currency.format(income)}'
        : adjustment != 0
        ? 'Disesuaikan lewat edit saldo'
        : 'Catat pemasukan untuk memulai';

    return RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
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
                const Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 16,
                  color: Colors.white70,
                ),
                const SizedBox(width: 6),
                TText(
                  'Sisa Saldo',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const Spacer(),
                IconButton(
                  key: const Key('edit_balance_button'),
                  onPressed: onEditBalance,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  color: Colors.white,
                  tooltip: 'Edit sisa saldo',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    minimumSize: const Size(30, 30),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: onToggleHide,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      hideBalance
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      color: Colors.white.withValues(alpha: 0.85),
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            GestureDetector(
              onTap: onEditBalance,
              behavior: HitTestBehavior.opaque,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: TText(
                    hideBalance ? '••••••' : currency.format(balance),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            TText(
              info,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
            if (adjustment != 0) ...[
              const SizedBox(height: 2),
              TText(
                'Koreksi saldo: ${currency.format(adjustment)}',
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
            const SizedBox(height: 8),
            Row(
              children: [
                TText(
                  'Terpakai ${(used * 100).round()}%',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const Spacer(),
                if (over)
                  TText(
                    'Lewat ${currency.format(-balance)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFD9D9),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(height: 1, color: Colors.white.withValues(alpha: 0.2)),
            const SizedBox(height: 14),
            // Kunci seluruh teks di baris ini ke putih. DefaultTextStyle
            // mencegah style dari ancestor (tema) menimpa warna label/nominal.
            DefaultTextStyle(
              style: const TextStyle(color: Colors.white),
              child: Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      color: const Color(0xFFB9F2E6),
                      label: 'Uang Masuk',
                      value: hideBalance ? '••••' : currency.format(income),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _MiniStat(
                      color: const Color(0xFFFFC9C9),
                      label: 'Uang Keluar',
                      value: hideBalance ? '••••' : currency.format(expense),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('set_balance_button'),
                onPressed: onEditBalance,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: TText('Edit Sisa Saldo'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _MiniStat({
    required this.color,
    required this.label,
    required this.value,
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

class _ActionRow extends StatelessWidget {
  final VoidCallback onAddExpense;
  final VoidCallback onAddIncome;
  final VoidCallback onTransfer;

  const _ActionRow({
    required this.onAddExpense,
    required this.onAddIncome,
    required this.onTransfer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              key: const Key('add_expense_button'),
              onPressed: onAddExpense,
              icon: const Icon(Icons.north_east_rounded, size: 17),
              label: TText('Keluar', style: TextStyle(fontSize: 12.5)),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('add_income_button'),
              onPressed: onAddIncome,
              icon: const Icon(Icons.south_west_rounded, size: 17),
              label: TText('Masuk', style: TextStyle(fontSize: 12.5)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              key: const Key('transfer_balance_button'),
              onPressed: onTransfer,
              icon: const Icon(Icons.swap_horiz_rounded, size: 17),
              label: TText('Pindahkan', style: TextStyle(fontSize: 12.5)),
              style: FilledButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: AppColors.primaryLight,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Section Tabungan / Pockets dengan scroll horizontal yang mulus.
class _PocketsSection extends StatelessWidget {
  final List<Pocket> pockets;
  final NumberFormat currency;
  final VoidCallback onTransfer;

  const _PocketsSection({
    required this.pockets,
    required this.currency,
    required this.onTransfer,
  });

  @override
  Widget build(BuildContext context) {
    final total = pockets.fold<double>(0, (sum, p) => sum + p.balance);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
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
                    Icons.savings_rounded,
                    size: 16,
                    color: AppColors.primaryLight,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TText(
                    'Tabungan / Pockets',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onTransfer,
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TText(
                        'Pindahkan Saldo',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TText(
              'Total tabungan ${currency.format(total)}',
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 116,
            // Scroll horizontal dengan physics halus & hardware-friendly.
            child: ListView.separated(
              key: const Key('pockets_scroll'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 16, bottom: 2),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              itemCount: pockets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final pocket = pockets[index];
                return RepaintBoundary(
                  child: GestureDetector(
                    onTap: onTransfer,
                    child: AnimatedContainer(
                      duration: microDuration,
                      curve: microCurve,
                      width: 164,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.border),
                        boxShadow: cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: pocket.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  pocket.icon,
                                  size: 17,
                                  color: pocket.color,
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.arrow_upward_rounded,
                                size: 14,
                                color: pocket.color.withValues(alpha: 0.7),
                              ),
                            ],
                          ),
                          const Spacer(),
                          TText(
                            pocket.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: TText(
                              currency.format(pocket.balance),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: pocket.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryOverview extends StatelessWidget {
  final List<MapEntry<String, double>> groups;
  final double total;
  final NumberFormat currency;
  final VoidCallback onOpenStats;

  const _CategoryOverview({
    required this.groups,
    required this.total,
    required this.currency,
    required this.onOpenStats,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TText(
                  'Pengeluaran per Kategori',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(
                onPressed: onOpenStats,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                  foregroundColor: AppColors.primary,
                ),
                child: TText(
                  'Detail',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          if (groups.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 4, bottom: 8),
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
              final ratio = total <= 0
                  ? 0.0
                  : (entry.value / total).clamp(0.0, 1.0);
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: category.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        category.icon,
                        size: 17,
                        color: category.color,
                      ),
                    ),
                    const SizedBox(width: 10),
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
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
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
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 5,
                              backgroundColor: category.color.withValues(
                                alpha: 0.12,
                              ),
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

/// Tingkat peringatan pemakaian batas pengeluaran.
enum SpendingAlertLevel { none, near, exceeded }

/// Perbandingan total pengeluaran terhadap batas.
class SpendingLimitStatus {
  final double spent;
  final double limit;

  const SpendingLimitStatus({required this.spent, required this.limit});

  bool get isConfigured => limit > 0;

  double get ratio => isConfigured ? spent / limit : 0;

  double get progress => ratio.clamp(0.0, 1.0).toDouble();

  double get remaining => limit - spent;

  SpendingAlertLevel get level {
    if (!isConfigured) return SpendingAlertLevel.none;
    if (spent >= limit) return SpendingAlertLevel.exceeded;
    if (ratio >= 0.8) return SpendingAlertLevel.near;
    return SpendingAlertLevel.none;
  }
}

class _LimitAlertBanner extends StatelessWidget {
  final SpendingLimitStatus monthlyStatus;
  final SpendingLimitStatus weeklyStatus;
  final bool showWeekly;
  final NumberFormat currency;

  const _LimitAlertBanner({
    required this.monthlyStatus,
    required this.weeklyStatus,
    required this.showWeekly,
    required this.currency,
  });

  bool get _exceeded =>
      monthlyStatus.level == SpendingAlertLevel.exceeded ||
      (showWeekly && weeklyStatus.level == SpendingAlertLevel.exceeded);

  Widget _message(String label, SpendingLimitStatus status) {
    if (status.level == SpendingAlertLevel.exceeded) {
      return TText(
        'Batas belanja makan $label terlampaui '
        '${currency.format(-status.remaining)}.',
        style: const TextStyle(fontSize: 12, height: 1.4),
      );
    }
    return TText(
      'Belanja makan $label sudah '
      '${(status.ratio * 100).round()}% dari batas. '
      'Sisa ${currency.format(status.remaining)}.',
      style: const TextStyle(fontSize: 12, height: 1.4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _exceeded ? AppColors.expense : const Color(0xFFB07D1A);
    final background = _exceeded
        ? const Color(0xFFFCEAE4)
        : AppColors.accentTint;

    return Container(
      key: const Key('limit_alert_banner'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _exceeded
                ? Icons.error_outline_rounded
                : Icons.warning_amber_rounded,
            size: 20,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TText(
                  _exceeded
                      ? 'Pengeluaran melewati batas'
                      : 'Pengeluaran mendekati batas',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                if (monthlyStatus.level != SpendingAlertLevel.none)
                  _message('bulanan', monthlyStatus),
                if (showWeekly &&
                    weeklyStatus.level != SpendingAlertLevel.none) ...[
                  if (monthlyStatus.level != SpendingAlertLevel.none)
                    const SizedBox(height: 2),
                  _message('mingguan', weeklyStatus),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitsCard extends StatelessWidget {
  final SpendingLimitStatus monthlyStatus;
  final SpendingLimitStatus weeklyStatus;
  final bool showWeekly;
  final NumberFormat currency;
  final VoidCallback onEdit;
  final VoidCallback onOpenHistory;

  const _LimitsCard({
    required this.monthlyStatus,
    required this.weeklyStatus,
    required this.showWeekly,
    required this.currency,
    required this.onEdit,
    required this.onOpenHistory,
  });

  bool get _configured =>
      monthlyStatus.isConfigured || weeklyStatus.isConfigured;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
        boxShadow: cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.accentTint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  size: 17,
                  color: Color(0xFFB07D1A),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TText(
                  'Batas Pengeluaran',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                key: const Key('limit_history_button'),
                onPressed: onOpenHistory,
                icon: const Icon(Icons.history_rounded, size: 17),
                color: AppColors.textSecondary,
                tooltip: 'Riwayat batas pengeluaran',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.bg,
                  minimumSize: const Size(30, 30),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                key: const Key('edit_limits_button'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 17),
                color: AppColors.primary,
                tooltip: 'Atur batas pengeluaran',
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primaryTint,
                  minimumSize: const Size(30, 30),
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TText(
            'Hanya belanja kategori Makan yang dihitung.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          if (!_configured) ...[
            const SizedBox(height: 6),
            TText(
              'Tetapkan batas belanja makan mingguan dan bulanan untuk '
              'mendapat peringatan saat pengeluaran mendekati maksimal.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('set_limits_button'),
                onPressed: onEdit,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: TText('Atur Batas'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ] else ...[
            if (monthlyStatus.isConfigured)
              _LimitRow(
                label: 'Bulanan',
                status: monthlyStatus,
                currency: currency,
              ),
            if (showWeekly && weeklyStatus.isConfigured) ...[
              const SizedBox(height: 10),
              _LimitRow(
                label: 'Mingguan',
                status: weeklyStatus,
                currency: currency,
              ),
            ],
            if (weeklyStatus.isConfigured && !showWeekly) ...[
              const SizedBox(height: 6),
              TText(
                'Batas mingguan dipantau pada bulan berjalan.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.autorenew_rounded,
                  size: 13,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 4),
                Expanded(
                  child: TText(
                    'Batas otomatis berlaku lagi setiap minggu dan bulan.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const Key('open_limit_history_button'),
                onPressed: onOpenHistory,
                icon: const Icon(Icons.history_rounded, size: 16),
                label: TText('Riwayat Batas'),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LimitRow extends StatelessWidget {
  final String label;
  final SpendingLimitStatus status;
  final NumberFormat currency;

  const _LimitRow({
    required this.label,
    required this.status,
    required this.currency,
  });

  Color get _color => switch (status.level) {
    SpendingAlertLevel.none => AppColors.primary,
    SpendingAlertLevel.near => const Color(0xFFB07D1A),
    SpendingAlertLevel.exceeded => AppColors.expense,
  };

  String get _caption {
    switch (status.level) {
      case SpendingAlertLevel.exceeded:
        return 'Melewati batas ${currency.format(-status.remaining)}';
      case SpendingAlertLevel.near:
        return 'Mendekati batas • sisa ${currency.format(status.remaining)}';
      case SpendingAlertLevel.none:
        return 'Sisa batas ${currency.format(status.remaining)}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TText(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            TText(
              '${currency.format(status.spent)} / '
              '${currency.format(status.limit)}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: status.progress,
            minHeight: 6,
            backgroundColor: _color.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation<Color>(_color),
          ),
        ),
        const SizedBox(height: 4),
        TText(
          _caption,
          style: TextStyle(
            fontSize: 11,
            color: status.level == SpendingAlertLevel.none
                ? AppColors.textSecondary
                : _color,
            fontWeight: status.level == SpendingAlertLevel.none
                ? FontWeight.w500
                : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HistoryGroup {
  final String name;
  final List<Transaction> items;
  final double total;

  const _HistoryGroup({
    required this.name,
    required this.items,
    required this.total,
  });
}

/// Riwayat pengeluaran bulan ini yang disusun per kategori.
///
/// Setiap catatan menampilkan hari, tanggal, bulan, dan tahun pengeluaran.
class _HistorySection extends StatelessWidget {
  final List<_HistoryGroup> groups;
  final NumberFormat currency;

  const _HistorySection({required this.groups, required this.currency});

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: TText(
          'Belum ada pengeluaran bulan ini.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        children: [
          for (final group in groups)
            _HistoryGroupCard(group: group, currency: currency),
        ],
      ),
    );
  }
}

class _HistoryGroupCard extends StatelessWidget {
  final _HistoryGroup group;
  final NumberFormat currency;

  const _HistoryGroupCard({required this.group, required this.currency});

  @override
  Widget build(BuildContext context) {
    final category = categoryByName(group.name);

    return Container(
      key: Key('history_group_${group.name}'),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: cardShadow,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: category.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(category.icon, size: 18, color: category.color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TText(
                        group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      TText(
                        '${group.items.length} catatan',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TText(
                  currency.format(group.total),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: category.color,
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: AppColors.border),
          for (final tx in group.items)
            _HistoryRow(
              key: Key('history_tx_${tx.id}'),
              tx: tx,
              currency: currency,
            ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Transaction tx;
  final NumberFormat currency;

  const _HistoryRow({super.key, required this.tx, required this.currency});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 5),
            decoration: const BoxDecoration(
              color: AppColors.expense,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TText(
                  tx.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                TText(
                  fullDateTime(tx.date),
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
          TText(
            '-${currency.format(tx.amount)}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.expense,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final int count;
  final double total;
  final NumberFormat currency;

  const _SectionHeader({
    required this.icon,
    required this.color,
    required this.title,
    required this.count,
    required this.total,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          TText(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: TText(
              '$count',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const Spacer(),
          TText(
            currency.format(total),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Transaction tx;
  final NumberFormat currency;
  final VoidCallback onEdit;

  const _TransactionTile({
    required this.tx,
    required this.currency,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final groupName = tx.isIncome ? tx.category : expenseGroupOf(tx.category);
    final category = categoryByName(groupName);
    final amountColor = tx.isIncome ? AppColors.income : AppColors.expense;
    final subtitle = (tx.note != null && tx.note!.isNotEmpty)
        ? '$groupName • ${tx.note}'
        : groupName;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(category.icon, color: category.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TText(
                      tx.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    TText(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TText(
                    '${tx.isIncome ? '+' : '-'}${currency.format(tx.amount)}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: amountColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  TText(
                    shortDateTime(tx.date),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 2),
              IconButton(
                key: Key('edit_${tx.id}'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 17),
                color: AppColors.textSecondary,
                tooltip: 'Ubah transaksi',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 34,
                  height: 34,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  final String text;

  const _InlineEmpty({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: TText(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyState({required this.onAdd});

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
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.edit_note_rounded,
              color: AppColors.primary,
              size: 30,
            ),
          ),
          const SizedBox(height: 16),
          TText(
            'Belum ada catatan bulan ini',
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          TText(
            'Catat pemasukan atau pengeluaran pertamamu\nsupaya sisa saldo bulan ini terpantau.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            key: const Key('empty_add_button'),
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: TText('Catat Pengeluaran'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 46),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
          ),
        ],
      ),
    );
  }
}

sealed class _FeedItem {}

class _DateHeaderItem extends _FeedItem {
  final DateTime date;
  _DateHeaderItem(this.date);
}

class _TransactionItem extends _FeedItem {
  final Transaction transaction;
  _TransactionItem(this.transaction);
}
