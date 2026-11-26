import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';
import 'package:donaty_movil/features/qr_scan/presentation/bloc/qr_scan_bloc.dart';
import 'package:donaty_movil/features/qr_scan/presentation/pages/qr_scan_page.dart';

/// Contenido de la pestaña "Escanear QR". La cámara NO se abre aquí: solo al
/// tocar el botón, para que el permiso se pida cuando se abre el escáner.
class QrEntryPage extends StatelessWidget {
  final String role;

  const QrEntryPage({super.key, required this.role});

  String get _description {
    switch (AppRoles.normalize(role)) {
      case AppRoles.admin:
        return 'Escanea el código QR de cualquier donación para consultar su '
            'información al instante.';
      case AppRoles.recolector:
        return 'Escanea el código QR de las donaciones que te fueron asignadas '
            'para consultar su información.';
      default:
        return 'Escanea el código QR de tus donaciones para consultar su '
            'información al instante.';
    }
  }

  void _openScanner(BuildContext context, {Set<String>? allowedDonationIds}) {
    final collectorDonationsBloc =
        AppRoles.normalize(role) == AppRoles.recolector
        ? context.read<CollectorDonationsBloc>()
        : null;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => sl<QrScanBloc>(),
          child: QrScanPage(
            role: role,
            allowedDonationIds: allowedDonationIds,
            collectorDonationsBloc: collectorDonationsBloc,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDonor = AppRoles.normalize(role) == AppRoles.donante;
    final donorState = isDonor
        ? context.watch<DonorDonationsBloc>().state
        : null;
    final allowedDonationIds = donorState is DonorDonationsLoaded
        ? donorState.items.map((donation) => donation.id).toSet()
        : null;

    return Container(
      color: kDonationBg,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: CampaignColors.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.qr_code_scanner,
                  size: 72,
                  color: CampaignColors.primary,
                ),
              ),
              const SizedBox(height: 24),
              const SizedBox(height: 8),
              Text(
                _description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: CampaignColors.muted,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: CampaignColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: isDonor && allowedDonationIds == null
                      ? null
                      : () => _openScanner(
                          context,
                          allowedDonationIds: allowedDonationIds,
                        ),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Abrir escáner'),
                ),
              ),
              if (isDonor && allowedDonationIds == null) ...[
                const SizedBox(height: 10),
                Text(
                  donorState is DonorDonationsFailure
                      ? 'No se pudieron validar tus donaciones. '
                            'Actualiza la lista e inténtalo nuevamente.'
                      : 'Cargando tus donaciones para validar el acceso al QR.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: CampaignColors.muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
