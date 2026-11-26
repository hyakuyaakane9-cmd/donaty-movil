import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/utils/form_validation.dart';

void main() {
  testWidgets('shows a local information modal for invalid form fields', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    var backendCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: Column(
              children: [
                TextFormField(
                  validator: (value) =>
                      value == null || value.isEmpty ? 'Campo requerido' : null,
                ),
                Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () async {
                      if (await validateFormWithInfo(context, formKey)) {
                        backendCalls++;
                      }
                    },
                    child: const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Campo requerido'), findsOneWidget);
    expect(
      find.text(
        'Revisa los campos marcados en rojo y corrige los errores antes de continuar.',
      ),
      findsOneWidget,
    );
    expect(backendCalls, 0);

    await tester.tap(find.text('Aceptar'));
    await tester.pumpAndSettle();
    expect(backendCalls, 0);
  });
}
