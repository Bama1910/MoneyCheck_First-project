import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bahasa yang dipakai seluruh aplikasi.
///
/// Pilihan disimpan di SharedPreferences agar tetap dipakai saat aplikasi
/// dibuka kembali. Perubahan langsung memberi tahu [MyApp] supaya seluruh
/// widget dibangun ulang dengan terjemahan baru.
class AppLanguage extends ChangeNotifier {
  static const storageKey = 'app_locale';

  static final AppLanguage instance = AppLanguage._();

  AppLanguage._();

  Locale _locale = const Locale('id');

  Locale get locale => _locale;
  bool get isEnglish => _locale.languageCode == 'en';

  /// Locale yang dipakai DateFormat untuk tanggal dan bulan.
  String get dateLocale => isEnglish ? 'en_US' : 'id_ID';

  /// Locale yang dipakai NumberFormat untuk angka.
  String get numberLocale => isEnglish ? 'en_US' : 'id_ID';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);
    final loaded = saved == 'en' ? const Locale('en') : const Locale('id');
    if (loaded == _locale) return;
    _locale = loaded;
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode == 'en' ? 'en' : 'id';
    final next = Locale(code);
    if (next == _locale) return;
    _locale = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, code);
    notifyListeners();
  }

  /// Menerjemahkan teks antarmuka dari Bahasa Indonesia ke Bahasa Inggris.
  ///
  /// Teks yang tidak ada di kamus dikembalikan apa adanya, sehingga kalimat
  /// buatan pengguna tidak berubah.
  String translate(String source) {
    if (!isEnglish) return source;

    final exact = _translations[source];
    if (exact != null) return exact;

    var result = source;
    for (final entry in _patterns.entries) {
      result = result.replaceAll(entry.key, entry.value);
    }
    return result;
  }
}

/// Terjemahkan teks antarmuka sesuai bahasa aktif.
String t(String source) => AppLanguage.instance.translate(source);

/// NumberFormat mata uang yang mengikuti bahasa aktif.
NumberFormat appCurrency() => NumberFormat.currency(
      locale: AppLanguage.instance.numberLocale,
      symbol: 'Rp ',
      decimalDigits: 0,
    );

const Map<String, String> _translations = {
  // Nama aplikasi dan navigasi
  'MoneyCheck': 'MoneyCheck',
  'MoneyCheck • v2.0.0': 'MoneyCheck • v2.0.0',
  'Catatan uang bulan ini': 'This month’s money notes',
  'Beranda': 'Home',
  'Hari ini': 'Today',
  'Kemarin': 'Yesterday',
  'Riwayat': 'History',
  'Statistik': 'Statistics',
  'Profil': 'Profile',
  'Detail': 'Details',
  'Lihat Detail': 'View Details',
  'Tutup': 'Close',
  'Selesai': 'Done',
  'Batal': 'Cancel',
  'Hapus': 'Delete',
  'Simpan': 'Save',
  'Ubah': 'Edit',

  // Saldo dan transaksi
  'Sisa Saldo': 'Remaining Balance',
  'Edit Sisa Saldo': 'Edit Remaining Balance',
  'Edit sisa saldo': 'Edit remaining balance',
  'Disesuaikan lewat edit saldo': 'Adjusted via balance edit',
  'Catat pemasukan untuk memulai': 'Record income to get started',
  'Catat Pengeluaran': 'Record Expense',
  'Catat Pemasukan': 'Record Income',
  'Ubah Pengeluaran': 'Edit Expense',
  'Ubah Pemasukan': 'Edit Income',
  'Ubah transaksi': 'Edit transaction',
  'Daftar Pengeluaran': 'Expense List',
  'Daftar Pemasukan': 'Income List',
  'Belum ada catatan bulan ini': 'No records this month',
  'Belum ada pengeluaran bulan ini.': 'No expenses this month.',
  'Belum ada pemasukan bulan ini.': 'No income this month.',
  'Belum ada uang masuk bulan ini': 'No income this month',
  'Belum ada data untuk ditampilkan.': 'No data to display.',
  'Catat pemasukan atau pengeluaran pertamamu\nsupaya sisa saldo bulan ini terpantau.':
      'Record your first income or expense\nto track this month’s remaining balance.',
  'Uang Masuk': 'Money In',
  'Uang Keluar': 'Money Out',
  'Masuk': 'In',
  'Keluar': 'Out',
  'Pemasukan': 'Income',
  'Pengeluaran': 'Expense',
  'Pindahkan': 'Transfer',
  'Pindahkan Saldo': 'Transfer Balance',
  'Pindahkan ke Tabungan': 'Moved to Savings',
  'Tarik dari Tabungan': 'Withdrawn from Savings',
  'Ke Tabungan': 'To Savings',
  'Ke Saldo': 'To Balance',
  'Tabungan / Pockets': 'Savings / Pockets',
  'Tabungan Tujuan': 'Destination savings',
  'Total tabungan': 'Total savings',
  'Nominal': 'Amount',
  'Sisa Saldo kini': 'Balance is now',
  'Transaksi': 'Transactions',
  'Pengeluaran Dicatat': 'Expense Recorded',
  'Pengeluaran Diubah': 'Expense Updated',
  'Pemasukan Dicatat': 'Income Recorded',
  'Pemasukan Diubah': 'Income Updated',
  'Berhasil Dicatat': 'Recorded Successfully',
  'Hapus transaksi?': 'Delete transaction?',
  'Saldo Bulanan': 'Monthly Balance',
  'Judul catatan': 'Note title',
  'Contoh: Makan siang': 'Example: Lunch',
  'Judul wajib diisi': 'Title is required',
  'Nominal wajib diisi': 'Amount is required',
  'Nominal tidak valid': 'Invalid amount',
  'Tanggal': 'Date',
  'Catatan (opsional)': 'Note (optional)',
  'Catatan': 'Note',
  'Kelompok Pengeluaran': 'Expense Category',
  'Kelompok: makan, gaya hidup, hiburan, dan lainnya.':
      'Groups: food, lifestyle, entertainment, and others.',
  'Pengeluaran akan mengurangi sisa saldo bulan ini.':
      'Expenses will reduce this month’s remaining balance.',
  'Uang masuk akan menambah sisa saldo.':
      'Income will increase the remaining balance.',
  'Melebihi saldo': 'Exceeds balance',
  'Simpan Catatan': 'Save Note',
  'Simpan Perubahan': 'Save Changes',

  // Batas pengeluaran
  'Batas Pengeluaran': 'Spending Limits',
  'Atur Batas': 'Set Limits',
  'Atur batas pengeluaran': 'Set spending limits',
  'Batas mingguan': 'Weekly limit',
  'Batas bulanan': 'Monthly limit',
  'Bulanan': 'Monthly',
  'Mingguan': 'Weekly',
  'Contoh: 500.000': 'Example: 500.000',
  'Contoh: 3.000.000': 'Example: 3.000.000',
  'Pengingat mingguan & bulanan': 'Weekly & monthly reminders',
  'Tetapkan batas mingguan dan bulanan untuk mendapat peringatan saat pengeluaran mendekati maksimal.':
      'Set weekly and monthly limits to get alerts when spending approaches the maximum.',
  'Peringatan muncul saat pengeluaran mencapai 80% dari batas. Batas dipakai ulang otomatis setiap minggu/bulan; kosongkan kolom untuk menonaktifkan.':
      'Alerts appear when spending reaches 80% of the limit. Limits renew automatically each week/month; leave a field empty to disable.',
  'Pengingat hanya menghitung belanja kategori Makan. Peringatan muncul saat mencapai 80% dari batas, dan batas dipakai ulang otomatis setiap minggu/bulan. Kosongkan kolom untuk menonaktifkan.':
      'The reminder only counts Food category spending. Alerts appear at 80% of the limit, and limits renew automatically each week/month. Leave a field empty to disable.',
  'Hanya belanja kategori Makan yang dihitung.':
      'Only Food category spending is counted.',
  'Tetapkan batas belanja makan mingguan dan bulanan untuk mendapat peringatan saat pengeluaran mendekati maksimal.':
      'Set weekly and monthly food spending limits to get alerts when spending approaches the maximum.',
  'Pengingat belanja makan': 'Food spending reminders',
  'Batas otomatis berlaku lagi setiap minggu dan bulan.':
      'Limits automatically renew every week and month.',
  'Batas mingguan dipantau pada bulan berjalan.':
      'Weekly limit is tracked in the current month.',
  'Simpan Batas': 'Save Limits',
  'Batas pengeluaran diperbarui': 'Spending limits updated',
  'Pengingat batas pengeluaran dinonaktifkan':
      'Spending limit reminders disabled',
  'Pengeluaran mendekati batas': 'Spending is near the limit',
  'Pengeluaran melewati batas': 'Spending exceeded the limit',
  'Riwayat Batas Pengeluaran': 'Spending Limit History',
  'Riwayat Batas': 'Limit History',
  'Periode berjalan': 'Current period',
  'Berjalan': 'In progress',
  'Aman': 'Safe',
  'Mendekati': 'Near',
  'Melewati': 'Exceeded',
  'Belum ada riwayat batas': 'No limit history yet',
  'Riwayat akan muncul setelah satu minggu atau bulan selesai.':
      'History appears after a week or month ends.',

  // Edit sisa saldo
  'Simpan Koreksi': 'Save Adjustment',
  'Sisa saldo wajib diisi': 'Remaining balance is required',
  'Sisa saldo yang benar saat ini': 'Correct remaining balance now',
  'Masukkan sisa saldo yang seharusnya. Selisihnya dicatat sebagai koreksi tanpa mengubah catatan pemasukan atau pengeluaran.':
      'Enter the correct remaining balance. The difference is recorded as an adjustment without changing income or expense records.',

  // Beranda dan statistik
  'Pengeluaran per Kategori': 'Expenses by Category',
  'Terpakai': 'Used',
  'Koreksi saldo': 'Balance adjustment',
  'Jumlah catatan': 'Total notes',
  'Jumlah pengeluaran': 'Total expenses',
  'Jumlah uang masuk': 'Total income',
  'Rata-rata per hari': 'Daily average',
  'Tren 6 Bulan': '6-Month Trend',
  'Sumber Pemasukan': 'Income Sources',
  'Belum ada riwayat': 'No history yet',
  'Catatan pengeluaran dan pemasukan akan muncul di sini.':
      'Expense and income records will appear here.',
  'Semua pengeluaran & pemasukan': 'All expenses & income',
  'Semua': 'All',

  // Profil
  'Pengelola uang bulanan': 'Monthly money manager',
  'Lokal': 'Local',
  'Ubah Nama': 'Edit Name',
  'Nama': 'Name',
  'Contoh: Andi': 'Example: Alex',
  'Nama tidak boleh kosong': 'Name cannot be empty',
  'Nama berhasil diperbarui': 'Name updated',
  'Unggah Foto Profil': 'Upload Profile Photo',
  'Ubah Foto Profil': 'Change Profile Photo',
  'Hapus Foto Profil': 'Remove Profile Photo',
  'Foto profil diperbarui': 'Profile photo updated',
  'Foto profil dihapus': 'Profile photo removed',
  'Gagal membuka galeri. Coba lagi.': 'Could not open the gallery. Try again.',
  'Kembali ke Beranda': 'Back to Home',
  'Hapus Semua Data': 'Delete All Data',
  'Hapus semua data?': 'Delete all data?',
  'Seluruh catatan transaksi, koreksi saldo, batas pengeluaran, dan nama profil akan dihapus permanen dan tidak bisa dikembalikan.':
      'All transaction records, balance adjustments, spending limits, and profile name will be permanently deleted and cannot be restored.',
  'Semua data telah dihapus': 'All data has been deleted',
  'Tentang Aplikasi': 'About',
  'Aplikasi sederhana untuk mencatat uang masuk dan keluar bulanan. Setiap uang masuk menambah saldo, lalu pengeluaran akan menguranginya secara otomatis.\n\nSemua data disimpan secara lokal di perangkat Anda dan tidak dikirim ke mana pun.':
      'A simple app for tracking monthly income and expenses. Every income increases the balance, and expenses reduce it automatically.\n\nAll data is stored locally on your device and is never sent anywhere.',
  'Bahasa': 'Language',
  'Pilih bahasa antarmuka': 'Choose interface language',
  'Bahasa Indonesia': 'Indonesian',
  'English': 'English',
  'Bahasa diperbarui': 'Language updated',

  // Toast ringkasan transaksi
  'untuk kategori': 'for',
  'dari kategori': 'from',
  'ke': 'to',
  'dari': 'from',

  // Struk
  'Jenis': 'Type',
  'Tanggal & Waktu': 'Date & Time',
  'ID Referensi': 'Reference ID',
  'Dari': 'From',
  'Untuk': 'To',
  'Status': 'Status',
  'Berhasil': 'Success',

  // Kategori
  'Gaji': 'Salary',
  'Bonus': 'Bonus',
  'Investasi': 'Investment',
  'Makan': 'Food',
  'Makan & Minum': 'Food & Drinks',
  'Gaya Hidup': 'Lifestyle',
  'Hiburan': 'Entertainment',
  'Transportasi': 'Transportation',
  'Kebutuhan': 'Needs',
  'Lainnya': 'Other',
  'Belanja': 'Shopping',
  'Tagihan': 'Bills',
  'Kesehatan': 'Health',
  'Pendidikan': 'Education',
  'Saldo awal': 'Initial balance',
  'Dipindahkan dari atur saldo bulanan': 'Migrated from monthly balance setup',
};

/// Pola untuk kalimat dinamis yang memuat angka, nama, atau nominal.
const Map<String, String> _patterns = {
  'Halo, ': 'Hello, ',
  'Dari uang masuk ': 'From income ',
  'Koreksi saldo: ': 'Balance adjustment: ',
  'Koreksi saldo ': 'Balance adjustment ',
  'Saldo saat ini: ': 'Current balance: ',
  'Sisa saldo jadi ': 'Balance becomes ',
  'Melebihi saldo: ': 'Exceeds balance: ',
  'Melebihi saldo': 'Exceeds balance',
  'Terpakai ': 'Used ',
  'Lewat ': 'Over ',
  'Yakin ingin menghapus ': 'Delete ',
  '" berhasil dihapus': '" deleted',
  ' berhasil dihapus': ' deleted',
  'Hari ini • ': 'Today • ',
  'Kemarin • ': 'Yesterday • ',
  ' catatan': ' notes',
  ' transaksi': ' transactions',
  'Batas pengeluaran ': 'Spending limit ',
  ' terlampaui ': ' exceeded by ',
  'Pengeluaran bulanan sudah ': 'Monthly spending is ',
  'Pengeluaran mingguan sudah ': 'Weekly spending is ',
  'Batas belanja makan ': 'Food spending limit ',
  'Belanja makan ': 'Food spending ',
  ' sudah ': ' is ',
  '% dari batas. ': '% of the limit. ',
  'Mendekati batas • sisa ': 'Near limit, remaining ',
  'Melewati batas ': 'Over limit by ',
  'Sisa batas ': 'Remaining limit ',
  'Sisa ': 'Remaining ',
  'bulanan': 'monthly',
  'mingguan': 'weekly',
};
