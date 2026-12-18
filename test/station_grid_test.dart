import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_wash_control/entity/entity.dart';
import 'package:mobile_wash_control/mobile/widgets/common/content_container.dart';
import 'package:mobile_wash_control/mobile/widgets/overview/station_grid.dart';
import 'package:mobile_wash_control/styles/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestTranslations extends AssetLoader {
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      jsonDecode(File('$path/$locale.json').readAsStringSync());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  final stations = List.generate(
    16,
    (i) => Station(
      id: i + 1,
      hash: 'hash-$i',
      name: i == 0 ? 'Пост 1' : '${i + 1}',
      status: i == 4 ? 'offline' : 'online',
      currentBalance: switch (i) {
        0 => 123456789,
        2 => 300,
        4 => 640,
        _ => -1,
      },
      currentProgramName: switch (i) {
        0 => 'Вода под высоким давлением',
        2 => 'Пауза',
        4 => 'Осмос',
        _ => null,
      },
    ),
  );

  Future<void> showGrid(
    WidgetTester tester,
    ValueChanged<Station> onTap,
  ) async {
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('ru')],
        startLocale: const Locale('ru'),
        path: 'assets/translations',
        assetLoader: _TestTranslations(),
        child: Builder(
          builder: (context) => MaterialApp(
            theme: AppTheme.build(),
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            locale: context.locale,
            home: Scaffold(
              body: ContentContainer(
                maxWidth: 2160,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: StationGrid(stations: stations, onSelected: onTap),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('adapts the column count to the available width', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await showGrid(tester, (_) {});
    for (final (width, columns) in [
      (320, 2),
      (500, 2),
      (768, 2),
      (1088, 3),
      (1440, 4),
      (1920, 6),
      (2560, 7),
    ]) {
      await tester.binding.setSurfaceSize(Size(width.toDouble(), 850));
      await tester.pumpAndSettle();
      final cards = find.byType(StationCard);
      final first = tester.getTopLeft(cards.first);
      expect(tester.getTopLeft(cards.at(columns - 1)).dy, first.dy);
      final nextRow = tester.getTopLeft(cards.at(columns));
      expect(nextRow.dx, first.dx);
      expect(nextRow.dy, greaterThan(first.dy));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('shows station details and selects the tapped station', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(320, 700));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    Station? selected;
    await showGrid(tester, (station) => selected = station);
    expect(find.text('Пост 1'), findsOneWidget);
    expect(find.text('123\u00a0456\u00a0789'), findsOneWidget);
    expect(find.text('Вода под высоким давлением'), findsOneWidget);
    final second = find.byType(StationCard).at(1);
    expect(
      find.descendant(of: second, matching: find.text('0')),
      findsOneWidget,
    );
    await tester.tap(
      find.descendant(of: second, matching: find.text('Ожидание клиента')),
    );
    expect(selected, same(stations[1]));
    expect(tester.takeException(), isNull);
  });

  testWidgets('distinguishes running, available, paused and offline stations', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(1088, 665));
    await showGrid(tester, (_) {});
    final cards = find.byType(StationCard);
    for (final (index, label) in [
      (0, 'Работает'),
      (1, 'Свободен'),
      (2, 'Пауза'),
      (2, '300'),
      (4, 'Нет связи'),
      (4, '—'),
      (4, 'Нет данных'),
    ]) {
      expect(
        find.descendant(of: cards.at(index), matching: find.text(label)),
        findsWidgets,
      );
    }
    expect(find.text('Осмос'), findsNothing);
    expect(find.text('640'), findsNothing);
  });
}
