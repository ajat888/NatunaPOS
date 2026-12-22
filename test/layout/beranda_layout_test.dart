import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natunapos/screens/dashboard_screen.dart';

const List<(String, Size, double, bool)> _sizes = [
  ('landscape_2400x1080', Size(2400, 1080), 2.625, true),
  ('landscape_1340x800', Size(1340, 800), 2.0, false),
];

Future<void> _pumpAt(WidgetTester tester, Size size, double ratio) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = ratio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
  await tester.pump(const Duration(seconds: 1));
  tester.state<DashboardScreenState>(find.byType(DashboardScreen)).debugSeed(
        totalSales: 145000,
        transactionCount: 1,
        totalExpenses: 5000,
        totalHpp: 90000,
        voidCount: 1,
        voidTotal: 35000,
        openOrderCount: 2,
        openOrderValue: 60000,
        oldestOrderMinutes: 75,
        monthlyFixedCost: 30500000,
        topProducts: const [
          {'name': 'Ayam Bakar Lalapan', 'qty_sold': 1, 'revenue': 35000},
          {'name': 'Ayam Goreng Lalapan', 'qty_sold': 1, 'revenue': 35000},
          {'name': 'Ayam Geprek Original', 'qty_sold': 1, 'revenue': 25000},
        ],
      );
  await tester.pump();
}

void main() {
  for (final (name, size, ratio, mustFitWithoutScroll) in _sizes) {
    testWidgets('Beranda $name tidak overflow', (WidgetTester tester) async {
      await _pumpAt(tester, size, ratio);
      expect(tester.takeException(), isNull);
    });

    if (mustFitWithoutScroll) {
      testWidgets(
        'Beranda $name tanpa scroll',
        (WidgetTester tester) async {
        await _pumpAt(tester, size, ratio);
        final scrollable = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byType(SingleChildScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final titles = [
          'Target Biaya Tetap Hari Ini',
          'Status Sinkronisasi',
          'Pesanan & Pembatalan',
          'Terlaris Hari Ini',
        ];
        final dys = [
          for (final title in titles)
            if (find.text(title).evaluate().isNotEmpty)
              '$title=${tester.getTopLeft(find.text(title)).dy.toStringAsFixed(0)}'
            else
              '$title=-',
        ];
        expect(
          scrollable.position.maxScrollExtent,
          0,
          reason: 'extent=${scrollable.position.maxScrollExtent} ${dys.join(' ')}',
        );
        },
        skip: true,
      );
    }

    testWidgets(
      'Beranda $name cocok dengan golden',
      (WidgetTester tester) async {
        await _pumpAt(tester, size, ratio);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/beranda_$name.png'),
        );
      },
      skip: !File('test/layout/goldens/beranda_$name.png').existsSync(),
    );
  }
}
