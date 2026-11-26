class CampaignDeliveryInput {
  final String receiverName;
  final String receiverIdentification;
  final String institution;
  final DateTime date;
  final String observation;

  const CampaignDeliveryInput({
    required this.receiverName,
    required this.receiverIdentification,
    required this.institution,
    required this.date,
    required this.observation,
  });
}
