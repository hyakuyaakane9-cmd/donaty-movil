import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaigns/data/models/campaign_history_entry_model.dart';

void main() {
  test('retains a campaign image returned in the campaign history', () {
    final entry = CampaignHistoryEntryModel.fromJson({
      '_id': 'campaign-1',
      'nombre': 'Campaña',
      'imagen': '',
      'imagenUrl': 'https://cdn.example.test/campaign.jpg',
    });

    expect(entry.imageUrl, 'https://cdn.example.test/campaign.jpg');
  });
}
