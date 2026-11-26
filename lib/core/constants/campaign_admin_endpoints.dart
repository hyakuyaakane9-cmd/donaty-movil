class CampaignAdminEndpoints {
  CampaignAdminEndpoints._();

  static const String list = '/api/campanas/admin/lista';
  static const String create = '/api/campanas';
  static const String history = '/api/campanas/historial';

  static String update(String id) => '/api/campanas/$id';
  static String delete(String id) => '/api/campanas/$id';
  static String donations(String id) => '/api/campanas/$id/donaciones';
  static String collectorDonationsHistory(String id) =>
      '/api/campanas/$id/historial-recolector';
  static String collectionPoints(String campaignId) =>
      '/api/campanas/$campaignId/puntos';
  static String collectionPoint(String campaignId, String pointId) =>
      '/api/campanas/$campaignId/puntos/$pointId';
  static String distributeCollectors(String campaignId) =>
      '/api/campanas/$campaignId/distribucion-recolectores';
  static String collectorDistribution(String campaignId) =>
      '/api/campanas/$campaignId/distribucion-recolectores';
  static String collectorLocations(String campaignId) =>
      '/api/campanas/$campaignId/ubicaciones-recolectores';
  static String reassignCollector(String campaignId, String pointId) =>
      '/api/campanas/$campaignId/puntos/$pointId/reasignar';
  static String removeCollector(String campaignId, String collectorId) =>
      '/api/campanas/$campaignId/recolectores/$collectorId';
}
