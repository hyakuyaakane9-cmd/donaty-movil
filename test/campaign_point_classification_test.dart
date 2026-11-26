import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';

void main() {
  test('parses point totals and original donation details', () {
    final summary = CampaignPointClassificationSummary.fromJson({
      'puntoRecoleccion': {'_id': 'point-a', 'nombre': 'Punto A'},
      'categorias': [
        {
          'categoria': 'Muñecas',
          'cantidadTotal': 10,
          'detalles': [
            {
              'donacionId': 'donation-a',
              'donante': {'nombre': 'María', 'apellido': 'Pérez'},
              'producto': 'Barbie',
              'nombreBien': 'Barbie clásica',
              'cantidad': 6,
            },
          ],
        },
      ],
    });

    expect(summary.pointId, 'point-a');
    expect(summary.pointName, 'Punto A');
    expect(summary.categories.single.category, 'Muñecas');
    expect(summary.categories.single.quantityTotal, 10);
    expect(summary.categories.single.details.single.donorName, 'María Pérez');
    expect(summary.categories.single.details.single.product, 'Barbie');
    expect(summary.categories.single.details.single.itemName, 'Barbie clásica');
    expect(summary.categories.single.details.single.quantity, 6);
  });
}
