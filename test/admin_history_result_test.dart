import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/admin_history/data/datasources/admin_history_remote_datasource.dart';

void main() {
  test('admin history response keeps the backend paging payload shape', () {
    final result = AdminHistoryPageResult.fromJson({
      'items': [
        {
          '_id': 'u1',
          'nombre': 'Ana',
          'apellido': 'Pérez',
          'email': 'ana@example.com',
          'estadoCuenta': true,
          'totalCampanas': 2,
          'totalDonaciones': 5,
        },
      ],
      'total': 1,
      'page': 1,
      'totalPages': 1,
    });

    expect(result.total, 1);
    expect(result.page, 1);
    expect(result.totalPages, 1);
    expect(result.items.length, 1);
    expect(result.items.first['_id'], 'u1');
  });

  test('admin history result accepts default values when pagination is missing', () {
    final result = AdminHistoryPageResult.fromJson({
      'items': [
        {'_id': 'u2', 'nombre': 'Luis'},
      ],
      'total': 10,
    });

    expect(result.page, 1);
    expect(result.totalPages, 0);
    expect(result.items.first['nombre'], 'Luis');
  });
}
