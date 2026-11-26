import 'package:donaty_movil/features/auth/data/models/user_model.dart';

class AuthResponseModel {
  final String token;
  final String? refreshToken;
  final UserModel user;

  const AuthResponseModel({
    required this.token,
    required this.user,
    this.refreshToken,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    // Algunos servidores envuelven todo en "data".
    final root = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final token = (root['token'] ?? root['accessToken'] ?? root['access_token'])
        ?.toString();
    final refreshToken = root['refreshToken']?.toString();

    if (token == null || token.isEmpty) {
      throw const FormatException('Token no encontrado en la respuesta');
    }

    // Si no viene "user", intenta leer los datos del usuario desde la raíz.
    final userJson = root['user'] ?? root['usuario'] ?? root;

    return AuthResponseModel(
      token: token,
      refreshToken: refreshToken,
      user: UserModel.fromJson(userJson as Map<String, dynamic>),
    );
  }
}
