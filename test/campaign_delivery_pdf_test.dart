import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/campaigns/presentation/services/campaign_delivery_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'delivery PDF can be generated with delivery details and products',
    () async {
      final delivery = CampaignDelivery.fromJson({
        'entrega': {
          '_id': 'delivery-1',
          'recibeNombre': 'Ana Paz',
          'recibeIdentificacion': '1712345678',
          'recibeInstitucion': 'Centro de acopio',
          'fecha': '2026-11-08',
          'observacion': 'Productos recibidos.',
          'entregadoPor': 'Recolector principal',
        },
        'campana': {'_id': 'campaign-1'},
        'tablas': [
          {
            'clasificacion': 'Enlatados',
            'filas': [
              {'producto': 'Atún en agua', 'cantidad': 5},
              {'producto': 'Atún en agua', 'cantidad': 5},
            ],
            'total': 10,
          },
        ],
      });

      final bytes = await CampaignDeliveryPdf.generate(
        delivery,
        campaignName: 'Campaña de prueba',
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    },
  );
}
