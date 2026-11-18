/// Batas pengeluaran yang dipakai untuk mengingatkan pengguna.
///
/// Nilai 0 berarti batas tersebut tidak diaktifkan.
class SpendingLimits {
  final double weekly;
  final double monthly;

  const SpendingLimits({this.weekly = 0, this.monthly = 0});

  bool get hasWeekly => weekly > 0;

  bool get hasMonthly => monthly > 0;

  bool get isConfigured => hasWeekly || hasMonthly;

  Map<String, dynamic> toJson() => {
        'weekly': weekly,
        'monthly': monthly,
      };

  factory SpendingLimits.fromJson(Map<String, dynamic> json) => SpendingLimits(
        weekly: (json['weekly'] as num?)?.toDouble() ?? 0,
        monthly: (json['monthly'] as num?)?.toDouble() ?? 0,
      );
}
