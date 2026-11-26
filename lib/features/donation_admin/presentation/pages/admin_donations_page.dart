import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/presentation/bloc/admin_donations_bloc.dart';
import 'package:donaty_movil/features/donation_admin/presentation/pages/admin_donation_detail_page.dart';
import 'package:donaty_movil/features/donation_admin/presentation/widgets/admin_donation_widgets.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

enum _StateFilter { all, pending, assigned, delivered, returns }

class AdminDonationsPage extends StatefulWidget {
  const AdminDonationsPage({super.key});

  @override
  State<AdminDonationsPage> createState() => _AdminDonationsPageState();
}

class _AdminDonationsPageState extends State<AdminDonationsPage> {
  _StateFilter _stateFilter = _StateFilter.all;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    final completer = Completer<void>();
    context.read<AdminDonationsBloc>().add(
      AdminDonationsRequested(silent: true, completer: completer),
    );
    return completer.future;
  }

  void _retry() {
    context.read<AdminDonationsBloc>().add(const AdminDonationsRequested());
  }

  void _openDetail(AdminDonation donation) {
    final bloc = context.read<AdminDonationsBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: AdminDonationDetailPage(donationId: donation.id),
        ),
      ),
    );
  }

  Future<void> _assign(AdminDonation donation) async {
    final collector = await showCollectorPicker(context, donation: donation);
    if (collector == null || !mounted) return;
    context.read<AdminDonationsBloc>().add(
      AdminDonationAssignRequested(donation: donation, collector: collector),
    );
  }

  bool _matchesSearch(AdminDonation donation) {
    final query = _searchQuery.trim().toLowerCase();
    if (query.isEmpty) return true;
    return [
      donation.id,
      donation.title,
      donation.categoria,
      donation.campanaNombre,
      donation.donanteNombre,
      donation.donanteEmail,
      donation.donanteTelefono,
      donation.recolectorNombre,
      donation.recolectorTelefono,
      donation.direccionEntrega,
    ].any((value) => value.toLowerCase().contains(query));
  }

  bool _matchesState(AdminDonation d, _StateFilter f) {
    switch (f) {
      case _StateFilter.all:
        return true;
      case _StateFilter.pending:
        return d.status == DonationStatus.pending;
      case _StateFilter.assigned:
        return d.status == DonationStatus.assigned;
      case _StateFilter.delivered:
        return d.status == DonationStatus.delivered;
      case _StateFilter.returns:
        return d.status == DonationStatus.returning ||
            d.status == DonationStatus.returned;
    }
  }

  Widget _chip(
    String label,
    _StateFilter value,
    List<AdminDonation> byCampaign,
  ) {
    final selected = _stateFilter == value;
    final count = byCampaign.where((d) => _matchesState(d, value)).length;
    final highlight = value == _StateFilter.pending && count > 0 && !selected;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _stateFilter = value),
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: selected
                  ? const Color(0xFF2B3440)
                  : (highlight
                        ? const Color(0xFFF2F4F7)
                        : const Color(0xFFF2F4F7)),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? const Color(0xFF2B3440)
                    : (highlight
                          ? const Color(0xFF566575)
                          : const Color(0xFF9AA6B2)),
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
                color: selected
                    ? Colors.white
                    : (highlight
                          ? const Color(0xFF566575)
                          : const Color(0xFF566575)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFD1D7DE), // Fondo general suave M3
      child: BlocConsumer<AdminDonationsBloc, AdminDonationsState>(
        listener: (context, state) {
          // Solo la pantalla que está al frente muestra los avisos.
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is AdminDonationsRefreshFailure) {
            AppDialog.info(
              context,
              state.message,
              title: 'No se pudo actualizar',
            );
          } else if (state is AdminAssignSuccess) {
            AppDialog.success(context, state.message);
          } else if (state is AdminAssignFailure) {
            AppDialog.info(context, state.message, title: 'No se pudo asignar');
          }
        },
        builder: (context, state) {
          if (state is AdminDonationsFailure) {
            return _ErrorView(message: state.message, onRetry: _retry);
          }
          if (state is! AdminDonationsLoaded) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B3440)),
            );
          }

          final all = state.items;
          final searched = all.where(_matchesSearch).toList();
          final visible = searched
              .where((d) => _matchesState(d, _stateFilter))
              .toList();
          final busyId = state is AdminDonationsBusy ? state.busyId : null;

          return RefreshIndicator(
            onRefresh: _refresh,
            color: const Color(0xFF2B3440),
            backgroundColor: const Color(0xFFF2F4F7),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar por código, donante, campaña o bien...',
                    hintStyle: const TextStyle(color: Color(0xFF566575)),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF2B3440),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF2F4F7),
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
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpiar búsqueda',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _chip('Todas', _StateFilter.all, searched),
                      _chip('Pendientes', _StateFilter.pending, searched),
                      _chip('Asignadas', _StateFilter.assigned, searched),
                      _chip('Entregadas', _StateFilter.delivered, searched),
                      _chip('Devoluciones', _StateFilter.returns, searched),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (visible.isEmpty)
                  _EmptyView(hasDonations: searched.isNotEmpty)
                else
                  for (final donation in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminDonationCard(
                        donation: donation,
                        busy: busyId == donation.id,
                        onTap: () => _openDetail(donation),
                        onAssign: () => _assign(donation),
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
              Icons.inventory_2_outlined,
              size: 32,
              color: Color(0xFF2B3440),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasDonations
                ? 'No hay donaciones con estos filtros'
                : 'Aún no hay donaciones registradas',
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
                'No se pudieron cargar las donaciones',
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
