import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/constants/api_constants.dart';
import 'package:donaty_movil/features/auth/data/models/auth_response_model.dart';

void main() {
  test('auth response retains access and refresh tokens', () {
    final response = AuthResponseModel.fromJson({
      'token': 'access-token',
      'refreshToken': 'refresh-token',
      '_id': 'user-1',
      'nombre': 'Ada',
      'correo': 'ada@example.com',
      'rol': 'donante',
    });

    expect(response.token, 'access-token');
    expect(response.refreshToken, 'refresh-token');
    expect(response.user.id, 'user-1');
  });

  test('refresh endpoint follows the authenticated account role', () {
    expect(ApiConstants.refreshPathFor('donante'), '/api/donante/refresh');
    expect(
      ApiConstants.refreshPathFor('recolector'),
      '/api/recolector/refresh',
    );
    expect(ApiConstants.refreshPathFor('admin'), '/api/admin/refresh');
  });

  test('pending approval is read as true when the backend marks it as pending', () {
    final user = AuthResponseModel.fromJson({
      'token': 'access-token',
      'refreshToken': 'refresh-token',
      '_id': 'user-2',
      'nombre': 'Ana',
      'correo': 'ana@example.com',
      'rol': 'recolector',
      'pendingApproval': true,
    }).user;

    expect(user.pendingApproval, isTrue);
    expect(user.role, 'recolector');
  });

}
