class DonationEndpoints {
  DonationEndpoints._();

  // Donante con cuenta.
  static const String mine = '/api/donacion/mis';
  static const String create = '/api/donacion';
  static const String analyzeImage = '/api/donacion/analizar-imagen';

  static String update(String id) => '/api/donacion/$id';
  static String delete(String id) => '/api/donacion/$id';

  // Recolector: registrar donación de una persona sin cuenta.
  static const String registerForExternalDonor =
      '/api/donacion/registrar-por-recolector';

  // Recolector: consultar y gestionar recogidas.
  static const String assigned = '/api/donacion/asignadas';
  static const String collectorAssignments =
      '/api/recolector/asignaciones-vigentes';
  static String detail(String id) => '/api/donacion/$id';

  static String markPendingPickup(String id) =>
      '/api/donacion/$id/pendiente-recoleccion';
  static String collect(String id) => '/api/donacion/$id/recolectar';
  static String classify(String id) => '/api/donacion/$id/clasificar';
  static String startDelivery(String id) => '/api/donacion/$id/iniciar-entrega';
  static String deliver(String id) => '/api/donacion/$id/entregar';

  static String returnDonation(String id) => '/api/donacion/$id/devolucion';

  static String confirmReturn(String id) =>
      '/api/donacion/$id/confirmar-devolucion';
}
