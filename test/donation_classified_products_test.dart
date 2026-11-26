import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/donations/data/models/donation_model.dart';

void main() {
  test('parses classified products returned in donation detail', () {
    final donation = DonationModel.fromJson({
      '_id': 'donation-1',
      'productosClasificados': [
        {
          '_id': 'product-1',
          'categoria': 'Enlatados',
          'producto': 'Atún',
          'nombreBien': 'Atún en agua',
          'cantidad': 10,
        },
      ],
    });

    expect(donation.classifiedProducts, hasLength(1));
    expect(donation.classifiedProducts.single.id, 'product-1');
    expect(donation.classifiedProducts.single.category, 'Enlatados');
    expect(donation.classifiedProducts.single.product, 'Atún');
    expect(donation.classifiedProducts.single.itemName, 'Atún en agua');
    expect(donation.classifiedProducts.single.quantity, 10);
  });

  test('parses evidence collector name without replacing its identifier', () {
    final donation = DonationModel.fromJson({
      '_id': 'donation-1',
      'evidencias': [
        {
          '_id': 'evidence-1',
          'etapa': 'recepcion',
          'imagenUrl': 'https://example.test/evidence.jpg',
          'recolector': {
            '_id': 'collector-1',
            'nombre': 'Ana',
            'apellido': 'Paz',
          },
        },
      ],
    });

    expect(donation.evidences, hasLength(1));
    expect(donation.evidences.single.collectorId, 'collector-1');
    expect(donation.evidences.single.collectorName, 'Ana Paz');
  });
}
