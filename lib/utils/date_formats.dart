import 'package:intl/intl.dart';

import '../l10n/app_language.dart';

/// Label tanggal ringkas di sapaan beranda, mis. `Rabu, 18 Nov 2026`.
String dashboardDate(DateTime date) =>
    DateFormat('EEEE, d MMM yyyy', AppLanguage.instance.dateLocale).format(date);

/// Format tanggal lengkap dengan nama hari, tanggal, bulan, dan tahun.
///
/// Contoh: `Senin, 16 November 2026` / `Monday, 16 November 2026`.
String fullDate(DateTime date) =>
    DateFormat('EEEE, d MMMM yyyy', AppLanguage.instance.dateLocale).format(date);

/// Format tanggal lengkap beserta jam dan menit.
///
/// Contoh: `Senin, 16 November 2026 • 13:48`.
String fullDateTime(DateTime date) =>
    '${fullDate(date)} • ${DateFormat('HH:mm', AppLanguage.instance.dateLocale).format(date)}';

/// Format ringkas tanggal, bulan, dan tahun.
///
/// Contoh: `16 Nov 2026`.
String shortDate(DateTime date) =>
    DateFormat('d MMM yyyy', AppLanguage.instance.dateLocale).format(date);

/// Format ringkas tanggal, bulan, tahun, jam, dan menit.
///
/// Contoh: `16 Nov 2026 • 13:48`.
String shortDateTime(DateTime date) =>
    '${shortDate(date)} • ${DateFormat('HH:mm', AppLanguage.instance.dateLocale).format(date)}';

/// Format nama bulan dan tahun, mis. `November 2026`.
String monthYear(DateTime date) =>
    DateFormat('MMMM yyyy', AppLanguage.instance.dateLocale).format(date);

/// Format singkatan bulan, mis. `Nov`.
String shortMonth(DateTime date) =>
    DateFormat('MMM', AppLanguage.instance.dateLocale).format(date);
