class CampaignEndpoints {
  CampaignEndpoints._();

  // ⚠️ Ajusta a la ruta real de campañas del servidor.
  static const String list = '/api/campanas';
  static const String history = '/api/campanas/historial';
  static String collectorDonationHistory(String id) =>
      '/api/campanas/$id/historial-recolector';
  static String campaignDeliveryReadiness(String id) =>
      '/api/campanas/$id/entrega-general/estado';
  static String registerCampaignDelivery(String id) =>
      '/api/campanas/$id/entrega';
  static String campaignDelivery(String id) => '/api/campanas/$id/entrega';
  static String campaignClassifications(String id) =>
      '/api/campanas/$id/clasificaciones';
}
