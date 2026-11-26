import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/widgets/remote_image.dart';
import 'package:donaty_movil/features/donations/data/models/donation_model.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';

void main() {
  testWidgets('renders delivery photos in compact and detail views', (
    tester,
  ) async {
    final donation = DonationModel.fromJson({
      '_id': 'donation-1',
      'evidencias': [
        {
          'etapa': 'finalizacion',
          'imagenUrl': 'https://example.test/uploads/delivery-1.jpg',
        },
        {
          'etapa': 'entrega',
          'imagenUrl': 'https://example.test/uploads/delivery-2.jpg',
        },
        {
          'etapa': 'recepcion',
          'imagenUrl': 'https://example.test/uploads/reception.jpg',
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              DonationDeliveryEvidenceSection(
                donation: donation,
                compact: true,
              ),
              DonationDeliveryEvidenceSection(donation: donation),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Fotografías de entrega'), findsNWidgets(2));
    expect(find.byType(RemoteImage), findsNWidgets(4));
  });

  testWidgets('does not show an evidence section when a donation has none', (
    tester,
  ) async {
    final donation = DonationModel.fromJson({'_id': 'donation-2'});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DonationDeliveryEvidenceSection(donation: donation),
        ),
      ),
    );

    expect(find.text('Fotografías de entrega'), findsNothing);
    expect(find.byType(RemoteImage), findsNothing);
  });
}
