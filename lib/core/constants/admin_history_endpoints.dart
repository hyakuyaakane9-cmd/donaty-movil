class AdminHistoryEndpoints {
  AdminHistoryEndpoints._();

  static const String collectors = '/api/admin/historial/recolectores';
  static const String donors = '/api/admin/historial/donantes';

  static String collectorDetail(String id) =>
      '$collectors/${Uri.encodeComponent(id)}';

  static String donorDetail(String id) => '$donors/${Uri.encodeComponent(id)}';

  static String donorCampaignDonations(String donorId, String campaignId) =>
      '${donorDetail(donorId)}/campanas/${Uri.encodeComponent(campaignId)}/donaciones';

  static String donationTrace(String donationId) =>
      '/api/admin/historial/donaciones/${Uri.encodeComponent(donationId)}/trazabilidad';
}
