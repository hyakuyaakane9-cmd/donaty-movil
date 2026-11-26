import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:donaty_movil/core/widgets/app_dialog.dart';

void main() {
  testWidgets('messages are shown in a modal dialog, not a snackbar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => AppDialog.message(context, 'Mensaje de prueba'),
              child: const Text('Mostrar'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mostrar'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Mensaje de prueba'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.text('Aceptar'));
    await tester.pumpAndSettle();
  });
}
