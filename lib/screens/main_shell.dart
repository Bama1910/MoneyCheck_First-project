import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../l10n/app_language.dart';
import '../l10n/translated_text.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../models/pocket.dart';
import '../models/spending_limits.dart';
import '../models/transaction.dart';
import '../models/transaction_receipt.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/receipt_sheet.dart';
import '../widgets/transfer_sheet.dart';
import 'add_transaction_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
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
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _storage.loadTransactions(),
      _storage.loadAdjustments(),
      _storage.loadLimits(),
      _storage.loadUserName(),
      _storage.loadProfileImage(),
      _storage.loadPockets(),
    ]);
    var items = results[0] as List<Transaction>;
    final adjustments = results[1] as Map<String, double>;
    final limits = results[2] as SpendingLimits;
    final savedName = results[3] as String?;
    final profileImage = results[4] as Uint8List?;
    final pockets = results[5] as List<Pocket>;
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
      _loading = false;
    });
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

  /// Total pengeluaran pada minggu berjalan (Senin–Minggu).
  double get _weekExpense {
    final now = DateTime.now();
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    final end = start.add(Duration(days: 7));
    return _transactions
        .where(
          (tx) =>
              !tx.isIncome && !tx.date.isBefore(start) && tx.date.isBefore(end),
        )
        .fold(0.0, (sum, tx) => sum + tx.amount);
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
    final note = (result.note != null && result.note!.trim().isNotEmpty)
        ? '${result.title} • ${result.note}'
        : result.title;
    await showReceiptSheet(
      context,
      TransactionReceipt(
        reference: TransactionReceipt.generateReference(),
        type: type,
        amount: result.amount,
        dateTime: DateTime.now(),
        source: result.isIncome ? result.category : 'Saldo Bulanan',
        destination: result.isIncome ? 'Saldo Bulanan' : result.category,
        note: note,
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

    await showReceiptSheet(
      context,
      TransactionReceipt(
        reference: TransactionReceipt.generateReference(),
        type: result.toPocket ? 'Pindah ke Tabungan' : 'Tarik dari Tabungan',
        amount: result.amount,
        dateTime: DateTime.now(),
        source: result.toPocket ? 'Sisa Saldo' : pocket.name,
        destination: result.toPocket ? pocket.name : 'Sisa Saldo',
        note: 'Sisa saldo kini ${_currency.format(_balance)} • '
            '${pocket.name} ${_currency.format(
              _pockets.firstWhere((p) => p.id == pocket.id).balance,
            )}',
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
      _selectedDate = DateUtils.dateOnly(DateTime.now());
    });
    await _persist();
    await _storage.savePockets(_pockets);
    await _storage.saveAdjustments(_adjustments);
    await _storage.saveLimits(_limits);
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
