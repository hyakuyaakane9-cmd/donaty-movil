import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';

void main() {
  test('parses serialized question types without losing camelCase types', () {
    final types = {
      'dropdown': DonationCategoryFieldType.dropdown,
      'multiSelect': DonationCategoryFieldType.multiSelect,
      'yesNo': DonationCategoryFieldType.yesNo,
      'longText': DonationCategoryFieldType.longText,
      'shortText': DonationCategoryFieldType.shortText,
    };

    for (final entry in types.entries) {
      final field = DonationCategoryField.fromJson({
        'key': entry.key,
        'label': entry.key,
        'type': entry.key,
      });

      expect(field.type, entry.value, reason: entry.key);
    }
  });
}
