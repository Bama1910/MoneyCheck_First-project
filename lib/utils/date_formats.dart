import 'package:intl/intl.dart';

/// Format tanggal lengkap dengan nama hari, tanggal, bulan, dan tahun.
///
/// Contoh: `Senin, 16 November 2026`.
String fullDate(DateTime date) =>
    DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date);

/// Format tanggal lengkap beserta jam dan menit.
///
/// Contoh: `Senin, 16 November 2026 • 13:48`.
String fullDateTime(DateTime date) =>
    '${fullDate(date)} • ${DateFormat('HH:mm', 'id_ID').format(date)}';

/// Format ringkas tanggal, bulan, dan tahun.
///
/// Contoh: `16 Nov 2026`.
String shortDate(DateTime date) =>
    DateFormat('d MMM yyyy', 'id_ID').format(date);

/// Format tanggal yang ditampilkan di bawah sapaan pada Beranda.
///
/// Contoh: `Senin, 16 Nov 2026`.
String dashboardDate(DateTime date) =>
    DateFormat('EEEE, d MMM yyyy', 'id_ID').format(date);

/// Format ringkas tanggal, bulan, tahun, jam, dan menit.
///
/// Contoh: `16 Nov 2026 • 13:48`.
String shortDateTime(DateTime date) =>
    '${shortDate(date)} • ${DateFormat('HH:mm', 'id_ID').format(date)}';
