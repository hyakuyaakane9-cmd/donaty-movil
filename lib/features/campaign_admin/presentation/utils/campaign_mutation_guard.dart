import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/campaign_admin/domain/usecases/campaign_admin_usecases.dart';

class CampaignMutationCheck {
  final bool allowed;
  final String? message;
  final String title;

  const CampaignMutationCheck._({
    required this.allowed,
    this.message,
    this.title = 'Campaña finalizada',
  });
}

Future<CampaignMutationCheck> checkCampaignIsEditable({
  required String campaignId,
  bool knownFinalized = false,
}) async {
  if (knownFinalized) {
    return const CampaignMutationCheck._(
      allowed: false,
      message: 'La campaña ya finalizó y no admite modificaciones.',
    );
  }

  try {
    final campaigns = await sl<GetAdminCampaignsUseCase>()();
    final matches = campaigns.where((item) => item.id == campaignId);
    final campaign = matches.isEmpty ? null : matches.first;
    if (campaign == null || campaign.isClosed) {
      return CampaignMutationCheck._(
        allowed: false,
        message: campaign == null
            ? 'No se pudo verificar el estado actual de la campaña. No se realizaron cambios.'
            : 'La campaña ya finalizó y no admite modificaciones.',
        title: campaign == null ? 'No se pudo verificar' : 'Campaña finalizada',
      );
    }
    return const CampaignMutationCheck._(allowed: true);
  } catch (_) {
    return const CampaignMutationCheck._(
      allowed: false,
      message:
          'No se pudo verificar el estado actual de la campaña. No se realizaron cambios.',
      title: 'No se pudo verificar',
    );
  }
}
