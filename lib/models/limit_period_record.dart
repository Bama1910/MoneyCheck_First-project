/// Jenis periode pengingat batas pengeluaran.
enum LimitPeriodType { weekly, monthly }

/// Satu periode batas pengeluaran yang sudah selesai (arsip).
///
/// Setiap kali satu minggu atau satu bulan berakhir, pemakaian periode tersebut
/// disimpan sebagai [LimitPeriodRecord] sehingga pengingat kembali ke nol untuk
/// periode berikutnya, sementara riwayatnya tetap bisa dilihat.
class LimitPeriodRecord {
  /// Identitas unik periode, mis. `monthly-2026-11` atau `weekly-2026-11-17`.
  final String id;
  final LimitPeriodType type;

  /// Awal periode (inklusif).
  final DateTime start;

  /// Akhir periode (eksklusif).
  final DateTime end;

  /// Batas yang berlaku saat periode ini diarsipkan.
  final double limit;

  /// Total pengeluaran pada periode ini.
  final double spent;

  /// Kapan arsip dibuat.
  final DateTime archivedAt;

  const LimitPeriodRecord({
    required this.id,
    required this.type,
    required this.start,
    required this.end,
    required this.limit,
    required this.spent,
    required this.archivedAt,
  });

  bool get isConfigured => limit > 0;

  bool get isExceeded => isConfigured && spent >= limit;

  bool get isNear => isConfigured && !isExceeded && spent >= limit * 0.8;

  /// Rasio pemakaian terhadap batas (bisa lebih dari 1 bila melewati batas).
  double get ratio => isConfigured ? spent / limit : 0;

  /// Rasio yang dibatasi 0..1 untuk progress bar.
  double get progress => ratio.clamp(0.0, 1.0).toDouble();

  /// Sisa batas; negatif berarti sudah melewati batas.
  double get remaining => limit - spent;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'limit': limit,
    'spent': spent,
    'archivedAt': archivedAt.toIso8601String(),
  };

  factory LimitPeriodRecord.fromJson(Map<String, dynamic> json) {
    final type = json['type'] == 'monthly'
        ? LimitPeriodType.monthly
        : LimitPeriodType.weekly;
    return LimitPeriodRecord(
      id: (json['id'] ?? '').toString(),
      type: type,
      start:
          DateTime.tryParse((json['start'] ?? '').toString()) ?? DateTime.now(),
      end: DateTime.tryParse((json['end'] ?? '').toString()) ?? DateTime.now(),
      limit: (json['limit'] as num?)?.toDouble() ?? 0,
      spent: (json['spent'] as num?)?.toDouble() ?? 0,
      archivedAt:
          DateTime.tryParse((json['archivedAt'] ?? '').toString()) ??
          DateTime.now(),
    );
  }
}
