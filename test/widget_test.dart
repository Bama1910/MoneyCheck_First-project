import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';

String _monthKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}';

/// PNG transparan 1×1 untuk menguji tampilan foto profil.
const String _tinyProfileImage =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

Map<String, dynamic> _tx({
  required String id,
  required String title,
  required double amount,
  required bool isIncome,
  String category = 'Lainnya',
  String? note,
}) {
  return {
    'id': id,
    'title': title,
    'amount': amount,
    'isIncome': isIncome,
    'date': DateTime.now().toIso8601String(),
    'note': note,
    'category': category,
  };
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);
  });

  void useTallScreen(WidgetTester tester) {
    tester.view.physicalSize = Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Beranda kosong menampilkan ringkasan bulanan', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Halo, Pengguna 👋'), findsOneWidget);
    expect(find.text('Sisa Saldo'), findsOneWidget);
    expect(find.text('Catat pemasukan untuk memulai'), findsOneWidget);
    expect(find.text('Edit Sisa Saldo'), findsOneWidget);

    // Label & nominal "Uang Masuk" / "Uang Keluar" di kartu saldo putih.
    expect(
      tester.widget<Text>(find.text('Uang Masuk')).style?.color,
      Colors.white,
    );
    expect(
      tester.widget<Text>(find.text('Uang Keluar')).style?.color,
      Colors.white,
    );
    expect(find.text('Pengeluaran per Kategori'), findsOneWidget);
    expect(find.text('Belum ada catatan bulan ini'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
  });

  testWidgets('Edit sisa saldo menyimpan koreksi tanpa mengubah transaksi', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('set_balance_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('set_balance_sheet')), findsOneWidget);
    expect(find.text('Edit Sisa Saldo'), findsWidgets);

    await tester.enterText(
      find.byKey(Key('balance_amount_field')),
      '1000000',
    );
    await tester.pump();
    await tester.tap(find.byKey(Key('save_balance_button')));
    await tester.pumpAndSettle();

    expect(find.text('Rp 1.000.000'), findsWidgets);
    expect(find.text('Disesuaikan lewat edit saldo'), findsOneWidget);
    expect(find.text('Koreksi saldo: Rp 1.000.000'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('balance_adjustments') ?? '';
    expect(raw, contains(_monthKey(DateTime.now())));
    expect(raw, contains('1000000'));
    expect(prefs.getString('monthly_budgets'), isNull);
  });

  testWidgets('Pengeluaran mengurangi sisa saldo dan memunculkan toast', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Rp 1.000.000'), findsWidgets);
    expect(find.text('Dari uang masuk Rp 1.000.000'), findsOneWidget);

    await tester.tap(find.byKey(Key('add_expense_button')));
    await tester.pumpAndSettle();

    expect(find.text('Catat Pengeluaran'), findsWidgets);

    await tester.enterText(find.byKey(Key('amount_field')), '150000');
    await tester.enterText(find.byKey(Key('title_field')), 'Makan siang');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('save_transaction_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_toast')), findsOneWidget);
    expect(find.text('Pengeluaran Dicatat'), findsOneWidget);
    expect(find.text('Rp 150.000 untuk kategori Makan'), findsOneWidget);
    expect(find.text('Rp 850.000'), findsWidgets);

    // Tombol "Lihat Detail" pada toast membuka struk digital lengkap.
    await tester.tap(find.byKey(const Key('transaction_toast_detail')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('receipt_sheet')), findsOneWidget);
    expect(find.text('Berhasil'), findsOneWidget);
    expect(find.text('ID Transaksi'), findsOneWidget);
    expect(find.textContaining('TRX-'), findsOneWidget);
    expect(find.text('Saldo Bulanan'), findsWidgets);
    expect(find.text('Makan'), findsWidgets);
    expect(find.textContaining('WIB'), findsOneWidget);
    final todayLabel = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(DateTime.now());
    expect(find.textContaining(todayLabel), findsWidgets);

    await tester.tap(find.byKey(const Key('receipt_close_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt_sheet')), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('transactions') ?? '';
    expect(raw, contains('Makan siang'));
    expect(raw, contains('150000.0'));
  });

  testWidgets('Ubah pengeluaran memperbarui sisa saldo', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Makan siang',
          amount: 150000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Rp 850.000'), findsWidgets);

    await tester.tap(find.byKey(Key('edit_seed-1')));
    await tester.pumpAndSettle();

    expect(find.text('Ubah Pengeluaran'), findsWidgets);
    expect(find.text('150.000'), findsOneWidget);

    await tester.enterText(find.byKey(Key('amount_field')), '250000');
    await tester.enterText(find.byKey(Key('title_field')), 'Makan malam');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('save_transaction_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_toast')), findsOneWidget);
    expect(find.text('Pengeluaran Diubah'), findsOneWidget);
    expect(find.text('Rp 250.000 untuk kategori Makan'), findsOneWidget);
    expect(find.text('Makan malam'), findsWidgets);
    expect(find.text('Rp 750.000'), findsWidgets);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('transactions') ?? '';
    expect(raw, contains('Makan malam'));
    expect(raw, contains('250000.0'));
  });

  testWidgets('Hapus pengeluaran mengembalikan saldo bulanan', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Belanja bulanan',
          amount: 150000,
          isIncome: false,
          category: 'Kebutuhan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Belanja bulanan'), findsWidgets);

    await tester.drag(
      find.byKey(ValueKey('seed-1')),
      Offset(-800, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hapus transaksi?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Belanja bulanan'), findsNothing);
    expect(find.textContaining('berhasil dihapus'), findsOneWidget);
    expect(find.text('Rp 1.000.000'), findsWidgets);
    expect(find.text('Daftar Pemasukan'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('transactions') ?? '';
    expect(raw, contains('Uang bulanan'));
    expect(raw, isNot(contains('Belanja bulanan')));
  });

  testWidgets('Uang masuk menambah sisa saldo bulanan', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('add_income_button')));
    await tester.pumpAndSettle();

    expect(find.text('Catat Pemasukan'), findsWidgets);

    await tester.enterText(find.byKey(Key('amount_field')), '200000');
    await tester.enterText(find.byKey(Key('title_field')), 'Bonus');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('save_transaction_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_toast')), findsOneWidget);
    expect(find.text('Pemasukan Dicatat'), findsOneWidget);
    expect(find.text('Rp 200.000 dari kategori Gaji'), findsOneWidget);
    expect(find.text('Rp 1.200.000'), findsWidgets);
    expect(find.text('+Rp 200.000'), findsWidgets);
  });

  testWidgets('Beranda menampilkan Tabungan dan tombol Pindahkan Saldo', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Tabungan / Pockets'), findsOneWidget);
    expect(find.byKey(Key('pockets_scroll')), findsOneWidget);
    expect(find.text('Dana Darurat'), findsOneWidget);
    expect(find.text('Tabungan Utama'), findsOneWidget);
    expect(find.byKey(Key('transfer_balance_button')), findsOneWidget);
  });

  testWidgets('Pindahkan saldo memperbarui saldo dan menampilkan toast', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('transfer_balance_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('transfer_sheet')), findsOneWidget);
    await tester.enterText(find.byKey(Key('transfer_amount_field')), '250000');
    await tester.pumpAndSettle();

    // Pratinjau real-time: saldo berkurang, tabungan bertambah.
    expect(find.text('Rp 750.000'), findsWidgets);
    await tester.tap(find.byKey(Key('confirm_transfer_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_toast')), findsOneWidget);
    expect(find.text('Pindah ke Tabungan'), findsOneWidget);
    expect(find.text('Rp 250.000 ke Dana Darurat'), findsOneWidget);

    await tester.tap(find.byKey(const Key('transaction_toast_detail')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('receipt_sheet')), findsOneWidget);
    expect(find.text('Pindah ke Tabungan'), findsOneWidget);
    expect(find.textContaining('TRX-'), findsOneWidget);
    expect(find.textContaining('WIB'), findsOneWidget);

    await tester.tap(find.byKey(const Key('receipt_close_button')));
    await tester.pumpAndSettle();

    expect(find.text('Rp 750.000'), findsWidgets);
    expect(find.text('Rp 250.000'), findsWidgets);

    final prefs = await SharedPreferences.getInstance();
    final pockets = prefs.getString('pocket_balances') ?? '';
    expect(pockets, contains('Dana Darurat'));
    expect(pockets, contains('250000.0'));
    final adjustments = prefs.getString('balance_adjustments') ?? '';
    expect(adjustments, contains('-250000'));
  });

  testWidgets('Statistik menampilkan rincian pengeluaran per kategori', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Makan keluarga',
          amount: 300000,
          isIncome: false,
          category: 'Makan',
        ),
        _tx(
          id: 'seed-2',
          title: 'Nonton',
          amount: 100000,
          isIncome: false,
          category: 'Hiburan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await openTab(tester, 'Statistik');

    expect(find.text('Tren 6 Bulan'), findsOneWidget);
    expect(find.text('Rata-rata per hari'), findsOneWidget);
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
    expect(find.text('Rp 600.000'), findsWidgets);
    expect(find.text('Rp 300.000'), findsWidgets);
    expect(find.text('Rp 100.000'), findsWidgets);
  });

  testWidgets('Toast muncul setelah simpan dan struk bisa dibuka dari detail', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('add_expense_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(Key('amount_field')), '10000');
    await tester.enterText(find.byKey(Key('title_field')), 'Uji struk');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('save_transaction_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_toast')), findsOneWidget);
    expect(find.byKey(const Key('receipt_sheet')), findsNothing);
    expect(find.text('Pengeluaran Dicatat'), findsOneWidget);
    expect(find.text('Rp 10.000 untuk kategori Makan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('transaction_toast_detail')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('receipt_sheet')), findsOneWidget);
    expect(find.text('Uji struk'), findsWidgets);

    await tester.tap(find.byKey(const Key('receipt_close_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('receipt_sheet')), findsNothing);
  });

  testWidgets('Tarik dari tabungan menampilkan toast dengan nama tabungan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 1000000,
          isIncome: true,
          category: 'Gaji',
        ),
      ]),
      'pocket_balances': jsonEncode([
        {'id': 'dana_darurat', 'name': 'Dana Darurat', 'balance': 300000.0},
        {'id': 'tabungan_utama', 'name': 'Tabungan Utama', 'balance': 0.0},
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('transfer_balance_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ke Saldo'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('transfer_amount_field')),
      '100000',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_transfer_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('transaction_toast')), findsOneWidget);
    expect(find.text('Tarik dari Tabungan'), findsOneWidget);
    expect(find.text('Rp 100.000 dari Dana Darurat'), findsOneWidget);
    expect(find.text('Rp 1.100.000'), findsWidgets);
    expect(find.text('Rp 200.000'), findsWidgets);

    final prefs = await SharedPreferences.getInstance();
    final pockets = prefs.getString('pocket_balances') ?? '';
    expect(pockets, contains('200000.0'));
    final adjustments = prefs.getString('balance_adjustments') ?? '';
    expect(adjustments, contains('100000'));
  });

  testWidgets('Koreksi sisa saldo menyesuaikan tanpa mengubah transaksi', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-1',
          title: 'Gaji',
          amount: 1200000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-2',
          title: 'Makan siang',
          amount: 100000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Rp 1.100.000'), findsWidgets);
    expect(find.text('Dari uang masuk Rp 1.200.000'), findsOneWidget);

    await tester.tap(find.byKey(Key('set_balance_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(Key('balance_amount_field')),
      '500000',
    );
    await tester.pump();

    await tester.tap(find.byKey(Key('save_balance_button')));
    await tester.pumpAndSettle();

    expect(find.text('Rp 500.000'), findsWidgets);
    expect(find.textContaining('Sisa saldo dikoreksi'), findsOneWidget);
    expect(find.text('Koreksi saldo: -Rp 600.000'), findsOneWidget);

    // Konten transaksi berada lebih rendah setelah section Tabungan ditambahkan.
    await tester.scrollUntilVisible(
      find.text('Daftar Pemasukan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Gaji'), findsWidgets);
    expect(find.text('Makan siang'), findsWidgets);

    final prefs = await SharedPreferences.getInstance();
    final adjustments = prefs.getString('balance_adjustments') ?? '';
    expect(adjustments, contains('-600000'));
    final transactions = prefs.getString('transactions') ?? '';
    expect(transactions, contains('Makan siang'));
    expect(transactions, contains('Gaji'));
  });

  testWidgets('Beranda memisahkan daftar pengeluaran dan pemasukan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-1',
          title: 'Gaji',
          amount: 500000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-2',
          title: 'Kopi',
          amount: 50000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Pengeluaran per Kategori'), findsOneWidget);
    expect(find.text('Daftar Pengeluaran'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Daftar Pemasukan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Daftar Pemasukan'), findsOneWidget);
    expect(find.text('Kopi'), findsWidgets);
    expect(find.text('Gaji'), findsWidgets);
  });

  testWidgets('Saldo awal lama dipindahkan menjadi pemasukan', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'monthly_budgets': jsonEncode({_monthKey(DateTime.now()): 1000000.0}),
      'transactions': jsonEncode([
        _tx(
          id: 'seed-1',
          title: 'Belanja',
          amount: 150000,
          isIncome: false,
          category: 'Kebutuhan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Rp 850.000'), findsWidgets);
    expect(find.text('Dari uang masuk Rp 1.000.000'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('monthly_budgets'), isNull);
    expect(prefs.getString('transactions'), contains('Saldo awal'));
  });

  testWidgets('Batas pengeluaran tersimpan lewat sheet', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Makan',
          amount: 200000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(Key('set_limits_button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(Key('set_limits_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('spending_limits_sheet')), findsOneWidget);

    await tester.enterText(
      find.byKey(Key('weekly_limit_field')),
      '500000',
    );
    await tester.enterText(
      find.byKey(Key('monthly_limit_field')),
      '1000000',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(Key('save_limits_button')));
    await tester.pumpAndSettle();

    expect(find.text('Batas pengeluaran diperbarui'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('spending_limits') ?? '';
    expect(raw, contains('500000'));
    expect(raw, contains('1000000'));
  });

  testWidgets('Peringatan muncul saat pengeluaran mendekati batas bulanan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 0.0, 'monthly': 1000000.0}),
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Belanja',
          amount: 850000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.byKey(Key('limit_alert_banner')), findsOneWidget);
    expect(
      find.textContaining('Belanja makan bulanan sudah 85% dari batas'),
      findsOneWidget,
    );
  });

  testWidgets('Peringatan muncul saat pengeluaran melewati batas bulanan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 0.0, 'monthly': 1000000.0}),
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Belanja besar',
          amount: 1200000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.byKey(Key('limit_alert_banner')), findsOneWidget);
    expect(
      find.textContaining('Batas belanja makan bulanan terlampaui'),
      findsOneWidget,
    );
    expect(find.textContaining('terlampaui Rp 200.000'), findsOneWidget);
  });

  testWidgets('Peringatan mingguan memakai pengeluaran minggu berjalan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 500000.0, 'monthly': 0.0}),
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Makan minggu ini',
          amount: 450000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.byKey(Key('limit_alert_banner')), findsOneWidget);
    expect(
      find.textContaining('Belanja makan mingguan sudah 90% dari batas'),
      findsOneWidget,
    );
  });

  testWidgets('Pengingat limit hanya menghitung kategori Makan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 0.0, 'monthly': 1000000.0}),
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 3000000,
          isIncome: true,
          category: 'Gaji',
        ),
        // Kategori di bawah ini tidak boleh memicu pengingat limit belanja.
        _tx(
          id: 'gaya-hidup',
          title: 'Baju',
          amount: 400000,
          isIncome: false,
          category: 'Gaya Hidup',
        ),
        _tx(
          id: 'hiburan',
          title: 'Nonton',
          amount: 300000,
          isIncome: false,
          category: 'Hiburan',
        ),
        _tx(
          id: 'transportasi',
          title: 'Bensin',
          amount: 300000,
          isIncome: false,
          category: 'Transportasi',
        ),
        _tx(
          id: 'kebutuhan',
          title: 'Sewa',
          amount: 200000,
          isIncome: false,
          category: 'Kebutuhan',
        ),
        _tx(
          id: 'lainnya',
          title: 'Lain-lain',
          amount: 200000,
          isIncome: false,
          category: 'Lainnya',
        ),
        _tx(
          id: 'makan',
          title: 'Makan siang',
          amount: 100000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    // Total pengeluaran 1,5 jt, tapi yang dihitung limit hanya Rp 100.000.
    expect(find.byKey(Key('limit_alert_banner')), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(Key('edit_limits_button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Hanya belanja kategori Makan yang dihitung.'),
      findsOneWidget,
    );
    expect(find.text('Rp 100.000 / Rp 1.000.000'), findsWidgets);
  });

  testWidgets('Input Hiburan lewat form tidak menambah pemakaian limit', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 0.0, 'monthly': 1000000.0}),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_expense_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('title_field')), 'Nonton');
    await tester.enterText(find.byKey(const Key('amount_field')), '900000');
    await tester.tap(find.text('Hiburan').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save_transaction_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('limit_alert_banner')), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const Key('edit_limits_button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rp 0 / Rp 1.000.000'), findsOneWidget);
  });

  testWidgets('Batas tetap tersimpan dan pemakaian reset saat ganti bulan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 0.0, 'monthly': 1000000.0}),
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Belanja',
          amount: 850000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.byKey(Key('limit_alert_banner')), findsOneWidget);

    await tester.tap(find.byKey(Key('home_next_month')));
    await tester.pumpAndSettle();

    // Peringatan hilang karena bulan baru dimulai dari nol.
    expect(find.byKey(Key('limit_alert_banner')), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(Key('edit_limits_button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rp 0 / Rp 1.000.000'), findsOneWidget);
    expect(
      find.text('Batas otomatis berlaku lagi setiap minggu dan bulan.'),
      findsOneWidget,
    );

    // Batas tersimpan dan tetap terisi tanpa perlu input ulang.
    await tester.tap(find.byKey(Key('edit_limits_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('spending_limits_sheet')), findsOneWidget);
    final monthlyField = tester.widget<TextField>(
      find.byKey(Key('monthly_limit_field')),
    );
    expect(monthlyField.controller?.text, '1.000.000');

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('spending_limits') ?? '';
    expect(raw, contains('1000000'));
  });

  testWidgets('Riwayat batas pengeluaran menampilkan periode berjalan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 0.0, 'monthly': 1000000.0}),
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Belanja',
          amount: 850000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(Key('limit_history_button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(Key('limit_history_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('limit_history_page')), findsOneWidget);
    expect(find.text('Periode berjalan'), findsOneWidget);
    expect(find.text('Berjalan'), findsOneWidget);
    expect(find.text('Rp 850.000 / Rp 1.000.000'), findsWidgets);
    expect(find.text('Mendekati'), findsWidgets);
  });

  testWidgets('Periode batas yang selesai diarsipkan ke riwayat', (
    tester,
  ) async {
    useTallScreen(tester);
    final now = DateTime.now();
    final prevMonth = DateTime(now.year, now.month - 1);
    final prevMonthId =
        'monthly-${prevMonth.year}-'
        '${prevMonth.month.toString().padLeft(2, '0')}';

    SharedPreferences.setMockInitialValues({
      'spending_limits': jsonEncode({'weekly': 0.0, 'monthly': 1000000.0}),
      'limit_period_tracking_start': prevMonth.toIso8601String(),
      'transactions': jsonEncode([
        {
          'id': 'seed-income',
          'title': 'Uang bulanan',
          'amount': 2000000.0,
          'isIncome': true,
          'date': DateTime(
            prevMonth.year,
            prevMonth.month,
            5,
          ).toIso8601String(),
          'note': null,
          'category': 'Gaji',
        },
        {
          'id': 'seed-1',
          'title': 'Belanja bulan lalu',
          'amount': 850000.0,
          'isIncome': false,
          'date': DateTime(
            prevMonth.year,
            prevMonth.month,
            15,
          ).toIso8601String(),
          'note': null,
          'category': 'Makan',
        },
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    // Arsip periode bulan lalu dibuat otomatis saat aplikasi dimuat.
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getString('limit_period_history') ?? '';
    expect(history, contains(prevMonthId));

    await tester.scrollUntilVisible(
      find.byKey(Key('limit_history_button')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(Key('limit_history_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('limit_history_page')), findsOneWidget);
    expect(find.byKey(Key('limit_record_$prevMonthId')), findsOneWidget);
    expect(find.text('Rp 850.000 / Rp 1.000.000'), findsWidgets);
    expect(find.text('Mendekati'), findsWidgets);
  });

  testWidgets('Riwayat menampilkan pengeluaran per kategori dengan tanggal', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Makan siang',
          amount: 20000,
          isIncome: false,
          category: 'Makan',
        ),
        _tx(
          id: 'seed-2',
          title: 'Makan malam',
          amount: 15000,
          isIncome: false,
          category: 'Makan',
        ),
        _tx(
          id: 'seed-3',
          title: 'Naik bus',
          amount: 10000,
          isIncome: false,
          category: 'Transportasi',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(Key('history_tx_seed-1')),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Riwayat'), findsWidgets);
    expect(find.byKey(Key('history_group_Makan')), findsOneWidget);
    expect(find.byKey(Key('history_group_Transportasi')), findsOneWidget);
    expect(find.text('2 catatan'), findsOneWidget);
    expect(find.text('1 catatan'), findsOneWidget);

    final todayLabel = DateFormat(
      'EEEE, d MMMM yyyy',
      'id_ID',
    ).format(DateTime.now());
    expect(find.textContaining(todayLabel), findsWidgets);
  });

  testWidgets('Halaman Riwayat menampilkan pengeluaran dan pemasukan lengkap', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Makan siang',
          amount: 20000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();
    await openTab(tester, 'Riwayat');

    expect(find.byKey(Key('history_page')), findsOneWidget);

    final now = DateTime.now();
    expect(
      find.text(DateFormat('MMMM yyyy', 'id_ID').format(now)),
      findsOneWidget,
    );
    expect(
      find.textContaining(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(now)),
      findsWidgets,
    );
    expect(find.text('Makan siang'), findsOneWidget);
    expect(find.text('Uang bulanan'), findsOneWidget);
    expect(find.text('-Rp 20.000'), findsOneWidget);
    expect(find.text('+Rp 2.000.000'), findsOneWidget);
  });

  testWidgets('Filter Riwayat memisahkan pengeluaran dan pemasukan', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'transactions': jsonEncode([
        _tx(
          id: 'seed-income',
          title: 'Uang bulanan',
          amount: 2000000,
          isIncome: true,
          category: 'Gaji',
        ),
        _tx(
          id: 'seed-1',
          title: 'Makan siang',
          amount: 20000,
          isIncome: false,
          category: 'Makan',
        ),
      ]),
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();
    await openTab(tester, 'Riwayat');

    await tester.tap(find.byKey(Key('history_filter_expense')));
    await tester.pumpAndSettle();
    expect(find.text('Makan siang'), findsOneWidget);
    expect(find.text('Uang bulanan'), findsNothing);

    await tester.tap(find.byKey(Key('history_filter_income')));
    await tester.pumpAndSettle();
    expect(find.text('Uang bulanan'), findsOneWidget);
    expect(find.text('Makan siang'), findsNothing);
  });

  testWidgets(
    'Beranda menampilkan tanggal dan bisa memajukan/memundurkan hari',
    (tester) async {
      useTallScreen(tester);
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(MyApp());
      await tester.pumpAndSettle();

      String label(DateTime value) =>
          DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(value);
      String greeting(DateTime value) =>
          DateFormat('EEEE, d MMM yyyy', 'id_ID').format(value);

      final now = DateUtils.dateOnly(DateTime.now());
      expect(find.byKey(Key('home_prev_day')), findsOneWidget);
      expect(find.byKey(Key('home_next_day')), findsOneWidget);
      expect(find.text(label(now)), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(Key('home_greeting_date'))).data,
        greeting(now),
      );

      await tester.tap(find.byKey(Key('home_next_day')));
      await tester.pumpAndSettle();

      final tomorrow = DateUtils.addDaysToDate(now, 1);
      expect(find.text(label(tomorrow)), findsOneWidget);
      expect(find.text(label(now)), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(Key('home_greeting_date'))).data,
        greeting(tomorrow),
      );

      await tester.tap(find.byKey(Key('home_prev_day')));
      await tester.pumpAndSettle();
      expect(find.text(label(now)), findsOneWidget);

      await tester.tap(find.byKey(Key('home_prev_day')));
      await tester.pumpAndSettle();

      final yesterday = DateUtils.addDaysToDate(now, -1);
      expect(find.text(label(yesterday)), findsOneWidget);
    },
  );

  testWidgets('Foto profil tampil di Beranda dan Profil serta bisa dihapus', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({
      'user_name': 'Andi',
      'profile_image': _tinyProfileImage,
    });

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.byKey(Key('home_avatar_image')), findsOneWidget);

    await openTab(tester, 'Profil');

    expect(find.byKey(Key('pick_profile_photo_button')), findsOneWidget);
    expect(find.byKey(Key('profile_avatar_image')), findsOneWidget);
    expect(find.text('Ubah Foto Profil'), findsOneWidget);
    expect(find.text('Hapus Foto Profil'), findsOneWidget);

    await tester.tap(find.text('Hapus Foto Profil'));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('profile_avatar_image')), findsNothing);
    expect(find.textContaining('Foto profil dihapus'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('profile_image'), isNull);
  });

  testWidgets('Profil: ubah nama memperbarui nama dan sapaan', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    await openTab(tester, 'Profil');

    expect(find.text('Pengguna'), findsOneWidget);

    await tester.tap(find.byKey(const Key('edit_name_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('name_field')), 'Andi Pratama');
    await tester.tap(find.byKey(const Key('save_name_button')));
    await tester.pumpAndSettle();

    expect(find.text('Andi Pratama'), findsOneWidget);
    expect(find.textContaining('Nama berhasil diperbarui'), findsOneWidget);

    await openTab(tester, 'Beranda');

    expect(find.text('Halo, Andi Pratama 👋'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user_name'), 'Andi Pratama');
  });

  testWidgets('Bahasa bisa diganti ke Inggris dari Profil', (tester) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();
    await openTab(tester, 'Profil');

    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.byKey(const Key('language_english')), findsOneWidget);

    await tester.tap(find.byKey(const Key('language_english')));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Language'), findsOneWidget);

    await openTab(tester, 'Home');
    expect(find.text('Remaining Balance'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_locale'), 'en');
  });

  testWidgets('Bahasa Inggris dipakai lagi saat aplikasi dibuka ulang', (
    tester,
  ) async {
    useTallScreen(tester);
    SharedPreferences.setMockInitialValues({'app_locale': 'en'});

    await tester.pumpWidget(MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Hello, Pengguna 👋'), findsOneWidget);
    expect(find.text('Record income to get started'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('home_greeting_date'))).data,
      contains('Nov'),
    );
  });
}
