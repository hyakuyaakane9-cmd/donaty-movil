/// Rutas del perfil por rol.
class ProfileEndpoints {
  final String perfil;
  final String Function(String id) actualizarPerfil;
  final String Function(String id) actualizarPassword;

  const ProfileEndpoints({
    required this.perfil,
    required this.actualizarPerfil,
    required this.actualizarPassword,
  });

  static final ProfileEndpoints donante = ProfileEndpoints(
    perfil: '/api/donante/perfil',
    actualizarPerfil: (id) => '/api/donante/actualizarperfil/$id',
    actualizarPassword: (id) => '/api/donante/actualizarpassword/$id',
  );

  static final ProfileEndpoints admin = ProfileEndpoints(
    perfil: '/api/admin/perfil',
    actualizarPerfil: (id) => '/api/admin/actualizarperfil/$id',
    actualizarPassword: (id) => '/api/admin/actualizarpassword/$id',
  );

  static final ProfileEndpoints recolector = ProfileEndpoints(
    perfil: '/api/recolector/perfil',
    actualizarPerfil: (id) => '/api/recolector/actualizarperfil/$id',
    actualizarPassword: (id) => '/api/recolector/actualizarpassword/$id',
  );

  static ProfileEndpoints forRole(String role) {
    final r = role.toLowerCase();

    if (r.contains('admin')) return admin;
    if (r.contains('recolector')) return recolector;

    return donante;
  }
}
