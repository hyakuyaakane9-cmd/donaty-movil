import 'dart:async';
// PANTALLA: Listado de campañas para donantes y recolectores.
// FUNCIÓN: Buscar, filtrar y abrir el detalle de una campaña.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/presentation/bloc/campaigns_bloc.dart';
import 'package:donaty_movil/features/campaigns/presentation/pages/campaign_detail_page.dart';
import 'package:donaty_movil/features/campaigns/presentation/widgets/campaign_card.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';

class CampaignsPage extends StatefulWidget {
  final String role;
  final String userId;

  const CampaignsPage({super.key, this.role = 'donante', this.userId = ''});

  @override
  State<CampaignsPage> createState() => _CampaignsPageState();
}

class _CampaignsPageState extends State<CampaignsPage> {
  /// null = todas
  CampaignStatus? _filter;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool get _isDonor => AppRoles.normalize(widget.role) == AppRoles.donante;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    final campaignsCompleter = Completer<void>();
    context.read<CampaignsBloc>().add(
      CampaignsRequested(
        silent: true,
        completer: campaignsCompleter,
        includeDonorHistory: _isDonor,
      ),
    );
    if (!_isDonor) {
      return campaignsCompleter.future;
    }

    final donationsCompleter = Completer<void>();
    context.read<DonorDonationsBloc>().add(
      DonorDonationsRequested(silent: true, completer: donationsCompleter),
    );
    return Future.wait<void>([
      campaignsCompleter.future,
      donationsCompleter.future,
    ]).then<void>((_) {});
  }

  void _retry() {
    context.read<CampaignsBloc>().add(
      CampaignsRequested(includeDonorHistory: _isDonor),
    );
    if (_isDonor) {
      context.read<DonorDonationsBloc>().add(const DonorDonationsRequested());
    }
  }

  Future<void> _openDetail(Campaign campaign) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CampaignDetailPage(
          campaign: campaign,
          role: widget.role,
          userId: widget.userId,
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  Widget _filterChip(String label, CampaignStatus? value, List<Campaign> all) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _filter = value),
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF2B3440)
                  : const Color(0xFFF2F4F7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? const Color(0xFF2B3440)
                    : const Color(0xFF9AA6B2),
                width: selected ? 1.5 : 1,
              ),
              boxShadow: [
                if (!selected)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
              ],
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : const Color(0xFF566575),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadedCampaigns(
    BuildContext context,
    CampaignsLoaded state, {
    DonorDonationsState? donationsState,
  }) {
    final all = state.campaigns;
    final donorView = _isDonor;
    final donatedCampaignIds = donationsState is DonorDonationsLoaded
        ? donationsState.items
              .map((donation) => donation.campanaId)
              .where((campaignId) => campaignId.isNotEmpty)
              .toSet()
        : const <String>{};
    final campaigns = donorView
        ? all
              .where(
                (campaign) => campaign.isVisibleToDonor(donatedCampaignIds),
              )
              .toList()
        : all;
    var visible = _filter == null
        ? campaigns
        : campaigns.where((campaign) => campaign.status == _filter).toList();

    if (_searchQuery.isNotEmpty) {
      visible = visible.where((campaign) {
        final query = _searchQuery.toLowerCase();
        return campaign.titulo.trim().toLowerCase().startsWith(query);
      }).toList();
    }

    final activeCount = campaigns
        .where((campaign) => campaign.status == CampaignStatus.active)
        .length;

    return RefreshIndicator(
      color: const Color(0xFF2B3440),
      backgroundColor: const Color(0xFFF2F4F7),
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Buscar por inicio del nombre de campaña...',
              hintStyle: const TextStyle(
                color: Color(0xFF566575),
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search,
                color: Color(0xFF566575),
                size: 20,
              ),
              filled: true,
              fillColor: const Color(0xFFF2F4F7),
              contentPadding: const EdgeInsets.symmetric(
                vertical: 12,
                horizontal: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFF9AA6B2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF2B3440),
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (donorView && state is CampaignsHistoryFailure)
            _CampaignHistoryUnavailable(onRetry: _retry),
          if (donorView && donationsState is DonorDonationsFailure)
            _DonorHistoryUnavailable(onRetry: _retry),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _filterChip('Todas (${campaigns.length})', null, campaigns),
                _filterChip(
                  'Activas ($activeCount)',
                  CampaignStatus.active,
                  campaigns,
                ),
                _filterChip('Próximas', CampaignStatus.upcoming, campaigns),
                _filterChip('Finalizadas', CampaignStatus.finished, campaigns),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            _EmptyView(hasCampaigns: campaigns.isNotEmpty)
          else
            ...visible.map(
              (campaign) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: CampaignCard(
                  campaign: campaign,
                  isAdmin: false,
                  role: widget.role,
                  onTap: () => _openDetail(campaign),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Fondo suave general M3
      body: SafeArea(
        child: BlocConsumer<CampaignsBloc, CampaignsState>(
          listener: (context, state) {
            if (state is CampaignsRefreshFailure) {
              AppDialog.info(
                context,
                state.message,
                title: 'No se pudo actualizar',
              );
            }
          },
          builder: (context, state) {
            if (state is CampaignsFailure) {
              return _ErrorView(message: state.message, onRetry: _retry);
            }
            if (state is! CampaignsLoaded) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF2B3440)),
              );
            }
            if (AppRoles.normalize(widget.role) != AppRoles.donante) {
              return _loadedCampaigns(context, state);
            }
            return BlocBuilder<DonorDonationsBloc, DonorDonationsState>(
              builder: (context, donationsState) => _loadedCampaigns(
                context,
                state,
                donationsState: donationsState,
              ),
            );
          },
        ),
      ),
    );
  }
}

// --- VISTAS VACÍA Y DE ERROR ---
class _DonorHistoryUnavailable extends StatelessWidget {
  final VoidCallback onRetry;

  const _DonorHistoryUnavailable({required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4E5),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE7C58A)),
    ),
    child: Row(
      children: [
        const Expanded(
          child: Text(
            'No se pudo verificar tu historial. Las campañas cerradas aparecerán cuando se pueda consultar.',
            style: TextStyle(color: Color(0xFF694C1A), fontSize: 12),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    ),
  );
}

class _CampaignHistoryUnavailable extends StatelessWidget {
  final VoidCallback onRetry;

  const _CampaignHistoryUnavailable({required this.onRetry});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF4E5),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFE7C58A)),
    ),
    child: Row(
      children: [
        const Expanded(
          child: Text(
            'No se pudieron consultar todas las campañas finalizadas. '
            'La lista disponible se mantiene; vuelve a intentar.',
            style: TextStyle(color: Color(0xFF694C1A), fontSize: 12),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Reintentar')),
      ],
    ),
  );
}

class _EmptyView extends StatelessWidget {
  final bool hasCampaigns;

  const _EmptyView({required this.hasCampaigns});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF9AA6B2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFFF2F4F7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.campaign_outlined,
              size: 32,
              color: Color(0xFF2B3440),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasCampaigns
                ? 'No hay campañas en esta categoría'
                : 'Aún no hay campañas publicadas',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2B3440),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Desliza hacia abajo para actualizar.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Color(0xFF566575)),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F4F7),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF9AA6B2)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Color(0xFFBA1A1A),
              ),
              const SizedBox(height: 16),
              const Text(
                'No se pudieron cargar las campañas',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B3440),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF566575), fontSize: 13),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2B3440),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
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
      ),
    );
  }
}
