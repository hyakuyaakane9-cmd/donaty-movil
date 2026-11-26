import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/widgets/local_image_picker_field.dart';

void main() {
  testWidgets('supports choosing the saved donation photo from the gallery', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LocalImagePickerField(
            onChanged: (_) {},
            initialImageUrl: 'https://example.test/donation.jpg',
            galleryButtonLabel: 'Elegir foto existente',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Elegir foto existente'), findsOneWidget);
    expect(find.text('Tomar foto'), findsOneWidget);
  });

  for (final width in [260.0, 360.0, 800.0]) {
    testWidgets('photo actions are centered at width $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: LocalImagePickerField(onChanged: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final actions = find.byKey(const ValueKey('image-picker-actions'));
      final camera = find.byKey(const ValueKey('image-picker-camera-button'));
      final gallery = find.byKey(const ValueKey('image-picker-gallery-button'));
      final actionsRect = tester.getRect(actions);
      final previewRect = tester.getRect(
        find.byKey(const ValueKey('donation-photo-preview')),
      );
      final buttonRects = [tester.getRect(camera), tester.getRect(gallery)];
      final left = buttonRects
          .map((rect) => rect.left)
          .reduce((a, b) => a < b ? a : b);
      final right = buttonRects
          .map((rect) => rect.right)
          .reduce((a, b) => a > b ? a : b);

      expect(buttonRects, hasLength(2));
      expect(find.text('Tomar foto'), findsOneWidget);
      expect(find.text('Galería'), findsOneWidget);
      expect(((left + right) / 2 - actionsRect.center.dx).abs(), lessThan(1));
      expect(((left + right) / 2 - previewRect.center.dx).abs(), lessThan(1));
      final wrap = tester.widget<Wrap>(
        find.descendant(of: actions, matching: find.byType(Wrap)),
      );
      expect(wrap.alignment, WrapAlignment.center);
      expect(wrap.runAlignment, WrapAlignment.center);
      expect(wrap.crossAxisAlignment, WrapCrossAlignment.center);
      expect(wrap.runSpacing, 8);
    });
  }
}
