import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/campaigns/presentation/widgets/campaign_cover_image.dart';

void main() {
  test('resolves a relative campaign image against the API host', () {
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://api.example.test');

    expect(
      resolveCampaignImageUrl('/uploads/campaign-cover.jpg'),
      'https://api.example.test/uploads/campaign-cover.jpg',
    );
  });

  test('preserves an absolute campaign image URL', () {
    expect(
      resolveCampaignImageUrl('https://cdn.example.test/campaign-cover.jpg'),
      'https://cdn.example.test/campaign-cover.jpg',
    );
  });

  test('resolves an empty image URL to an empty string', () {
    expect(resolveCampaignImageUrl('  '), isEmpty);
  });
}
