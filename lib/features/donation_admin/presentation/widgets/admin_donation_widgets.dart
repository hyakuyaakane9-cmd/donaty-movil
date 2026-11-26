import 'package:flutter/material.dart';
import 'package:donaty_movil/core/constants/campaign_colors.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donation_admin/domain/usecases/donation_admin_usecases.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/presentation/widgets/donation_widgets.dart';

class AdminDonationCard extends StatelessWidget {
  final AdminDonation donation;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback? onAssign;

  const AdminDonationCard({
    super.key,
    required this.donation,
    required this.busy,
    required this.onTap,
    this.onAssign,
  });

  @override
  Widget build(BuildContext context) {
    final cardDonation = Donation(
      id: donation.id,
      categoria: donation.categoria,
      categoriaId: donation.categoriaId,
      descripcion: donation.descripcion,
      imagenUrl: donation.imagenUrl,
      cantidad: donation.cantidad,
      estadoRaw: donation.estadoRaw,
      campanaId: donation.campanaId,
      campanaNombre: donation.campanaNombre,
      donanteNombre: donation.donanteNombre,
      donanteTelefono: donation.donanteTelefono,
      recolectorNombre: donation.recolectorNombre,
      recolectorTelefono: donation.recolectorTelefono,
      createdAt: donation.createdAt,
    );

    return DonationCard(
      donation: cardDonation,
      showDonor: true,
      onTap: onTap,
      footer: donation.canAssign || donation.canReassign
          ? SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy ? null : onAssign,
                icon: busy
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.local_shipping_outlined, size: 18),
                label: Text(
                  donation.canReassign
                      ? 'Reasignar donación'
                      : 'Asignar donación',
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: CampaignColors.primaryDark,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

/// Abre la lista de recolectores aprobados y activos para elegir uno.
/// Devuelve null si el administrador cierra sin elegir.
Future<AssignableCollector?> showCollectorPicker(
  BuildContext context, {
  required AdminDonation donation,
}) {
  return showModalBottomSheet<AssignableCollector>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: CampaignColors.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CollectorPickerSheet(donation: donation),
  );
}

class _CollectorPickerSheet extends StatefulWidget {
  final AdminDonation donation;

  const _CollectorPickerSheet({required this.donation});

  @override
  State<_CollectorPickerSheet> createState() => _CollectorPickerSheetState();
}

class _CollectorPickerSheetState extends State<_CollectorPickerSheet> {
  List<AssignableCollector> _collectors = const [];
  bool _loading = true;
  String? _error;
  String? _selectedId;
  String _query = '';

  bool get _isReassign => widget.donation.canReassign;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await sl<GetAssignableCollectorsUseCase>()();
      if (!mounted) return;
      setState(() {
        _collectors = list;
        _loading = false;
      });
    } on Failure catch (f) {
      if (!mounted) return;
      setState(() {
        _error = f.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudieron cargar los recolectores';
        _loading = false;
      });
    }
  }

  List<AssignableCollector> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _collectors;
    return _collectors
        .where(
          (c) =>
              c.fullName.toLowerCase().contains(q) ||
              c.email.toLowerCase().contains(q),
        )
        .toList();
  }

  AssignableCollector? get _selected {
    for (final c in _collectors) {
      if (c.id == _selectedId) return c;
    }
    return null;
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2B3440)),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF566575)),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2B3440),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _load,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text(
                  'Reintentar',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_collectors.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay recolectores aprobados y activos disponibles. '
            'Aprueba recolectores desde la pestaña Usuarios.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF566575),
              height: 1.4,
            ),
          ),
        ),
      );
    }

    final items = _filtered;
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Ningún recolector coincide con la búsqueda',
          style: TextStyle(fontSize: 13, color: Color(0xFF566575)),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final collector = items[index];
        final isCurrent = collector.id == widget.donation.recolectorId;
        final selected = collector.id == _selectedId;
        final load = collector.asignadasActivas;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: selected
                ? CampaignColors.surfaceContainer
                : CampaignColors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? CampaignColors.primaryContainer
                  : Colors.transparent,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: ListTile(
            enabled: !isCurrent,
            selected: selected,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            leading: CircleAvatar(
              backgroundColor: CampaignColors.surfaceContainer,
              child: Text(
                collector.fullName.isEmpty ? '?' : collector.fullName[0],
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: CampaignColors.primaryContainer,
                ),
              ),
            ),
            title: Text(
              collector.fullName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: CampaignColors.primary,
              ),
            ),
            subtitle: Text(
              isCurrent
                  ? 'Asignado actualmente'
                  : '${collector.email}\n$load ${load == 1 ? 'donación asignada' : 'donaciones asignadas'}',
              style: const TextStyle(
                fontSize: 12,
                color: CampaignColors.muted,
                height: 1.3,
              ),
            ),
            isThreeLine: !isCurrent,
            trailing: Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected
                  ? CampaignColors.onTertiaryFixedVariant
                  : CampaignColors.muted,
            ),
            onTap: isCurrent
                ? null
                : () => setState(() => _selectedId = collector.id),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: CampaignColors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isReassign ? 'Reasignar recolector' : 'Asignar recolector',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: CampaignColors.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.donation.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: CampaignColors.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Solo aparecen recolectores aprobados y activos.',
                    style: TextStyle(fontSize: 12, color: CampaignColors.muted),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre o correo',
                  hintStyle: const TextStyle(
                    color: CampaignColors.muted,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: CampaignColors.muted,
                    size: 20,
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: CampaignColors.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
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
            ),
            const SizedBox(height: 8),
            Expanded(child: _body()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: CampaignColors.primaryContainer,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: selected == null
                      ? null
                      : () => Navigator.of(context).pop(selected),
                  icon: const Icon(Icons.assignment_ind_outlined, size: 20),
                  label: Text(
                    selected == null
                        ? 'Selecciona un recolector'
                        : (_isReassign
                              ? 'Reasignar a ${selected.fullName}'
                              : 'Asignar a ${selected.fullName}'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
