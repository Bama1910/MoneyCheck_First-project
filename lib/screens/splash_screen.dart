import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../widgets/report_icon.dart';

/// Menampilkan [SplashScreen] lebih dulu, lalu "menyedot" pengguna masuk
/// ke dalam logo dan memunculkan [child] (halaman utama).
///
/// [child] sudah dipasang di bawah splash sejak awal supaya halaman utama
/// sempat memuat data di belakang layar dan terasa langsung siap saat
/// transisi selesai.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child, this.enabled = true});

  /// Halaman tujuan setelah splash.
  final Widget child;

  /// Bila `false`, splash dilewati (misalnya untuk pengujian).
  final bool enabled;

  /// Durasi animasi logo: masuk + settle + kembali tenang.
  static const Duration introDuration = Duration(milliseconds: 1350);

  /// Durasi efek zoom-in menyedot masuk ke tengah logo.
  static const Duration zoomDuration = Duration(milliseconds: 500);

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  /// Ticker hanya dipakai sebagai pemicu frame; waktu animasi dihitung dari
  /// jam dinding ([clock]) agar durasi tetap akurat walau frame sempat
  /// tersendat saat startup atau skala animasi sistem dimatikan
  /// (`animator_duration_scale = 0` di emulator/HP).
  Ticker? _ticker;

  /// Progres animasi logo 0..1 sepanjang [SplashGate.introDuration].
  final ValueNotifier<double> _introProgress = ValueNotifier<double>(0);

  /// Progres efek zoom-in 0..1 sepanjang [SplashGate.zoomDuration].
  final ValueNotifier<double> _zoomProgress = ValueNotifier<double>(0);

  late bool _showSplash = widget.enabled;
  DateTime? _startedAt;

  /// Bagian awal zoom saat halaman utama mulai terungkap dari balik logo.
  static const double _homeRevealStart = 0.35;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;

    // Mulai setelah frame pertama selesai digambar supaya jank saat startup
    // tidak ikut terhitung sebagai waktu animasi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startedAt = clock.now();
      _ticker = createTicker(_onTick)..start();
    });
  }

  void _onTick(Duration _) {
    if (!mounted || _startedAt == null) return;

    final elapsed = clock.now().difference(_startedAt!).inMicroseconds;
    final introUs = SplashGate.introDuration.inMicroseconds;
    final zoomUs = SplashGate.zoomDuration.inMicroseconds;

    if (elapsed <= introUs) {
      _introProgress.value = (elapsed / introUs).clamp(0.0, 1.0);
      _zoomProgress.value = 0;
      return;
    }

    final zoomT = ((elapsed - introUs) / zoomUs).clamp(0.0, 1.0);
    _introProgress.value = 1.0;
    _zoomProgress.value = zoomT;

    if (elapsed >= introUs + zoomUs) {
      _ticker?.stop();
      _introProgress.value = 1.0;
      _zoomProgress.value = 1.0;
      setState(() => _showSplash = false);
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _introProgress.dispose();
    _zoomProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Halaman utama ikut membesar dari 0.9 → 1.0 sambil muncul perlahan
        // saat logo sudah "dilewati", memberi kesan masuk ke dalam aplikasi.
        ValueListenableBuilder<double>(
          valueListenable: _zoomProgress,
          builder: (context, zoom, child) {
            final reveal =
                ((zoom - _homeRevealStart) / (1 - _homeRevealStart)).clamp(
                  0.0,
                  1.0,
                );
            return Opacity(
              opacity: Curves.easeOut.transform(reveal),
              child: Transform.scale(
                scale: 0.9 + 0.1 * Curves.easeOutCubic.transform(reveal),
                child: child,
              ),
            );
          },
          child: widget.child,
        ),
        if (_showSplash)
          Positioned.fill(
            child: AbsorbPointer(
              child: SplashScreen(
                progress: _introProgress,
                zoomProgress: _zoomProgress,
              ),
            ),
          ),
      ],
    );
  }
}

/// Layar pembuka: latar biru utama dengan logo aplikasi di tengah.
///
/// Fase 1 — animasi logo (1350 ms):
/// - 0–650 ms: muncul dari transparan sambil membesar 0.7 → 1.0
///   dengan kurva ease-out cubic;
/// - 650–900 ms: settle kecil 1.0 → 1.03;
/// - 900–1150 ms: kembali tenang 1.03 → 1.0;
/// - 1150–1350 ms: jeda singkat sebelum efek menyedot.
///
/// Fase 2 — zoom-in "disuct" ke tengah logo (500 ms):
/// - teks "MoneyCheck" memudar lebih dulu;
/// - ikon logo membesar makin cepat (1.0 → 14.0, ease-in cubic) seakan
///   kamera menembus logo;
/// - latar biru dan ikon memudar di bagian akhir sementara halaman utama
///   yang sudah menunggu di belakang ikut membesar dan muncul.
class SplashScreen extends StatelessWidget {
  const SplashScreen({
    super.key,
    required this.progress,
    required this.zoomProgress,
  });

  /// Progres animasi logo 0..1 sepanjang [SplashGate.introDuration].
  final ValueListenable<double> progress;

  /// Progres efek zoom-in 0..1 sepanjang [SplashGate.zoomDuration].
  final ValueListenable<double> zoomProgress;

  static const double _fadeInEnd = 450 / 1350;
  static const double _scaleInEnd = 650 / 1350;
  static const double _settleEnd = 900 / 1350;
  static const double _relaxEnd = 1150 / 1350;

  double _opacityAt(double t) {
    final ratio = (t / _fadeInEnd).clamp(0.0, 1.0);
    return Curves.easeOutCubic.transform(ratio);
  }

  double _scaleAt(double t) {
    if (t < _scaleInEnd) {
      final ratio = Curves.easeOutCubic.transform(t / _scaleInEnd);
      return 0.7 + 0.3 * ratio;
    }
    if (t < _settleEnd) {
      final ratio = Curves.easeOut.transform(
        (t - _scaleInEnd) / (_settleEnd - _scaleInEnd),
      );
      return 1.0 + 0.03 * ratio;
    }
    if (t < _relaxEnd) {
      final ratio = Curves.easeInOutCubic.transform(
        (t - _settleEnd) / (_relaxEnd - _settleEnd),
      );
      return 1.03 - 0.03 * ratio;
    }
    return 1.0;
  }

  /// Skala ikon saat disedot: makin lama makin cepat (ease-in cubic),
  /// dari 1.0 sampai 14.0 agar lingkaran logo melewati seluruh layar.
  double _zoomScaleAt(double z) {
    return 1.0 + 13.0 * Curves.easeInCubic.transform(z);
  }

  /// Teks "MoneyCheck" memudar di awal zoom agar fokus ke tengah ikon.
  double _wordmarkOpacityAt(double z) {
    final ratio = (z / 0.4).clamp(0.0, 1.0);
    return 1.0 - Curves.easeOut.transform(ratio);
  }

  /// Ikon memudar di bagian akhir zoom, saat sudah memenuhi layar.
  double _iconOpacityAt(double z) {
    final ratio = ((z - 0.68) / 0.32).clamp(0.0, 1.0);
    return 1.0 - Curves.easeIn.transform(ratio);
  }

  /// Latar biru memudar setelah zoom berjalan, memperlihatkan halaman utama.
  double _backgroundOpacityAt(double z) {
    final ratio = ((z - 0.45) / 0.55).clamp(0.0, 1.0);
    return 1.0 - Curves.easeInOutCubic.transform(ratio);
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final logoSize = (screenSize.shortestSide * 0.42).clamp(120.0, 190.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.primary,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Material(
        color: Colors.transparent,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Latar biru utama yang ikut memudar di akhir efek zoom.
            ValueListenableBuilder<double>(
              valueListenable: zoomProgress,
              builder: (context, z, _) {
                final alpha = _backgroundOpacityAt(z);
                if (alpha <= 0) return const SizedBox.shrink();
                return ColoredBox(
                  color: AppColors.primary.withValues(alpha: alpha),
                );
              },
            ),
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([progress, zoomProgress]),
                builder: (context, _) {
                  final t = progress.value;
                  final z = zoomProgress.value;
                  final introOpacity = _opacityAt(t);
                  final logoOpacity = introOpacity * _iconOpacityAt(z);
                  final introScale = _scaleAt(t);
                  final zoomScale = _zoomScaleAt(z);

                  return Opacity(
                    key: const Key('splash_logo_opacity'),
                    opacity: logoOpacity,
                    child: Transform.scale(
                      key: const Key('splash_logo_intro_scale'),
                      scale: introScale,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Transform.scale pada ikon saja: titik pusat
                          // pembesaran tepat di tengah lingkaran logo.
                          Transform.scale(
                            key: const Key('splash_logo_zoom_scale'),
                            scale: zoomScale,
                            child: ReportIcon(
                              size: logoSize,
                              outerColor: Colors.white,
                              innerColor: AppColors.primaryTint,
                              semanticLabel: 'Logo MoneyCheck',
                            ),
                          ),
                          const SizedBox(height: 26),
                          Opacity(
                            key: const Key('splash_wordmark_opacity'),
                            opacity: introOpacity * _wordmarkOpacityAt(z),
                            child: const Text(
                              'MoneyCheck',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
