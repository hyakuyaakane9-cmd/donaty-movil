import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';

void main() {
  test('parses delivery registration fields and table rows', () {
    final delivery = CampaignDelivery.fromJson({
      'entrega': {
        '_id': 'delivery-1',
        'recibeNombre': 'Ana Pérez',
        'recibeIdentificacion': '1712345678',
        'recibeInstitucion': 'Fundación de prueba',
        'fecha': '2026-10-12',
        'observacion': 'Entrega verificada.',
        'entregadoPor': 'Recolector principal',
      },
      'campana': {'_id': 'campaign-1'},
      'tablas': [
        {
          'clasificacion': 'Peluches',
          'filas': [
            {'producto': 'Peluche', 'cantidad': 2},
            {'producto': 'Peluche', 'cantidad': 3},
          ],
          'total': 5,
        },
      ],
    });

    expect(delivery.registered, isTrue);
    expect(delivery.campaignId, 'campaign-1');
    expect(delivery.receiver, 'Ana Pérez');
    expect(delivery.recipientIdentification, '1712345678');
    expect(delivery.institution, 'Fundación de prueba');
    expect(delivery.date, DateTime(2026, 10, 12));
    expect(delivery.observation, 'Entrega verificada.');
    expect(delivery.principalCollector, 'Recolector principal');
    expect(delivery.tables.single.rows, hasLength(2));
    expect(delivery.tables.single.total, 5);
  });

  test('parses the backend delivery lookup response without a delivery id', () {
    final delivery = CampaignDelivery.fromJson({
      'entrega': {
        'recibeNombre': 'Ana Pérez',
        'recibeIdentificacion': '1712345678',
        'recibeInstitucion': 'Fundación de prueba',
        'fecha': '2026-10-12',
        'observacion': 'Entrega verificada.',
        'entregadoPor': 'Recolector principal',
      },
      'campana': {'id': 'campaign-1', 'nombre': 'Campaña de prueba'},
      'tablas': [
        {
          'clasificacion': 'Peluches',
          'filas': [
            {'producto': 'Peluche', 'cantidad': 2},
            {'producto': 'Peluche', 'cantidad': 3},
          ],
          'total': 5,
        },
      ],
    });

    expect(delivery.registered, isTrue);
    expect(delivery.id, isEmpty);
    expect(delivery.campaignId, 'campaign-1');
    expect(delivery.receiver, 'Ana Pérez');
    expect(delivery.tables.single.rows, hasLength(2));
    expect(delivery.tables.single.total, 5);
  });

  test('parses admin products and retains each donation collector trace', () {
    final delivery = CampaignDelivery.fromJson({
      '_id': 'delivery-1',
      'receptor': 'Fundación',
      'recolectorPrincipal': {
        '_id': 'collector-main',
        'nombre': 'Ramiro',
        'apellido': 'Paz',
      },
      'productos': [
        {
          'nombreBien': 'Atún',
          'categoria': 'Alimentos',
          'cantidad': 9,
          'donaciones': [
            {'_id': 'donation-1'},
          ],
        },
      ],
      'donaciones': [
        {
          'donacion': {'_id': 'donation-1'},
          'recolectorAsignado': {
            '_id': 'collector-original',
            'nombre': 'Pepito',
            'apellido': 'López',
          },
          'estado': 'en_entrega',
        },
      ],
    });

    expect(delivery.registered, isTrue);
    expect(delivery.principalCollector, 'Ramiro Paz');
    expect(delivery.products.single.name, 'Atún');
    expect(delivery.products.single.quantity, 9);
    expect(delivery.products.single.donationIds, ['donation-1']);
    expect(delivery.donationTraces.single.collectorName, 'Pepito López');
  });

  test('parses an unregistered response without inventing a record', () {
    final delivery = CampaignDelivery.fromJson({
      'registrada': false,
      'mensaje': 'Aún no registrada',
    });

    expect(delivery.registered, isFalse);
    expect(delivery.message, 'Aún no registrada');
    expect(delivery.id, isEmpty);
  });

  test('keeps missing consolidated product quantities unavailable', () {
    final delivery = CampaignDelivery.fromJson({
      'registrada': true,
      'productos': [
        {'nombreBien': 'Atún', 'cantidad': null},
      ],
    });

    expect(delivery.products.single.quantity, isNull);
  });
}
