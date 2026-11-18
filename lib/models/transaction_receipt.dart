import 'dart:math';

import 'package:intl/intl.dart';

import '../l10n/app_language.dart';

/// Ringkasan bukti transaksi yang ditampilkan setelah aksi finansial berhasil.
class TransactionReceipt {
  final String reference;
  final String type;
  final double amount;
  final DateTime dateTime;
  final String source;
  final String destination;
  final String? note;

  const TransactionReceipt({
    required this.reference,
    required this.type,
    required this.amount,
    required this.dateTime,
    required this.source,
    required this.destination,
    this.note,
  });

  static final Random _random = Random();
  static int _sequence = 0;

  /// ID unik, mis. `TRX-20261118-143015-4821-A3F7`.
  static String generateReference() {
    final now = DateTime.now().toLocal();
    final stamp = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}-'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    _sequence = (_sequence + 1) % 10000;
    final random = _random.nextInt(1 << 32).toRadixString(16).toUpperCase();
    return 'TRX-$stamp-${_sequence.toString().padLeft(4, '0')}-${random.substring(0, 4)}';
  }

  /// Contoh: `Rabu, 18 November 2026 • 14:15 WIB`.
  String get formattedDateTime {
    final local = dateTime.toLocal();
    final date = DateFormat(
      'EEEE, d MMMM yyyy',
      AppLanguage.instance.dateLocale,
    ).format(local);
    final time = DateFormat('HH:mm').format(local);
    return '$date • $time WIB';
  }

  String get formattedAmount =>
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
          .format(amount);
}
