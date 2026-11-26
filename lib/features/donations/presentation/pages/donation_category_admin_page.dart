// PANTALLA: Donaciones del donante.
// FUNCIÓN: Filtrar, actualizar y abrir el detalle de sus donaciones.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donor_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';

enum _DonationFilter { all, pending, assigned, delivered, returns, finished }

class DonorDonationsPage extends StatefulWidget {
  final String? campaignId;

  const DonorDonationsPage({super.key, this.campaignId});

  @override
  State<DonorDonationsPage> createState() => _DonorDonationsPageState();
}

class _DonorDonationsPageState extends State<DonorDonationsPage> {
  _DonationFilter _filter = _DonationFilter.all;

  Future<void> _refresh() {
    final completer = Completer<void>();
    context.read<DonorDonationsBloc>().add(
      DonorDonationsRequested(silent: true, completer: completer),
    );
    return completer.future;
  }

  void _retry() {
    context.read<DonorDonationsBloc>().add(const DonorDonationsRequested());
  }

  void _open(Donation donation) {
    final bloc = context.read<DonorDonationsBloc>();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: DonorDonationDetailPage(donationId: donation.id),
        ),
      ),
    );
  }

  bool _matches(Donation donation, _DonationFilter filter) {
    switch (filter) {
      case _DonationFilter.all:
        return true;
      case _DonationFilter.pending:
        return donation.status == DonationStatus.pending;
      case _DonationFilter.assigned:
        return donation.status == DonationStatus.assigned;
      case _DonationFilter.delivered:
        return donation.status == DonationStatus.delivered;
      case _DonationFilter.returns:
        return donation.status == DonationStatus.returning ||
            donation.status == DonationStatus.returned;
      case _DonationFilter.finished:
        return donation.status == DonationStatus.finished;
    }
  }

  Widget _chip(String label, _DonationFilter filter, List<Donation> all) {
    final selected = _filter == filter;
    final count = all.where((donation) => _matches(donation, filter)).length;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: ChoiceChip(
          label: Text('$label ($count)'),
          selected: selected,
          showCheckmark: false,
          selectedColor: CampaignColors.primaryDark,
          backgroundColor: const Color(0xFFF2F4F7),
          elevation: selected ? 2 : 0,
          pressElevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          side: BorderSide(
            color: selected
                ? CampaignColors.primaryDark
                : CampaignColors.border,
            width: selected ? 1.5 : 1.0,
          ),
          labelStyle: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? Colors.white : CampaignColors.text,
          ),
          onSelected: (_) => setState(() => _filter = filter),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CampaignColors.background,
      appBar: DonatyAppBar(
        title: widget.campaignId == null
            ? 'Mis Donaciones'
            : 'Donaciones de Campaña',
        subtitle: widget.campaignId == null
            ? 'Historial y trazabilidad de tus aportes'
            : 'Donaciones filtradas por campaña',
        leading: widget.campaignId == null
            ? null
            : IconButton(
                tooltip: 'Volver',
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              ),
      ),
      body: BlocConsumer<DonorDonationsBloc, DonorDonationsState>(
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is DonorDonationsRefreshFailure) {
            AppDialog.info(
              context,
              state.message,
              title: 'No se pudo actualizar',
            );
          } else if (state is DonorActionFailure) {
            AppDialog.info(
              context,
              state.message,
              title: 'No se pudo completar la operación',
            );
          } else if (state is DonorActionSuccess) {
            AppDialog.info(
              context,
              state.message,
              title: state.kind == DonorActionKind.deleted
                  ? 'Donación eliminada'
                  : 'Donación guardada',
            );
          }
        },
        builder: (context, state) {
          if (state is DonorDonationsFailure) {
            return _ErrorView(message: state.message, onRetry: _retry);
          }
          if (state is! DonorDonationsLoaded) {
            return const Center(
              child: CircularProgressIndicator(
                color: CampaignColors.primaryDark,
              ),
            );
          }

          final all = widget.campaignId == null
              ? state.items
              : state.items
                    .where(
                      (donation) => donation.campanaId == widget.campaignId,
                    )
                    .toList();
          final visible = all
              .where((donation) => _matches(donation, _filter))
              .toList();

          return RefreshIndicator(
            onRefresh: _refresh,
            color: CampaignColors.primaryDark,
            backgroundColor: const Color(0xFFF2F4F7),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              children: [
                if (widget.campaignId == null) ...[
                  // Banner de Sincronización Discreto
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: CampaignColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: CampaignColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.sync,
                          color: CampaignColors.secondary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Copia local sincronizada',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: CampaignColors.primaryDark,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Trazabilidad institucional EPN',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: CampaignColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFFF2F4F7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _refresh,
                          child: const Text(
                            'Sincronizar',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: CampaignColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Chips de Filtro Deslizables Horizontalmente
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _chip('Todas', _DonationFilter.all, all),
                      _chip('Pendientes', _DonationFilter.pending, all),
                      _chip('Asignadas', _DonationFilter.assigned, all),
                      _chip('Entregadas', _DonationFilter.delivered, all),
                      _chip('Devoluciones', _DonationFilter.returns, all),
                      _chip('Finalizadas', _DonationFilter.finished, all),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                if (visible.isEmpty)
                  _EmptyView(hasDonations: all.isNotEmpty)
                else
                  ...visible.map(
                    (donation) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: DonationCard(
                        donation: donation,
                        onTap: () => _open(donation),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final bool hasDonations;
  const _EmptyView({required this.hasDonations});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 12),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F4F7),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.volunteer_activism_outlined,
            size: 48,
            color: CampaignColors.muted,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          hasDonations
              ? 'No hay donaciones con este filtro'
              : 'Aún no hay donaciones registradas.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: CampaignColors.text,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Desliza hacia abajo para actualizar el contenido.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: CampaignColors.muted),
        ),
      ],
    ),
  );
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.error.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'No se pudieron cargar tus donaciones',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: CampaignColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CampaignColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: CampaignColors.primaryDark,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text(
              'Reintentar',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}
