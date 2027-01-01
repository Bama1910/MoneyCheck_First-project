import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/limit_period_record.dart';
import '../models/pocket.dart';
import '../models/spending_limits.dart';
import '../models/transaction.dart';
import '../models/transaction_category.dart';
import '../models/transaction_receipt.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_toast.dart';
import '../widgets/transfer_sheet.dart';
import 'add_transaction_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'limit_history_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final StorageService _storage = StorageService();
  final NumberFormat _currency = appCurrency();

  List<Transaction> _transactions = [];
  Map<String, double> _adjustments = {};
  List<Pocket> _pockets = List<Pocket>.from(defaultPockets);
  SpendingLimits _limits = SpendingLimits();
  List<LimitPeriodRecord> _limitHistory = [];
  DateTime? _limitTrackingStart;
  String _userName = 'Pengguna';
  Uint8List? _profileImage;
  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  DateTime _trackedToday = DateTime.now();
  Timer? _periodTimer;
  bool _loading = true;
  int _index = 0;

  /// Bulan yang sedang dilihat, mengikuti tanggal yang dipilih.
  DateTime get _month => DateTime(_selectedDate.year, _selectedDate.month);

  String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedulePeriodTick();
    _load();
  }

  @override
  void dispose() {
    _periodTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Saat aplikasi dibuka kembali setelah lama di latar belakang, pastikan
      // minggu/bulan baru langsung memakai hitungan dari nol.
      _handlePeriodBoundary();
      _schedulePeriodTick();
    }
  }

  /// Menjadwalkan pembaruan tepat setelah tengah malam.
  ///
  /// Timer ini membuat pemakaian batas mingguan/bulanan otomatis kembali ke
  /// nol saat periode baru dimulai, tanpa perlu mengisi ulang batas.
  void _schedulePeriodTick() {
    _periodTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _periodTimer = Timer(
      nextMidnight.difference(now) + Duration(seconds: 1),
      () {
        _handlePeriodBoundary();
        _schedulePeriodTick();
      },
    );
  }

  /// Menyesuaikan tampilan ketika tanggal berganti.
  ///
  /// Batas pengeluaran tidak diubah. Jika pengguna sedang melihat bulan
  /// berjalan, tampilan ikut pindah ke bulan baru sehingga peringatan bulanan
  /// dimulai dari awal lagi.
  void _handlePeriodBoundary() {
    if (!mounted) return;
    final now = DateTime.now();
    final wasViewingCurrentMonth =
        _month.year == _trackedToday.year &&
        _month.month == _trackedToday.month;
    final monthChanged =
        now.year != _trackedToday.year || now.month != _trackedToday.month;
    setState(() {
      if (wasViewingCurrentMonth && monthChanged) {
        _selectedDate = DateUtils.dateOnly(now);
      }
      _trackedToday = now;
    });
    // Arsipkan periode yang baru saja selesai agar pengingat kembali ke nol
    // tetapi riwayatnya tetap tersimpan.
    _syncLimitHistory();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _storage.loadTransactions(),
      _storage.loadAdjustments(),
      _storage.loadLimits(),
      _storage.loadUserName(),
      _storage.loadProfileImage(),
      _storage.loadPockets(),
      _storage.loadLimitHistory(),
      _storage.loadLimitTrackingStart(),
    ]);
    var items = results[0] as List<Transaction>;
    final adjustments = results[1] as Map<String, double>;
    final limits = results[2] as SpendingLimits;
    final savedName = results[3] as String?;
    final profileImage = results[4] as Uint8List?;
    final pockets = results[5] as List<Pocket>;
    final limitHistory = results[6] as List<LimitPeriodRecord>;
    final limitTrackingStart = results[7] as DateTime?;
    // Saldo awal versi lama dipindahkan menjadi catatan pemasukan supaya
    // saldo bulanan hanya berasal dari uang yang dicatat pengguna.
    items = await _storage.migrateLegacyBudgets(items);
    if (!mounted) return;
    setState(() {
      _transactions = items;
      _adjustments = adjustments;
      _limits = limits;
      _userName = (savedName == null || savedName.trim().isEmpty)
          ? 'Pengguna'
          : savedName;
      _profileImage = profileImage;
      _pockets = pockets;
      _limitHistory = limitHistory;
      _limitTrackingStart = limitTrackingStart;
      _loading = false;
    });
    // Lengkapi arsip periode yang terlewat saat aplikasi tidak dibuka.
    await _syncLimitHistory();
  }

  List<Transaction> get _monthTransactions => _transactions
      .where(
        (tx) => tx.date.year == _month.year && tx.date.month == _month.month,
      )
      .toList();

  double get _adjustment => _adjustments[_monthKey(_month)] ?? 0;

  double get _income => _monthTransactions
      .where((tx) => tx.isIncome)
      .fold(0.0, (sum, tx) => sum + tx.amount);

  double get _expense => _monthTransactions
      .where((tx) => !tx.isIncome)
      .fold(0.0, (sum, tx) => sum + tx.amount);

  /// Apakah bulan yang dipilih adalah bulan berjalan.
  bool get _isCurrentMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  /// Total belanja **makan** pada minggu berjalan (Senin–Minggu).
  ///
  /// Pengingat batas hanya memantau kategori Makan; kategori lain (gaya hidup,
  /// hiburan, transportasi, kebutuhan, lainnya) tidak dihitung.
  double get _weekExpense {
    final start = _weekStartOf(DateTime.now());
    return _foodExpenseBetween(start, start.add(const Duration(days: 7)));
  }

  /// Awal minggu (Senin) untuk [date].
  DateTime _weekStartOf(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  /// Awal bulan untuk [date].
  DateTime _monthStartOf(DateTime date) => DateTime(date.year, date.month);

  /// Total belanja **makan** pada rentang [start] (inklusif) sampai [end]
  /// (eksklusif).
  ///
  /// Hanya kategori Makan (termasuk kategori lama "Makan & Minum") yang
  /// dihitung, sesuai pengingat batas belanja makan.
  double _foodExpenseBetween(DateTime start, DateTime end) {
    return _transactions
        .where(
          (tx) =>
              !tx.isIncome &&
              expenseGroupOf(tx.category) == 'Makan' &&
              !tx.date.isBefore(start) &&
              tx.date.isBefore(end),
        )
        .fold(0.0, (sum, tx) => sum + tx.amount);
  }

  /// Total belanja makan pada bulan yang sedang dilihat.
  double get _foodExpense =>
      _foodExpenseBetween(_month, DateTime(_month.year, _month.month + 1));

  /// Menyimpan periode batas pengeluaran yang sudah selesai ke riwayat.
  ///
  /// Pemakaian periode berjalan selalu dihitung ulang dari transaksi, jadi
  /// otomatis kembali ke nol ketika minggu/bulan baru dimulai. Fungsi ini
  /// mengarsipkan periode yang sudah lewat agar hasilnya bisa dilihat di
  /// halaman Riwayat Batas Pengeluaran.
  Future<void> _syncLimitHistory() async {
    if (!_limits.isConfigured) return;

    final now = DateTime.now();
    final weekStart = _weekStartOf(now);
    final monthStart = _monthStartOf(now);

    final DateTime tracking;
    if (_limitTrackingStart == null) {
      // Mulai melacak dari periode berjalan (yang paling akhir dari awal
      // minggu/bulan). Periode sebelum fitur ini aktif tidak diarsipkan agar
      // tidak menampilkan data yang menyesatkan.
      tracking = weekStart.isAfter(monthStart) ? weekStart : monthStart;
      _limitTrackingStart = tracking;
      await _storage.saveLimitTrackingStart(tracking);
    } else {
      tracking = _limitTrackingStart!;
    }

    final existing = _limitHistory.map((record) => record.id).toSet();
    final additions = <LimitPeriodRecord>[];

    if (_limits.hasMonthly) {
      var cursor = DateTime(tracking.year, tracking.month);
      while (cursor.isBefore(monthStart)) {
        final end = DateTime(cursor.year, cursor.month + 1);
        final id =
            'monthly-${cursor.year}-'
            '${cursor.month.toString().padLeft(2, '0')}';
        if (!existing.contains(id)) {
          additions.add(
            LimitPeriodRecord(
              id: id,
              type: LimitPeriodType.monthly,
              start: cursor,
              end: end,
              limit: _limits.monthly,
              spent: _foodExpenseBetween(cursor, end),
              archivedAt: now,
            ),
          );
        }
        cursor = end;
      }
    }

    if (_limits.hasWeekly) {
      var cursor = _weekStartOf(tracking);
      while (cursor.isBefore(weekStart)) {
        final end = cursor.add(const Duration(days: 7));
        final id =
            'weekly-${cursor.year}-'
            '${cursor.month.toString().padLeft(2, '0')}-'
            '${cursor.day.toString().padLeft(2, '0')}';
        if (!existing.contains(id)) {
          additions.add(
            LimitPeriodRecord(
              id: id,
              type: LimitPeriodType.weekly,
              start: cursor,
              end: end,
              limit: _limits.weekly,
              spent: _foodExpenseBetween(cursor, end),
              archivedAt: now,
            ),
          );
        }
        cursor = end;
      }
    }

    if (additions.isEmpty) return;
    final merged = [..._limitHistory, ...additions]
      ..sort((a, b) => b.end.compareTo(a.end));
    if (!mounted) return;
    setState(() => _limitHistory = merged);
    await _storage.saveLimitHistory(merged);
  }

  /// Sisa saldo bulan ini: uang masuk - pengeluaran + koreksi.
  ///
  /// Saldo awal tidak lagi diisi manual; uang yang dicatat sebagai pemasukan
  /// otomatis menjadi saldo bulan ini.
  double get _balance => _income - _expense + _adjustment;

  Future<void> _persist() => _storage.saveTransactions(_transactions);

  /// Mengoreksi sisa saldo bulan ini ke nominal [target].
  ///
  /// Selisihnya disimpan sebagai penyesuaian, jadi catatan pemasukan dan
  /// pengeluaran tetap utuh.
  Future<void> _adjustBalance(double target) async {
    final key = _monthKey(_month);
    final delta = target - _balance;
    setState(() {
      _adjustments = {..._adjustments, key: (_adjustments[key] ?? 0) + delta};
    });
    await _storage.saveAdjustments(_adjustments);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: TText('Sisa saldo dikoreksi ke ${_currency.format(target)}'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// Menyimpan batas pengeluaran mingguan & bulanan.
  Future<void> _updateLimits(SpendingLimits limits) async {
    setState(() => _limits = limits);
    await _storage.saveLimits(limits);
    if (limits.isConfigured) {
      // Saat batas pertama kali diaktifkan, mulai lacak periode berjalan.
      await _syncLimitHistory();
    } else {
      // Saat pengingat dimatikan, jangan arsipkan celah periode tanpa batas.
      _limitTrackingStart = null;
      await _storage.saveLimitTrackingStart(null);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: TText(
          limits.isConfigured
              ? 'Batas pengeluaran diperbarui'
              : 'Pengingat batas pengeluaran dinonaktifkan',
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  /// Membuka halaman riwayat batas pengeluaran.
  Future<void> _openLimitHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LimitHistoryScreen(
          records: _limitHistory,
          transactions: _transactions,
          limits: _limits,
          currency: _currency,
        ),
      ),
    );
  }

  /// Berpindah bulan dengan mempertahankan tanggal yang dipilih.
  ///
  /// Jika tanggal tersebut tidak ada di bulan tujuan (misalnya 31), tanggal
  /// disesuaikan ke hari terakhir bulan itu.
  void _changeMonth(int delta) {
    setState(() {
      final target = DateTime(_selectedDate.year, _selectedDate.month + delta);
      final lastDay = DateUtils.getDaysInMonth(target.year, target.month);
      _selectedDate = DateTime(
        target.year,
        target.month,
        _selectedDate.day > lastDay ? lastDay : _selectedDate.day,
      );
    });
  }

  /// Mengganti tanggal yang ditampilkan lewat kalender.
  ///
  /// Tampilan bulan ikut berpindah bila tanggal yang dipilih berada di bulan
  /// lain.
  void _changeDate(DateTime date) {
    setState(() => _selectedDate = DateUtils.dateOnly(date));
  }

  Future<void> _updateName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    setState(() => _userName = trimmed);
    await _storage.saveUserName(trimmed);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: TText('Nama berhasil diperbarui')));
  }

  /// Membuka galeri untuk memilih foto profil baru.
  ///
  /// Gambar diperkecil ke maksimal 512 px agar hemat penyimpanan lokal.
  Future<void> _pickProfileImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) return;
      setState(() => _profileImage = bytes);
      await _storage.saveProfileImage(bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: TText('Foto profil diperbarui')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: TText('Gagal membuka galeri. Coba lagi.')),
      );
    }
  }

  Future<void> _removeProfileImage() async {
    setState(() => _profileImage = null);
    await _storage.saveProfileImage(null);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: TText('Foto profil dihapus')));
  }

  Future<void> _openForm({Transaction? existing, bool? isIncome}) async {
    final result = await Navigator.of(context).push<Transaction>(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          existing: existing,
          initialIsIncome: isIncome,
          currentBalance: _balance,
        ),
      ),
    );
    if (result == null) return;
    setState(() {
      if (existing == null) {
        _transactions = [result, ..._transactions];
      } else {
        _transactions = _transactions
            .map((tx) => tx.id == existing.id ? result : tx)
            .toList();
      }
      _transactions.sort((a, b) => b.date.compareTo(a.date));
      // Tampilkan bulan dari catatan yang baru disimpan.
      _selectedDate = DateUtils.dateOnly(result.date);
    });
    await _persist();
    if (!mounted) return;

    final isEdit = existing != null;
    final type = isEdit
        ? (result.isIncome ? 'Pemasukan Diubah' : 'Pengeluaran Diubah')
        : (result.isIncome ? 'Pemasukan Dicatat' : 'Pengeluaran Dicatat');
    final categoryName = result.isIncome
        ? result.category
        : expenseGroupOf(result.category);
    final category = categoryByName(categoryName);
    final note = (result.note != null && result.note!.trim().isNotEmpty)
        ? '${result.title} • ${result.note}'
        : result.title;
    // Toast ringkas di bawah layar; struk lengkap tetap bisa dibuka lewat
    // tombol "Lihat Detail" pada toast.
    showTransactionToast(
      context,
      TransactionReceipt(
        reference: TransactionReceipt.generateReference(),
        type: type,
        amount: result.amount,
        dateTime: DateTime.now(),
        source: result.isIncome ? categoryName : 'Saldo Bulanan',
        destination: result.isIncome ? 'Saldo Bulanan' : categoryName,
        note: note,
        icon: category.icon,
        accentColor: category.color,
        target: categoryName,
        targetKind: result.isIncome
            ? ReceiptTargetKind.incomeCategory
            : ReceiptTargetKind.expenseCategory,
      ),
    );
  }

  /// Membuka bottom-sheet pindah saldo dan langsung menerapkan perubahannya.
  ///
  /// Saldo pocket disimpan terpisah; agar Sisa Saldo bulanan langsung
  /// bertambah/berkurang, selisihnya dicatat sebagai koreksi (bukan transaksi
  /// pengeluaran/pemasukan), sehingga Riwayat & Statistik tidak berubah.
  Future<void> _openTransfer() async {
    final result = await showModalBottomSheet<TransferResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x80102743),
      builder: (_) => TransferSheet(
        balance: _balance,
        pockets: _pockets,
        currency: _currency,
      ),
    );
    if (result == null || !mounted) return;

    final pocket = result.pocket;
    final deltaBalance = result.toPocket ? -result.amount : result.amount;
    final deltaPocket = result.toPocket ? result.amount : -result.amount;
    final key = _monthKey(_month);

    setState(() {
      _adjustments = {
        ..._adjustments,
        key: (_adjustments[key] ?? 0) + deltaBalance,
      };
      _pockets = _pockets
          .map(
            (p) => p.id == pocket.id
                ? p.copyWith(balance: p.balance + deltaPocket)
                : p,
          )
          .toList();
    });
    await Future.wait([
      _storage.saveAdjustments(_adjustments),
      _storage.savePockets(_pockets),
    ]);
    if (!mounted) return;

    final updatedPocket = _pockets.firstWhere(
      (p) => p.id == pocket.id,
      orElse: () => pocket.copyWith(balance: pocket.balance + deltaPocket),
    );
    showTransactionToast(
      context,
      TransactionReceipt(
        reference: TransactionReceipt.generateReference(),
        type: result.toPocket ? 'Pindah ke Tabungan' : 'Tarik dari Tabungan',
        amount: result.amount,
        dateTime: DateTime.now(),
        source: result.toPocket ? 'Sisa Saldo' : updatedPocket.name,
        destination: result.toPocket ? updatedPocket.name : 'Sisa Saldo',
        note: 'Sisa saldo kini ${_currency.format(_balance)} • '
            '${updatedPocket.name} ${_currency.format(updatedPocket.balance)}',
        icon: updatedPocket.icon,
        accentColor: updatedPocket.color,
        target: updatedPocket.name,
        targetKind: result.toPocket
            ? ReceiptTargetKind.toPocket
            : ReceiptTargetKind.fromPocket,
      ),
    );
  }

  Future<void> _delete(Transaction tx) async {
    setState(() {
      _transactions = _transactions.where((item) => item.id != tx.id).toList();
    });
    await _persist();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: TText('"${tx.title}" berhasil dihapus')));
  }

  Future<void> _resetData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: TText('Hapus semua data?'),
        content: TText(
          'Seluruh catatan transaksi, koreksi saldo, batas pengeluaran, dan '
          'nama profil akan dihapus permanen dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: TText('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.expense,
              minimumSize: Size(0, 40),
            ),
            child: TText('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _transactions = [];
      _adjustments = {};
      _limits = SpendingLimits();
      _userName = 'Pengguna';
      _profileImage = null;
      _pockets = List<Pocket>.from(defaultPockets);
      _limitHistory = [];
      _limitTrackingStart = null;
      _selectedDate = DateUtils.dateOnly(DateTime.now());
    });
    await _persist();
    await _storage.savePockets(_pockets);
    await _storage.saveAdjustments(_adjustments);
    await _storage.saveLimits(_limits);
    await _storage.saveLimitHistory(const []);
    await _storage.saveLimitTrackingStart(null);
    await _storage.saveUserName(_userName);
    await _storage.saveProfileImage(null);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: TText('Semua data telah dihapus')));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            transactions: _monthTransactions,
            month: _month,
            selectedDate: _selectedDate,
            adjustment: _adjustment,
            income: _income,
            expense: _expense,
            foodExpense: _foodExpense,
            balance: _balance,
            userName: _userName,
            profileImage: _profileImage,
            onAddIncome: () => _openForm(isIncome: true),
            onAddExpense: () => _openForm(isIncome: false),
            onEdit: (tx) => _openForm(existing: tx),
            onDelete: _delete,
            onMonthChanged: _changeMonth,
            onDateChanged: _changeDate,
            onOpenStats: () => setState(() => _index = 2),
            onOpenProfile: () => setState(() => _index = 3),
            onRefresh: _load,
            onAdjustBalance: _adjustBalance,
            weeklyExpense: _isCurrentMonth ? _weekExpense : 0,
            showWeekly: _isCurrentMonth,
            limits: _limits,
            onUpdateLimits: _updateLimits,
            onOpenLimitHistory: _openLimitHistory,
            pockets: _pockets,
            onTransfer: _openTransfer,
          ),
          HistoryScreen(transactions: _transactions, onRefresh: _load),
          StatisticsScreen(
            transactions: _transactions,
            adjustments: _adjustments,
            month: _month,
            onMonthChanged: _changeMonth,
          ),
          ProfileScreen(
            transactions: _transactions,
            userName: _userName,
            profileImage: _profileImage,
            onChangeName: _updateName,
            onPickPhoto: _pickProfileImage,
            onRemovePhoto: _removeProfileImage,
            onOpenHome: () => setState(() => _index = 0),
            onReset: _resetData,
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (value) => setState(() => _index = value),
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: t('Beranda'),
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history_rounded),
              label: t('Riwayat'),
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: t('Statistik'),
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: t('Profil'),
            ),
          ],
        ),
      ),
    );
  }
}
