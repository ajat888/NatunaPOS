import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natunapos/core/theme.dart';
import 'package:natunapos/screens/dashboard_screen.dart';

const previewDevices = <({String name, Size physical, double dpr})>[
  (name: 'vivo_v40_2400x1080', physical: Size(2400, 1080), dpr: 2.625),
  (name: 'samsung_tab_a9_1340x800', physical: Size(1340, 800), dpr: 1.5),
];

const sampleData = DashboardPreviewData(
  totalSales: 1250000,
  transactionCount: 42,
  totalExpenses: 180000,
);

ThemeData previewTheme() {
  final base = AppTheme.lightTheme;
  final titleStyle = base.appBarTheme.titleTextStyle;
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
    appBarTheme: base.appBarTheme.copyWith(
      titleTextStyle: titleStyle?.copyWith(fontFamily: 'Roboto'),
    ),
  );
}

void main() {
  setUpAll(() async {
    final bytes = await File('preview/assets/Roboto.ttf').readAsBytes();
    final loader = FontLoader('Roboto')
      ..addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
    await loader.load();
  });

  for (final device in previewDevices) {
    testWidgets('Dashboard ${device.name}', (WidgetTester tester) async {
      tester.view.physicalSize = device.physical;
      tester.view.devicePixelRatio = device.dpr;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: previewTheme(),
            home: const DashboardScreen(previewData: sampleData),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final path = 'build/tablet_preview/dashboard_${device.name}.png';
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundaryKey),
        );
        final image = await boundary.toImage(pixelRatio: device.dpr);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(path);
        await file.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
      });

      expect(File(path).existsSync(), isTrue);
    });
  }
}