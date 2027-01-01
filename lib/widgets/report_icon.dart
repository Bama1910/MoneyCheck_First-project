import 'package:flutter/material.dart';

/// Palet warna ikon fitur "Laporan/Catatan Keuangan".
///
/// Senada dengan tema aplikasi: biru utama, biru aksen, latar lembut,
/// kertas putih, dan garis abu kebiruan.
class ReportIconColors {
  const ReportIconColors._();

  static const Color primary = Color(0xFF0060AF);
  static const Color accent = Color(0xFF2E8BCF);
  static const Color soft = Color(0xFFD9ECF8);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color line = Color(0xFFC9D6E2);
}

/// Ikon fitur "Laporan/Catatan Keuangan".
///
/// Bentuknya berupa badge lingkaran dengan selembar nota berlipat pojok,
/// badge "Rp" di bagian atas, empat baris rincian, dan aksen grafik naik
/// di bagian bawah. Digambar dengan [CustomPaint] agar tajam di semua
/// ukuran tanpa bergantung pada aset gambar.
///
/// Untuk latar gelap (misalnya splash screen biru), ganti [outerColor]
/// menjadi putih agar lingkarannya tetap terlihat.
class ReportIcon extends StatelessWidget {
  const ReportIcon({
    super.key,
    this.size = 96,
    this.outerColor = ReportIconColors.primary,
    this.innerColor = ReportIconColors.soft,
    this.semanticLabel = 'Ikon laporan keuangan',
  });

  /// Panjang sisi ikon (persegi).
  final double size;

  /// Warna lingkaran luar.
  final Color outerColor;

  /// Warna lingkaran dalam.
  final Color innerColor;

  /// Label aksesibilitas. Isi `null` bila ikon murni dekoratif.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paint = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ReportIconPainter(
          outerColor: outerColor,
          innerColor: innerColor,
        ),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: paint);
    return Semantics(label: semanticLabel, image: true, child: paint);
  }
}

class _ReportIconPainter extends CustomPainter {
  const _ReportIconPainter({
    required this.outerColor,
    required this.innerColor,
  });

  final Color outerColor;
  final Color innerColor;

  /// Kanvas desain 512×512; semua koordinat mengikuti ukuran ini.
  static const double _designSize = 512;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.shortestSide / _designSize);

    // Lingkaran badge: cincin biru utama + isi biru lembut.
    const center = Offset(256, 256);
    canvas.drawCircle(center, 240, Paint()..color = outerColor);
    canvas.drawCircle(center, 210, Paint()..color = innerColor);

    // Kertas/nota dengan sudut membulat dan lipatan pojok kanan atas.
    final paper = Path()
      ..moveTo(178, 108)
      ..lineTo(308, 108)
      ..lineTo(356, 156)
      ..lineTo(356, 378)
      ..arcToPoint(
        const Offset(334, 400),
        radius: const Radius.circular(22),
        clockwise: true,
      )
      ..lineTo(178, 400)
      ..arcToPoint(
        const Offset(156, 378),
        radius: const Radius.circular(22),
        clockwise: true,
      )
      ..lineTo(156, 130)
      ..arcToPoint(
        const Offset(178, 108),
        radius: const Radius.circular(22),
        clockwise: true,
      )
      ..close();

    // Bayangan tipis agar kertas terangkat dari lingkaran.
    canvas.save();
    canvas.translate(0, 10);
    canvas.drawPath(
      paper,
      Paint()..color = ReportIconColors.primary.withValues(alpha: 0.12),
    );
    canvas.restore();

    canvas.drawPath(paper, Paint()..color = ReportIconColors.paper);

    // Lipatan pojok (dog-ear): segitiga terlipat dengan garis lipatan halus.
    final fold = Path()
      ..moveTo(308, 108)
      ..lineTo(308, 156)
      ..lineTo(356, 156)
      ..close();
    canvas.drawPath(fold, Paint()..color = innerColor);
    canvas.drawPath(
      fold,
      Paint()
        ..color = ReportIconColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeJoin = StrokeJoin.round,
    );

    // Badge kecil "Rp" di bagian atas kertas.
    final rpBadge = RRect.fromRectAndRadius(
      const Rect.fromLTWH(180, 134, 100, 56),
      const Radius.circular(16),
    );
    canvas.drawRRect(rpBadge, Paint()..color = ReportIconColors.primary);
    _paintRp(canvas, rpBadge.outerRect.center);

    // Empat garis rincian dengan panjang bervariasi.
    final linePaint = Paint()
      ..color = ReportIconColors.line
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    const lines = <(Offset, Offset)>[
      (Offset(180, 224), Offset(332, 224)),
      (Offset(180, 252), Offset(308, 252)),
      (Offset(180, 280), Offset(292, 280)),
      (Offset(180, 308), Offset(252, 308)),
    ];
    for (final (start, end) in lines) {
      canvas.drawLine(start, end, linePaint);
    }

    // Aksen grafik naik sederhana di sisi bawah kertas.
    final chartPaint = Paint()
      ..color = ReportIconColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final trend = Path()
      ..moveTo(184, 368)
      ..lineTo(228, 350)
      ..lineTo(254, 358)
      ..lineTo(332, 324);
    canvas.drawPath(trend, chartPaint);

    // Ujung panah menghadap ke kanan atas.
    final arrowHead = Path()
      ..moveTo(308, 324)
      ..lineTo(332, 324)
      ..lineTo(332, 348);
    canvas.drawPath(arrowHead, chartPaint);

    // Titik awal grafik sebagai penyeimbang warna biru utama.
    canvas.drawCircle(
      const Offset(184, 368),
      8.5,
      Paint()..color = ReportIconColors.primary,
    );

    canvas.restore();
  }

  void _paintRp(Canvas canvas, Offset center) {
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'Rp',
        style: TextStyle(
          color: ReportIconColors.paper,
          fontSize: 35,
          fontWeight: FontWeight.w800,
          height: 1.0,
          letterSpacing: -0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ReportIconPainter oldDelegate) {
    return oldDelegate.outerColor != outerColor ||
        oldDelegate.innerColor != innerColor;
  }
}
