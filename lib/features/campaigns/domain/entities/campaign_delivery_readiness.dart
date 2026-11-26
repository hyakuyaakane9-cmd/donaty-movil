import 'package:equatable/equatable.dart';

class CampaignDeliveryReadiness extends Equatable {
  final String campaignId;
  final bool canRegister;
  final bool isPrincipal;
  final bool campaignFinished;
  final bool allDonationsInDelivery;
  final int totalDonations;
  final int pendingDonations;
  final bool deliveryRegistered;
  final List<String> reasons;

  const CampaignDeliveryReadiness({
    required this.campaignId,
    required this.canRegister,
    required this.isPrincipal,
    required this.campaignFinished,
    required this.allDonationsInDelivery,
    required this.totalDonations,
    required this.pendingDonations,
    required this.deliveryRegistered,
    this.reasons = const [],
  });

  factory CampaignDeliveryReadiness.fromJson(Map value) {
    bool requiredBool(String key) {
      final item = value[key];
      if (item is! bool) {
        throw FormatException('Falta el indicador $key en la respuesta.');
      }
      return item;
    }

    int count(String key) {
      final item = value[key];
      if (item is! num || item < 0) {
        throw FormatException('El conteo $key no es válido.');
      }
      return item.toInt();
    }

    final rawReasons = value['motivos'];
    return CampaignDeliveryReadiness(
      campaignId: value['campanaId']?.toString() ?? '',
      canRegister: requiredBool('puedeRegistrarEntrega'),
      isPrincipal: requiredBool('esRecolectorPrincipal'),
      campaignFinished: requiredBool('campanaFinalizada'),
      allDonationsInDelivery: requiredBool('todasEnEntrega'),
      totalDonations: count('totalDonaciones'),
      pendingDonations: count('donacionesPendientes'),
      deliveryRegistered: requiredBool('entregaRegistrada'),
      reasons: rawReasons is List
          ? rawReasons.map((reason) => reason.toString()).toList()
          : const [],
    );
  }

  bool get eligible =>
      canRegister &&
      isPrincipal &&
      campaignFinished &&
      allDonationsInDelivery &&
      totalDonations > 0 &&
      pendingDonations == 0 &&
      !deliveryRegistered;

  @override
  List<Object?> get props => [
    campaignId,
    canRegister,
    isPrincipal,
    campaignFinished,
    allDonationsInDelivery,
    totalDonations,
    pendingDonations,
    deliveryRegistered,
    reasons,
  ];
}
