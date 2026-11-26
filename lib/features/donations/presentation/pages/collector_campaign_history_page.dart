import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/donation_admin/presentation/bloc/admin_donations_bloc.dart';
import 'package:donaty_movil/features/donation_admin/presentation/pages/admin_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_donation_detail_page.dart';

class CollectorCampaignHistoryPage extends StatefulWidget {
  final String campaignId;
  final String campaignName;
  final String campaignPeriod;
  final String collectorId;
  final String collectorName;
  final String assignmentPointId;
  final String assignmentPointName;
  final String assignmentRole;
  final DateTime? assignmentDate;
  final AdminDonationsBloc? adminDonationsBloc;
  final bool administrator;

  const CollectorCampaignHistoryPage({
    super.key,
    required this.campaignId,
    required this.campaignName,
    this.campaignPeriod = '',
    this.collectorId = '',
    this.collectorName = '',
    this.assignmentPointId = '',
    this.assignmentPointName = '',
    this.assignmentRole = '',
    this.assignmentDate,
    this.adminDonationsBloc,
    this.administrator = false,
  });

  @override
  State<CollectorCampaignHistoryPage> createState() =>
      _CollectorCampaignHistoryPageState();
}

class _CollectorCampaignHistoryPageState
    extends State<CollectorCampaignHistoryPage> {
  bool _loading = true;
  String _error = '';
  int _unverifiedAssignmentRecords = 0;
  List<Donation> _donations = const [];
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _query = '';
  String _selectedStatus = '';
  String _selectedCategory = '';
  DateTime? _selectedDate;
  int _requestVersion = 0;
  final Set<String> _knownStatuses = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final requestVersion = ++_requestVersion;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = '';
        _unverifiedAssignmentRecords = 0;
      });
    }
    if (widget.administrator && widget.collectorId.trim().isEmpty) {
      setState(() {
        _error = 'Selecciona un recolector válido para consultar el historial.';
        _loading = false;
      });
      return;
    }
    if (widget.administrator && widget.assignmentPointId.trim().isEmpty) {
      setState(() {
        _error = 'No se recibió el punto de la asignación seleccionada.';
        _loading = false;
      });
      return;
    }
    try {
      final donations = await sl<GetCampaignCollectorHistoryUseCase>()(
        campaignId: widget.campaignId,
        query: _query,
        periodoAcademico: widget.campaignPeriod,
        estado: _selectedStatus,
        collectorId: widget.administrator ? widget.collectorId : '',
      );
      if (!mounted || requestVersion != _requestVersion) return;
      final verifiedDonations = widget.administrator
          ? donations.where((donation) {
              return donation.recolectorId == widget.collectorId &&
                  donation.puntoRecoleccionId == widget.assignmentPointId &&
                  (donation.campanaId.isEmpty ||
                      donation.campanaId == widget.campaignId);
            }).toList()
          : donations;
      final uniqueDonations = <String, Donation>{};
      for (final donation in verifiedDonations) {
        if (donation.id.isNotEmpty) {
          uniqueDonations.putIfAbsent(donation.id, () => donation);
        }
      }
      final deduplicatedDonations = uniqueDonations.values.toList();
      setState(() {
        _donations = deduplicatedDonations;
        _unverifiedAssignmentRecords = widget.administrator
            ? donations.length - verifiedDonations.length
            : donations.length - deduplicatedDonations.length;
        _knownStatuses.addAll(
          deduplicatedDonations
              .map((donation) => donation.estadoRaw.trim())
              .where((status) => status.isNotEmpty),
        );
        _loading = false;
      });
    } catch (error) {
      if (mounted && requestVersion == _requestVersion) {
        setState(() {
          _error = error.toString().replaceFirst('Failure: ', '');
          _loading = false;
        });
      }
    }
  }

  void _onSearchChanged(String query) {
    _query = query;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), _load);
  }

  String _date(DateTime? date) {
    if (date == null) return 'No registrada';
    return formatDonationDate(date.toLocal());
  }

  String _donor(Donation donation) => donation.nombreCompletoDonante.isEmpty
      ? 'No registrado'
      : donation.nombreCompletoDonante;

  String _type(Donation donation) {
    final type = donation.tipo.trim();
    if (type.isNotEmpty) return type;
    return donation.categoria.isNotEmpty ? donation.categoria : 'No registrado';
  }

  Future<void> _openDetail(Donation donation) async {
    if (widget.administrator) {
      final bloc = widget.adminDonationsBloc;
      if (bloc == null) {
        AppDialog.message(
          context,
          'No está disponible el historial administrativo para cargar el detalle.',
        );
        return;
      }
      final loaded = bloc.state;
      if (loaded is! AdminDonationsLoaded ||
          !loaded.items.any((item) => item.id == donation.id)) {
        final completer = Completer<void>();
        bloc.add(AdminDonationsRequested(silent: true, completer: completer));
        await completer.future;
      }
      if (!mounted) return;
      final state = bloc.state;
      if (state is! AdminDonationsLoaded ||
          !state.items.any((item) => item.id == donation.id)) {
        if (mounted) {
          AppDialog.message(
            context,
            'El detalle real de esta donación no está disponible en el historial administrativo.',
          );
        }
        return;
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => BlocProvider.value(
            value: bloc,
            child: AdminDonationDetailPage(donationId: donation.id),
          ),
        ),
      );
      if (mounted) await _load();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (_) => sl<CollectorDonationsBloc>(),
          child: CollectorDonationDetailPage(
            donationId: donation.id,
            readOnly: true,
          ),
        ),
      ),
    );
    if (mounted) await _load();
  }

  List<Donation> _administrativeDonations() {
    final query = _query.trim().toLowerCase();
    return _donations.where((donation) {
      if (donation.puntoRecoleccionId != widget.assignmentPointId) {
        return false;
      }
      if (donation.recolectorId != widget.collectorId ||
          (donation.campanaId.isNotEmpty &&
              donation.campanaId != widget.campaignId)) {
        return false;
      }
      if (_selectedCategory.isNotEmpty &&
          donation.categoria.trim() != _selectedCategory) {
        return false;
      }
      final selectedDate = _selectedDate;
      final donationDate = donation.createdAt?.toLocal();
      if (selectedDate != null &&
          (donationDate == null ||
              donationDate.year != selectedDate.year ||
              donationDate.month != selectedDate.month ||
              donationDate.day != selectedDate.day)) {
        return false;
      }
      if (query.isNotEmpty) {
        final donor = donation.nombreCompletoDonante.toLowerCase();
        final name =
            (donation.nombreBien.isEmpty ? donation.title : donation.nombreBien)
                .toLowerCase();
        if (!donor.contains(query) && !name.contains(query)) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _pickDonationDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = picked);
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'No registrada';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final visibleDonations = widget.administrator
        ? _administrativeDonations()
        : _donations;
    final categories = _donations
        .where(
          (donation) =>
              donation.puntoRecoleccionId == widget.assignmentPointId &&
              donation.categoria.trim().isNotEmpty,
        )
        .map((donation) => donation.categoria.trim())
        .toSet();
    if (_selectedCategory.isNotEmpty) categories.add(_selectedCategory);
    final sortedCategories = categories.toList()..sort();
    return Scaffold(
      appBar: DonatyAppBar(
        title: widget.administrator
            ? 'Detalle de asignación'
            : 'Historial de donaciones',
        subtitle: widget.campaignName,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.administrator && widget.collectorName.isNotEmpty)
                      _HistoryDetail(
                        label: 'Recolector',
                        value: widget.collectorName,
                      ),
                    _HistoryDetail(
                      label: 'Campaña',
                      value: widget.campaignName,
                    ),
                    if (widget.administrator &&
                        widget.assignmentPointName.isNotEmpty)
                      _HistoryDetail(
                        label: 'Punto de recolección',
                        value: widget.assignmentPointName,
                      ),
                    if (widget.administrator &&
                        widget.assignmentRole.isNotEmpty)
                      _HistoryDetail(
                        label: 'Rol en el punto',
                        value: widget.assignmentRole,
                      ),
                    if (widget.administrator)
                      _HistoryDetail(
                        label: 'Fecha y hora de asignación',
                        value: widget.assignmentDate == null
                            ? 'No registrada'
                            : _formatDateTime(widget.assignmentDate),
                      ),
                    if (!widget.administrator)
                      _HistoryDetail(
                        label: 'Período académico',
                        value: widget.campaignPeriod.isEmpty
                            ? 'No registrado'
                            : widget.campaignPeriod,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                labelText: 'Buscar donante o donación',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (widget.administrator)
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    child: DropdownButtonFormField<String>(
                      initialValue: sortedCategories.contains(_selectedCategory)
                          ? _selectedCategory
                          : '',
                      decoration: InputDecoration(
                        labelText: 'Categoría',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Todas las categorías'),
                        ),
                        for (final category in sortedCategories)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _selectedCategory = value ?? ''),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickDonationDate,
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      _selectedDate == null
                          ? 'Fecha de la donación'
                          : formatDonationDate(_selectedDate!),
                    ),
                  ),
                  if (_selectedDate != null)
                    IconButton(
                      tooltip: 'Limpiar fecha',
                      onPressed: () => setState(() => _selectedDate = null),
                      icon: const Icon(Icons.close),
                    ),
                ],
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
                decoration: InputDecoration(
                  labelText: 'Estado',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Todos los estados'),
                  ),
                  for (final status in _knownStatuses)
                    DropdownMenuItem(
                      value: status,
                      child: Text(donationStatusFromString(status).label),
                    ),
                ],
                onChanged: (status) {
                  setState(() => _selectedStatus = status ?? '');
                  _load();
                },
              ),
            if (widget.administrator)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Categoría y fecha se filtran localmente; la solicitud actual '
                  'no incluye esos filtros.',
                  style: TextStyle(color: Color(0xFF566575), fontSize: 12),
                ),
              ),
            const SizedBox(height: 12),
            if (_unverifiedAssignmentRecords > 0)
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Se omitieron $_unverifiedAssignmentRecords registro(s): '
                    'la respuesta no confirma que pertenezcan al recolector '
                    'y punto seleccionados. Revisa el contrato de la ruta '
                    'existente de historial.',
                  ),
                ),
              ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error.isNotEmpty)
              Card(
                color: Colors.white,
                child: ListTile(
                  leading: const Icon(Icons.error_outline),
                  title: Text(_error),
                  trailing: IconButton(
                    tooltip: 'Reintentar',
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                  ),
                ),
              )
            else if (visibleDonations.isEmpty)
              const Card(
                color: Colors.white,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No hay donaciones para esta asignación y los filtros seleccionados.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else if (widget.administrator)
              Card(
                color: Colors.white,
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    border: const TableBorder(
                      top: BorderSide(color: Color(0xFFCBD5E1)),
                      bottom: BorderSide(color: Color(0xFFCBD5E1)),
                      left: BorderSide(color: Color(0xFFCBD5E1)),
                      right: BorderSide(color: Color(0xFFCBD5E1)),
                      horizontalInside: BorderSide(color: Color(0xFFCBD5E1)),
                      verticalInside: BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    headingRowColor: const WidgetStatePropertyAll(
                      Color(0xFF2F5D8A),
                    ),
                    headingTextStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    headingRowHeight: 76,
                    dataRowMinHeight: 64,
                    dataRowMaxHeight: 120,
                    horizontalMargin: 16,
                    columnSpacing: 16,
                    columns: const [
                      DataColumn(
                        columnWidth: IntrinsicColumnWidth(),
                        label: Text('Nombre del donante', softWrap: false),
                      ),
                      DataColumn(
                        columnWidth: IntrinsicColumnWidth(),
                        label: Text('Categoría', softWrap: false),
                      ),
                      DataColumn(
                        columnWidth: IntrinsicColumnWidth(),
                        label: Text('Nombre de la donación', softWrap: false),
                      ),
                      DataColumn(
                        columnWidth: IntrinsicColumnWidth(),
                        label: Text('Fecha de la donación', softWrap: false),
                      ),
                      DataColumn(
                        columnWidth: IntrinsicColumnWidth(),
                        label: Text('Acción', softWrap: false),
                      ),
                    ],
                    rows: visibleDonations
                        .map(
                          (donation) => DataRow(
                            cells: [
                              DataCell(Text(_donor(donation), softWrap: false)),
                              DataCell(
                                Text(
                                  donation.categoria.isEmpty
                                      ? 'No registrada'
                                      : donation.categoria,
                                  softWrap: false,
                                ),
                              ),
                              DataCell(
                                Text(
                                  donation.nombreBien.isEmpty
                                      ? donation.title
                                      : donation.nombreBien,
                                  softWrap: false,
                                ),
                              ),
                              DataCell(
                                Text(
                                  _date(donation.createdAt),
                                  softWrap: false,
                                ),
                              ),
                              DataCell(
                                TextButton(
                                  onPressed: () => _openDetail(donation),
                                  child: const Text(
                                    'Ver donación',
                                    softWrap: false,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              )
            else
              for (final donation in visibleDonations)
                _CollectorDonationCard(
                  donation: donation,
                  dateLabel: _date(donation.createdAt),
                  donorLabel: _donor(donation),
                  typeLabel: _type(donation),
                  onTap: () => _openDetail(donation),
                ),
          ],
        ),
      ),
    );
  }
}

class _CollectorDonationCard extends StatelessWidget {
  final Donation donation;
  final String dateLabel;
  final String donorLabel;
  final String typeLabel;
  final VoidCallback onTap;

  const _CollectorDonationCard({
    required this.donation,
    required this.dateLabel,
    required this.donorLabel,
    required this.typeLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final state = donation.status;
    final stateColor = switch (state) {
      DonationStatus.delivered ||
      DonationStatus.paid ||
      DonationStatus.returned => const Color(0xFF005236),
      DonationStatus.assigned ||
      DonationStatus.pendingPickup ||
      DonationStatus.inDelivery => const Color(0xFF1D4ED8),
      DonationStatus.cancelled => const Color(0xFFBA1A1A),
      _ => const Color(0xFF566575),
    };
    final stateBackground = switch (state) {
      DonationStatus.delivered ||
      DonationStatus.paid ||
      DonationStatus.returned => const Color(0xFFE6F6F0),
      DonationStatus.assigned ||
      DonationStatus.pendingPickup ||
      DonationStatus.inDelivery => const Color(0xFFE8EEFF),
      DonationStatus.cancelled => const Color(0xFFFDECEC),
      _ => const Color(0xFFF2F4F7),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF9AA6B2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 58,
                    height: 58,
                    child: donation.imagenUrl.isEmpty
                        ? Container(
                            color: const Color(0xFFE1E7EC),
                            child: const Icon(
                              Icons.volunteer_activism_outlined,
                              color: Color(0xFF2B3440),
                            ),
                          )
                        : Image.network(
                            donation.imagenUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: const Color(0xFFE1E7EC),
                              child: const Icon(
                                Icons.broken_image_outlined,
                                color: Color(0xFF566575),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        donation.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2B3440),
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        donorLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF566575),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: stateBackground,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              state.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: stateColor,
                              ),
                            ),
                          ),
                          Text(
                            dateLabel,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF566575),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Tipo: $typeLabel',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF566575),
                        ),
                      ),
                      if (donation.recolectorNombre.isNotEmpty)
                        Text(
                          'Recolector: ${donation.recolectorNombre}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF566575),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF566575),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryDetail extends StatelessWidget {
  final String label;
  final String value;

  const _HistoryDetail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text('$label: $value'),
    );
  }
}
