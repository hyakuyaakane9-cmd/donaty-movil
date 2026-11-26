import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:donaty_movil/core/utils/validators.dart';
import 'package:donaty_movil/core/widgets/password_strength_indicator.dart';

void main() {
  testWidgets('medium password strength is shown in yellow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PasswordStrengthIndicator(password: 'Aa1')),
      ),
    );

    expect(find.text('Media'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .color,
      passwordMediumStrengthColor,
    );
  });

  group('Validaciones del registro', () {
    test('permite dirección vacía solo cuando es opcional', () {
      expect(Validators.address('', required: false), isNull);
      expect(Validators.address(''), 'Ingresa tu dirección');
    });

    test('acepta dirección válida y rechaza texto demasiado largo', () {
      expect(Validators.address('Av. Amazonas 123'), isNull);
      expect(
        Validators.address('a' * 201),
        'La dirección es muy larga (máx. 200)',
      );
    });

    test('valida teléfono con exactamente diez dígitos', () {
      expect(Validators.phone('099 123 4567'), isNull);
      expect(
        Validators.phone('099123456'),
        'El teléfono debe tener exactamente 10 dígitos',
      );
      expect(
        Validators.phone('+593991234567'),
        'El teléfono debe tener exactamente 10 dígitos',
      );
      expect(Validators.optionalPhone(''), isNull);
      expect(
        Validators.phone('12AB'),
        'El teléfono debe tener exactamente 10 dígitos',
      );
    });

    test('acepta correo personal y rechaza formato inválido', () {
      expect(Validators.email('persona@gmail.com'), isNull);
      expect(Validators.email('persona@outlook.com'), isNull);
      expect(Validators.email('correo-invalido'), 'Correo no válido');
    });
  });
}
