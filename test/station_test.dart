import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neon_underflow/main.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('campaign opens with the latest unlocked sector visible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 750);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          for (var index = 0; index < 8; index++) 'sector_$index': 40,
        });

    await tester.pumpWidget(const UnderflowApp());
    await tester.pumpAndSettle();

    final latest = find.text('Night Current').hitTestable();
    expect(latest, findsOneWidget);
    expect(find.text('Intake').hitTestable(), findsNothing);
    expect(
      tester
          .widget<ListView>(find.byType(ListView))
          .childrenDelegate
          .estimatedChildCount,
      12,
    );
    expect(find.text('Coming soon'), findsNothing);
    await tester.tap(latest);
    await tester.pumpAndSettle();
    expect(find.text('Night Current'), findsOneWidget);
    expect(find.text('SECTOR 9 / 100'), findsOneWidget);
  });

  testWidgets('completed campaign opens at the coming soon gate', (
    tester,
  ) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          for (var index = 0; index < 100; index++) 'sector_$index': 40,
        });
    await tester.pumpWidget(const UnderflowApp());
    await tester.pumpAndSettle();

    expect(find.text('Coming soon').hitTestable(), findsOneWidget);
    expect(find.text('Campaign complete'), findsOneWidget);
  });

  testWidgets('mobile controls move, undo and restore sector progress', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 750);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'sector_0': 15});
    await tester.pumpWidget(const UnderflowApp());
    await tester.pumpAndSettle();

    expect(find.text('Neon Underflow'), findsOneWidget);
    expect(find.text('Switchback'), findsOneWidget);
    expect(find.text('Locked'), findsWidgets);
    await tester.tap(find.text('Intake'));
    await tester.pumpAndSettle();
    expect(find.text('Intake'), findsOneWidget);
    expect(find.text('BEST  15 TURNS'), findsOneWidget);

    await tester.tap(find.byTooltip('Move right'));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byTooltip('Undo move'));
    await tester.pumpAndSettle();
    expect(find.text('Previous turn restored.'), findsOneWidget);

    final map = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is SectorPainter,
    );
    await tester.drag(map, const Offset(42, 0));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Neon Underflow'), findsOneWidget);
  });
}
