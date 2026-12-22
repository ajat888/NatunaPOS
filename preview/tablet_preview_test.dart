import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natunapos/core/theme.dart';
import 'package:natunapos/screens/dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<Size> previewSizes = [
  Size(390, 844),
  Size(800, 1280),
  Size(1280, 800),
  Size(960, 600),
];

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
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final bytes = await File('preview/assets/Roboto.ttf').readAsBytes();
    final loader = FontLoader('Roboto')
      ..addFont(Future.value(ByteData.view(Uint8List.fromList(bytes).buffer)));
    await loader.load();
  });

  for (final size in previewSizes) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('Dashboard $label', (WidgetTester tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: previewTheme(),
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      final path = 'build/tablet_preview/dashboard_$label.png';
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(boundaryKey),
        );
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File(path);
        await file.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
      });

      expect(File(path).existsSync(), isTrue);
    });
  }
}
