import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/admin_campaign_widgets.dart';

void main() {
  const finalizedCampaign = AdminCampaign(
    id: 'campaign-1',
    nombre: 'Campaña finalizada',
    estado: 'finalizada',
    deliveryRegistered: true,
    cerrada: true,
  );

  testWidgets('finalized admin card only offers details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminCampaignCard(
            campaign: finalizedCampaign,
            busy: false,
            onTap: () {},
            onEdit: () {},
            onToggle: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Detalles'), findsOneWidget);
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Ver PDF'), findsNothing);
    expect(
      find.byKey(const ValueKey('admin-campaign-edit-button')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('admin-campaign-delivery-pdf')),
      findsNothing,
    );
    expect(find.byType(Switch), findsNothing);
  });

  testWidgets('finalized collector card keeps its delivery action', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdminCampaignCard(
            campaign: finalizedCampaign,
            busy: false,
            showAdminActions: false,
            deliveryAction: TextButton(
              onPressed: () {},
              child: const Text('Entregar donaciones'),
            ),
            onTap: () {},
            onEdit: () {},
            onToggle: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Detalles'), findsOneWidget);
    expect(find.text('Entregar donaciones'), findsOneWidget);
  });
}
