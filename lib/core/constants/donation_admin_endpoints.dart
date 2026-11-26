class DonationAdminEndpoints {
  DonationAdminEndpoints._();

  static const String base = '/api/donaciones-fisicas';

  static const String list = '$base/admin/lista';
  static const String collectors = '$base/admin/recolectores';

  static String assign(String id) => '$base/$id/admin-asignar';
}
