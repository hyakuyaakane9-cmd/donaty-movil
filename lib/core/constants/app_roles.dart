class AppRoles {
  AppRoles._();

  static const String donante = 'donante';
  static const String recolector = 'recolector';
  static const String admin = 'admin';

  static String normalize(String role) {
    final r = role.trim().toLowerCase();
    if (r.contains('admin')) return admin;
    if (r.contains('recolector')) return recolector;
    if (r.contains('donante')) return donante;
    return r;
  }

  static bool matches(String actual, String expected) =>
      normalize(actual) == normalize(expected);

  static String label(String role) {
    switch (normalize(role)) {
      case admin:
        return 'Administrador';
      case recolector:
        return 'Recolector';
      case donante:
        return 'Donante';
      default:
        return role;
    }
  }
}
