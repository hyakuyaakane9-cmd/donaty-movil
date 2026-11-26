// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/main.dart';

void main() {
  testWidgets('muestra la pantalla de inicio de sesión', (
    WidgetTester tester,
  ) async {
    await initDependencies();
    await tester.pumpWidget(const MyApp());

    expect(find.text('Ingreso Institucional'), findsOneWidget);
    expect(find.text('Correo Institucional (@epn.edu.ec)'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
  });
}
