class AdminEndpoints {
  AdminEndpoints._();

  static const String users = '/api/admin/usuarios';
  static const String recolectores = '/api/admin/recolectores';
  static const String collectorSearch = recolectores;

  static String userStatus(String role, String id) => '$users/$role/$id/estado';

  static String updateUser(String role, String id) => '$users/$role/$id';

  static String aprobarRecolector(String id) => '$recolectores/$id/status';

  static String rechazarRecolector(String id) => '$recolectores/$id/status';

  static String approveCollector(String id) => aprobarRecolector(id);

  static String rejectCollector(String id) => rechazarRecolector(id);
}
