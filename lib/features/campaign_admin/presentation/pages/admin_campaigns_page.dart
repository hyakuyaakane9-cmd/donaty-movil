import 'dart:async';

// PANTALLA: Listado administrativo de campañas.
// FUNCIÓN: Buscar, filtrar, activar y abrir campañas para su gestión.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_admin_bloc.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/admin_campaign_detail_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_form_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/widgets/admin_campaign_widgets.dart';

enum _CampaignFilter { all, active, inactive }

class AdminCampaignsPage extends StatefulWidget {
  const AdminCampaignsPage({super.key});

  @override
  State<AdminCampaignsPage> createState() => _AdminCampaignsPageState();
}

class _AdminCampaignsPageState extends State<AdminCampaignsPage> {
  _CampaignFilter _filter = _CampaignFilter.all;
  String _query = '';

  Future<void> _refresh() {
    final completer = Completer<void>();
    context.read<CampaignAdminBloc>().add(
      CampaignAdminRequested(silent: true, completer: completer),
    );
    return completer.future;
  }

  void _retry() {
    context.read<CampaignAdminBloc>().add(const CampaignAdminRequested());
  }

  void _push(Widget page) {
    final bloc = context.read<CampaignAdminBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(value: bloc, child: page),
      ),
    );
  }

  Future<void> _toggle(AdminCampaign campaign, bool active) async {
    final ok = await showCampaignConfirm(
      context,
      title: active ? 'Activar campaña' : 'Desactivar campaña',
      message: active
          ? '¿Activar "${campaign.nombre}"? Los donantes volverán a verla.'
          : '¿Desactivar "${campaign.nombre}"? Los donantes dejarán de verla.',
      confirmLabel: active ? 'Activar' : 'Desactivar',
      destructive: !active,
    );
    if (!ok || !mounted) return;
    context.read<CampaignAdminBloc>().add(
      CampaignActiveChangeRequested(campaign: campaign, active: active),
    );
  }

  bool _matches(AdminCampaign c, _CampaignFilter f) {
    switch (f) {
      case _CampaignFilter.all:
        return true;
      case _CampaignFilter.active:
        return c.activa;
      case _CampaignFilter.inactive:
        return !c.activa;
    }
  }

  Widget _chip(String label, _CampaignFilter value, List<AdminCampaign> all) {
    final selected = _filter == value;
    final count = all.where((c) => _matches(c, value)).length;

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
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
              ],
            ),
            child: Text(
              '$label ($count)',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFD1D7DE), // Fondo suave general
      floatingActionButton: BlocBuilder<CampaignAdminBloc, CampaignAdminState>(
        builder: (context, state) {
          if (state is! CampaignAdminLoaded) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            backgroundColor: const Color(0xFF2B3440),
            foregroundColor: Colors.white,
            elevation: 2,
            onPressed: () => _push(const CampaignFormPage()),
            icon: const Icon(Icons.add),
            label: const Text(
              'Nueva campaña',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          );
        },
      ),
      body: BlocConsumer<CampaignAdminBloc, CampaignAdminState>(
        listener: (context, state) {
          // Solo la pantalla que está al frente muestra los avisos.
          if (ModalRoute.of(context)?.isCurrent != true) return;

          if (state is CampaignAdminActionSuccess) {
            AppDialog.success(
              context,
              state.message,
              title: 'Cambios guardados',
            );
          } else if (state is CampaignAdminActionFailure) {
            AppDialog.info(
              context,
              state.message,
              title: 'No se pudo completar la acción',
            );
          } else if (state is CampaignAdminRefreshFailure) {
            AppDialog.info(
              context,
              state.message,
              title: 'No se pudo actualizar',
            );
          }
        },
        builder: (context, state) {
          if (state is CampaignAdminFailure) {
            return _ErrorView(message: state.message, onRetry: _retry);
          }
          if (state is! CampaignAdminLoaded) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B3440)),
            );
          }

          final all = state.campaigns;
          final visible = all.where((campaign) {
            if (!_matches(campaign, _filter)) return false;
            if (_query.isEmpty) return true;
            return campaign.nombre.trim().toLowerCase().startsWith(_query);
          }).toList();
          final busyId = state is CampaignAdminBusy ? state.busyId : null;

          return RefreshIndicator(
            onRefresh: _refresh,
            color: const Color(0xFF2B3440),
            backgroundColor: const Color(0xFFF2F4F7),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                // Tarjetas de Métricas (Bento Grid)
                Row(
                  children: [
                    Expanded(
                      child: _AdminMetric(
                        title: 'Campañas',
                        value: '${all.length}',
                        icon: Icons.campaign_outlined,
                        footnote:
                            '${all.where((c) => c.activa).length} activas',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AdminMetric(
                        title: 'Donaciones',
                        value:
                            '${all.fold<int>(0, (total, c) => total + c.totalDonaciones)}',
                        icon: Icons.volunteer_activism_outlined,
                        footnote: 'Asociadas a campañas',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Buscador
                TextField(
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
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

                // Filtros de chips horizontales
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _chip('Todas', _CampaignFilter.all, all),
                      _chip('Activas', _CampaignFilter.active, all),
                      _chip('Inactivas', _CampaignFilter.inactive, all),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Lista de campañas o estado vacío
                if (visible.isEmpty)
                  _EmptyView(hasCampaigns: all.isNotEmpty)
                else
                  for (final campaign in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCampaignCard(
                        campaign: campaign,
                        busy: busyId == campaign.id,
                        onTap: () => _push(
                          AdminCampaignDetailPage(
                            campaignId: campaign.id,
                            campaign: campaign,
                          ),
                        ),
                        onEdit: () =>
                            _push(CampaignFormPage(campaign: campaign)),
                        onToggle: (value) => _toggle(campaign, value),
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
                ? 'No hay campañas con este filtro'
                : 'Aún no hay campañas. Crea la primera con el botón "Nueva campaña".',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2B3440),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Jala hacia abajo para actualizar.',
            style: TextStyle(fontSize: 13, color: Color(0xFF566575)),
          ),
        ],
      ),
    );
  }
}

class _AdminMetric extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final String footnote;

  const _AdminMetric({
    required this.title,
    required this.value,
    required this.icon,
    required this.footnote,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF9AA6B2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF566575),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F4F7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: const Color(0xFF2B3440)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2B3440),
              height: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            footnote,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: Color(0xFF566575)),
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
