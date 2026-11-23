import 'dart:convert';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/limit_period_record.dart';
import '../models/pocket.dart';
import '../models/spending_limits.dart';
import '../models/transaction.dart';

/// Penyimpanan lokal untuk transaksi, koreksi saldo, batas pengeluaran, dan
/// nama pengguna.
///
/// Di Android/iOS data disimpan lewat SharedPreferences. Saat aplikasi
/// dijalankan di browser, plugin `shared_preferences_web` otomatis memakai
/// `window.localStorage`, sehingga data tetap ada setelah halaman di-refresh.
class StorageService {
  static const _transactionKey = 'transactions';
  static const _budgetKey = 'monthly_budgets';
  static const _adjustmentKey = 'balance_adjustments';
  static const _limitKey = 'spending_limits';
  static const _limitHistoryKey = 'limit_period_history';
  static const _limitTrackingKey = 'limit_period_tracking_start';
  static const _userNameKey = 'user_name';
  static const _profileImageKey = 'profile_image';
  static const _pocketKey = 'pocket_balances';

  Future<List<Transaction>> loadTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_transactionKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    final items = list
        .map((e) => Transaction.fromJson(e as Map<String, dynamic>))
        .toList();
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  Future<void> saveTransactions(List<Transaction> transactions) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(transactions.map((t) => t.toJson()).toList());
    await prefs.setString(_transactionKey, raw);
  }

  /// Saldo awal per bulan dari versi lama, dengan key `yyyy-MM`.
  ///
  /// Hanya dipakai untuk migrasi: nominal saldo awal lama dipindahkan menjadi
  /// catatan pemasukan agar saldo bulanan sepenuhnya berasal dari uang yang
  /// dicatat pengguna.
  Future<Map<String, double>> loadLegacyBudgets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_budgetKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    );
  }

  /// Memindahkan saldo awal lama menjadi pemasukan "Saldo awal".
  ///
  /// Sisa saldo bulan yang sudah berjalan tidak berubah, tetapi saldo awal
  /// tidak lagi diisi manual. Data saldo lama langsung dihapus setelah
  /// dipindahkan sehingga migrasi hanya berjalan sekali.
  Future<List<Transaction>> migrateLegacyBudgets(
    List<Transaction> transactions,
  ) async {
    final budgets = await loadLegacyBudgets();
    if (budgets.isEmpty) return transactions;

    final additions = <Transaction>[];
    for (final entry in budgets.entries) {
      if (entry.value <= 0) continue;
      final parts = entry.key.split('-');
      final year = int.tryParse(parts.first) ?? DateTime.now().year;
      final month = parts.length > 1
          ? int.tryParse(parts[1]) ?? DateTime.now().month
          : DateTime.now().month;
      final exists = transactions.any(
        (tx) =>
            tx.isIncome &&
            tx.title == 'Saldo awal' &&
            tx.date.year == year &&
            tx.date.month == month,
      );
      if (exists) continue;
      additions.add(
        Transaction(
          id: 'saldo-awal-$year-${month.toString().padLeft(2, '0')}',
          title: 'Saldo awal',
          amount: entry.value,
          isIncome: true,
          date: DateTime(year, month, 1),
          note: 'Dipindahkan dari atur saldo bulanan',
          category: 'Lainnya',
        ),
      );
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_budgetKey);
    if (additions.isEmpty) return transactions;

    final merged = [...additions, ...transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    await saveTransactions(merged);
    return merged;
  }

  /// Koreksi sisa saldo per bulan (key `yyyy-MM`).
  ///
  /// Nilainya bisa positif (saldo ditambah) atau negatif (saldo dikurangi)
  /// tanpa mengubah catatan pemasukan maupun pengeluaran.
  Future<Map<String, double>> loadAdjustments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_adjustmentKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (key, value) => MapEntry(key, (value as num).toDouble()),
    );
  }

  Future<void> saveAdjustments(Map<String, double> adjustments) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_adjustmentKey, jsonEncode(adjustments));
  }

  /// Batas pengeluaran mingguan dan bulanan.
  Future<SpendingLimits> loadLimits() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_limitKey);
    if (raw == null || raw.isEmpty) return const SpendingLimits();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return SpendingLimits.fromJson(decoded);
  }

  Future<void> saveLimits(SpendingLimits limits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_limitKey, jsonEncode(limits.toJson()));
  }

  /// Riwayat periode batas pengeluaran yang sudah selesai (mingguan/bulanan).
  Future<List<LimitPeriodRecord>> loadLimitHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_limitHistoryKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final items =
          list
              .whereType<Map<String, dynamic>>()
              .map(LimitPeriodRecord.fromJson)
              .toList()
            ..sort((a, b) => b.end.compareTo(a.end));
      return items;
    } on FormatException {
      return [];
    }
  }

  Future<void> saveLimitHistory(List<LimitPeriodRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _limitHistoryKey,
      jsonEncode(records.map((r) => r.toJson()).toList()),
    );
  }

  /// Kapan mulai melacak riwayat batas pengeluaran.
  ///
  /// Dipakai agar periode lama yang belum punya batas tidak ikut diarsipkan.
  Future<DateTime?> loadLimitTrackingStart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_limitTrackingKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> saveLimitTrackingStart(DateTime? start) async {
    final prefs = await SharedPreferences.getInstance();
    if (start == null) {
      await prefs.remove(_limitTrackingKey);
      return;
    }
    await prefs.setString(_limitTrackingKey, start.toIso8601String());
  }

  Future<String?> loadUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
  }

  /// Foto profil disimpan sebagai teks Base64 agar tetap ada setelah aplikasi
  /// ditutup dan tidak bergantung pada lokasi file sementara.
  Future<Uint8List?> loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileImageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return null;
    }
  }

  /// Menyimpan foto profil. Kirim `null` untuk menghapus foto.
  Future<void> saveProfileImage(Uint8List? bytes) async {
    final prefs = await SharedPreferences.getInstance();
    if (bytes == null || bytes.isEmpty) {
      await prefs.remove(_profileImageKey);
      return;
    }
    await prefs.setString(_profileImageKey, base64Encode(bytes));
  }

  /// Memuat kantong/tabungan.
  ///
  /// Data lama berupa `Map<String, double>` (nama -> saldo) otomatis
  /// dimigrasikan ke daftar [Pocket] agar tidak hilang. Jika belum ada data,
  /// dikembalikan dua pocket bawaan.
  Future<List<Pocket>> loadPockets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pocketKey);
    if (raw == null || raw.isEmpty) return List<Pocket>.from(defaultPockets);

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        final items = decoded
            .whereType<Map<String, dynamic>>()
            .map(Pocket.fromJson)
            .toList();
        return items.isEmpty ? List<Pocket>.from(defaultPockets) : items;
      }
      if (decoded is Map) {
        // Migrasi format lama: { 'Dana Darurat': 250000.0, ... }
        final migrated = <Pocket>[];
        var index = 0;
        for (final entry in decoded.entries) {
          migrated.add(
            Pocket(
              id: 'pocket_${entry.key}',
              name: entry.key.toString(),
              icon: defaultPockets[index % defaultPockets.length].icon,
              color: AppPocketColors
                  .palette[index % AppPocketColors.palette.length],
              balance: (entry.value as num).toDouble(),
            ),
          );
          index++;
        }
        if (migrated.isEmpty) return List<Pocket>.from(defaultPockets);
        await savePockets(migrated);
        return migrated;
      }
    } on FormatException {
      return List<Pocket>.from(defaultPockets);
    }
    return List<Pocket>.from(defaultPockets);
  }

  Future<void> savePockets(List<Pocket> pockets) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pocketKey,
      jsonEncode(pockets.map((p) => p.toJson()).toList()),
    );
  }
}
