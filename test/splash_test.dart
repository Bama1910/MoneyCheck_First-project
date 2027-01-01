import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/screens/splash_screen.dart';
import 'package:flutter_application_1/widgets/report_icon.dart';

void main() {
  testWidgets('Splash: logo masuk, settle, lalu zoom masuk ke halaman utama', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashGate(
          child: Scaffold(body: Center(child: Text('HALAMAN UTAMA'))),
        ),
      ),
    );

    double scaleOf(Key key) => tester
        .widget<Transform>(find.byKey(key))
        .transform
        .getMaxScaleOnAxis();

    double opacityOf(Key key) => tester.widget<Opacity>(find.byKey(key)).opacity;

    // Awal: splash masih terlihat, logo belum tampak (opacity 0).
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(ReportIcon), findsOneWidget);
    expect(opacityOf(const Key('splash_logo_opacity')), 0.0);

    // Fase masuk selesai: logo terlihat penuh dan berskala 1.0.
    await tester.pump(const Duration(milliseconds: 650));
    expect(scaleOf(const Key('splash_logo_intro_scale')), closeTo(1.0, 0.001));
    expect(opacityOf(const Key('splash_logo_opacity')), 1.0);

    // Fase settle: sedikit membesar ke 1.03.
    await tester.pump(const Duration(milliseconds: 250));
    expect(scaleOf(const Key('splash_logo_intro_scale')), closeTo(1.03, 0.001));

    // Kembali tenang ke 1.0.
    await tester.pump(const Duration(milliseconds: 250));
    expect(scaleOf(const Key('splash_logo_intro_scale')), closeTo(1.0, 0.001));

    // Masuk fase zoom-in 500 ms: ikon membesar makin cepat.
    await tester.pump(const Duration(milliseconds: 100));
    // Total 1250 ms → masih jeda; belum zoom.
    expect(scaleOf(const Key('splash_logo_zoom_scale')), closeTo(1.0, 0.001));
    await tester.pump(const Duration(milliseconds: 200));
    // Total 1450 ms → zoom 100 ms dari 500 ms (z = 0.2).
    expect(
      scaleOf(const Key('splash_logo_zoom_scale')),
      closeTo(1 + 13 * Curves.easeInCubic.transform(0.2), 0.001),
    );

    // Di pertengahan zoom, teks sudah memudar dan ikon masih terlihat.
    await tester.pump(const Duration(milliseconds: 175));
    // Total 1625 ms → z = 0.55.
    expect(
      opacityOf(const Key('splash_wordmark_opacity')),
      closeTo(0.0, 0.001),
    );
    expect(opacityOf(const Key('splash_logo_opacity')), 1.0);
    expect(scaleOf(const Key('splash_logo_zoom_scale')), greaterThan(2.0));

    // Selesai: splash hilang, halaman utama tampil penuh.
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('HALAMAN UTAMA'), findsOneWidget);
  });

  testWidgets('SplashGate bisa dilewati dengan enabled: false', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashGate(
          enabled: false,
          child: Scaffold(body: Text('LANGSUNG')),
        ),
      ),
    );
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('LANGSUNG'), findsOneWidget);
  });
}
