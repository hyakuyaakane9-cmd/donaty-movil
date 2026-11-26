import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_classification.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/classified_products_dialog.dart';

void main() {
  testWidgets('classification keeps the donor quantity unchanged', (
    tester,
  ) async {
    final donation = Donation(
      id: 'donation-1',
      categoria: 'Juguetes',
      nombreBien: 'Peluche de oso',
      cantidad: 6,
      donanteNombre: 'María',
    );
    List<ClassifiedProduct>? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showClassifiedProductsDialog(context, donation);
              },
              child: const Text('Abrir clasificación'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir clasificación'));
    await tester.pumpAndSettle();
    expect(find.text('Donación de María'), findsOneWidget);
    expect(find.text('Producto recibido: Peluche de oso'), findsOneWidget);
    expect(find.text('Cantidad total: 6 unidades'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'Peluches');
    await tester.tap(find.text('Guardar clasificación'));
    await tester.pumpAndSettle();

    expect(result, hasLength(1));
    final classified = result!.single;
    expect(classified.category, 'Peluches');
    expect(classified.quantity, 6);
    expect(classified.itemName, 'Peluche de oso');
  });

  testWidgets('classification suggestions come from the donation point', (
    tester,
  ) async {
    final donation = Donation(
      id: 'donation-2',
      campanaId: 'campaign-1',
      puntoRecoleccionId: 'point-a',
      nombreBien: 'Muñeca de trapo',
      cantidad: 4,
    );
    List<ClassifiedProduct>? result;
    final pointSummary = CampaignPointClassificationSummary(
      pointId: 'point-a',
      pointName: 'Punto A',
      categories: [
        CampaignCategoryClassificationSummary(
          id: 'classification-munecas',
          category: 'Muñecas',
          quantityTotal: 6,
          details: [
            const CampaignClassifiedDonationDetail(
              donationId: 'donation-1',
              donorName: 'María Pérez',
              product: 'Barbie',
              itemName: 'Barbie',
              quantity: 6,
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showClassifiedProductsDialog(
                  context,
                  donation,
                  pointSummaries: [pointSummary],
                );
              },
              child: const Text('Abrir clasificación'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir clasificación'));
    await tester.pumpAndSettle();
    expect(find.text('Clasificación registrada en este punto'), findsOneWidget);
    expect(find.text('María Pérez • Barbie • 6 unidades'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
    final selector = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(selector);
    await tester.pumpAndSettle();
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muñecas · 6').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar clasificación'));
    await tester.pumpAndSettle();

    expect(result, hasLength(1));
    expect(result!.single.category, 'Muñecas');
    expect(result!.single.classificationId, 'classification-munecas');
    expect(result!.single.quantity, 4);
    expect(result!.single.itemName, 'Muñeca de trapo');
  });

  testWidgets('reuses classification id and previews updated total', (
    tester,
  ) async {
    final donation = Donation(
      id: 'donation-3',
      campanaId: 'campaign-1',
      puntoRecoleccionId: 'point-1',
      nombreBien: 'Peluche pequeño',
      cantidad: 2,
    );
    List<ClassifiedProduct>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showClassifiedProductsDialog(
                  context,
                  donation,
                  classifications: const [
                    CampaignClassification(
                      id: 'classification-1',
                      name: 'Peluches',
                      total: 7,
                    ),
                  ],
                );
              },
              child: const Text('Abrir clasificación'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir clasificación'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    final selector = find.byType(DropdownButtonFormField<String>);
    await tester.ensureVisible(selector);
    await tester.pumpAndSettle();
    await tester.tap(selector);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Peluches · 7').last);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Total acumulado de esta clasificación tras guardar: 9 unidades',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Guardar clasificación'));
    await tester.pumpAndSettle();

    expect(result!.single.classificationId, 'classification-1');
    expect(result!.single.quantity, 2);
  });

  testWidgets('existing donation classification is preselected', (
    tester,
  ) async {
    final donation = Donation(
      id: 'donation-4',
      nombreBien: 'Peluche',
      cantidad: 1,
      classifiedProducts: const [
        ClassifiedProduct(
          classificationId: 'classification-1',
          category: 'Peluches',
          product: 'Peluche',
          itemName: 'Peluche',
          quantity: 1,
        ),
      ],
    );
    List<ClassifiedProduct>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showClassifiedProductsDialog(
                  context,
                  donation,
                  classifications: const [
                    CampaignClassification(
                      id: 'classification-1',
                      name: 'Peluches',
                      total: 4,
                    ),
                  ],
                );
              },
              child: const Text('Abrir clasificación'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir clasificación'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('Peluches · 4'), findsOneWidget);
    await tester.tap(find.text('Guardar clasificación'));
    await tester.pumpAndSettle();

    expect(result!.single.classificationId, 'classification-1');
  });

  testWidgets('classification matches existing category by ID, not name', (
    tester,
  ) async {
    final donation = Donation(
      id: 'donation-name-only',
      nombreBien: 'Peluche',
      cantidad: 1,
      classifiedProducts: const [
        ClassifiedProduct(
          category: 'Peluches',
          product: 'Peluche',
          itemName: 'Peluche',
          quantity: 1,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showClassifiedProductsDialog(
                context,
                donation,
                classifications: const [
                  CampaignClassification(
                    id: 'classification-1',
                    name: 'Peluches',
                    total: 4,
                  ),
                ],
              ),
              child: const Text('Abrir clasificación'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir clasificación'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
  });

  testWidgets('new classification field appears only after requesting one', (
    tester,
  ) async {
    final donation = Donation(
      id: 'donation-5',
      nombreBien: 'Muñeca',
      cantidad: 2,
    );
    List<ClassifiedProduct>? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showClassifiedProductsDialog(
                  context,
                  donation,
                  classifications: const [
                    CampaignClassification(
                      id: 'classification-1',
                      name: 'Peluches',
                      total: 4,
                    ),
                  ],
                );
              },
              child: const Text('Abrir clasificación'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir clasificación'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Agregar otro producto'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Muñecas');
    await tester.tap(find.text('Guardar clasificación'));
    await tester.pumpAndSettle();

    expect(result!.single.classificationId, isEmpty);
    expect(result!.single.category, 'Muñecas');
  });
}
