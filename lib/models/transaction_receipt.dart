import 'dart:math';

import 'package:intl/intl.dart';

import '../utils/date_formats.dart';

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

  /// Membuat ID referensi acak, mis. `TRX-982374`.
  static String generateReference() {
    final number = 100000 + _random.nextInt(900000);
    return 'TRX-$number';
  }

  String get formattedDateTime => '${fullDateTime(dateTime.toLocal())} WIB';

  String get formattedAmount =>
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0)
          .format(amount);
}
