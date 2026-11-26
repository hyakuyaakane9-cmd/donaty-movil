import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/widgets/location_map_picker.dart';

void main() {
  testWidgets('collector requires real GPS and cannot choose a map point', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    LocationSelection? result;

    await _openPicker(tester, onResult: (value) => result = value);

    expect(find.byType(FlutterMap), findsOneWidget);
    final tileLayer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(
      tileLayer.urlTemplate,
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    );
    expect(find.text('Simular dentro de la EPN'), findsNothing);
    expect(find.text('Simular fuera de la EPN'), findsNothing);
    expect(
      tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .options
          .interactionOptions
          .flags,
      InteractiveFlag.none,
    );
    expect(find.text('Revisar y confirmar'), findsOneWidget);
    await tester.tap(find.text('Revisar y confirmar'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(result, isNull);
  });
}

Future<void> _openPicker(
  WidgetTester tester, {
  required ValueChanged<LocationSelection?> onResult,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () async {
                final result = await showDialog<LocationSelection>(
                  context: context,
                  builder: (_) => const LocationMapPicker(collectorMode: true),
                );
                onResult(result);
              },
              child: const Text('Abrir ubicación'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir ubicación'));
  await tester.pumpAndSettle();
}
