import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/features/admin_history/data/datasources/admin_history_remote_datasource.dart';
import 'package:donaty_movil/features/admin_history/domain/collector_trace_progress.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_admin_bloc.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

enum _HistoryKind { collectors, donors }

class AdminHistoryPage extends StatefulWidget {
  const AdminHistoryPage({super.key});

  @override
  State<AdminHistoryPage> createState() => _AdminHistoryPageState();
}

class _AdminHistoryPageState extends State<AdminHistoryPage> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;
  _HistoryKind _kind = _HistoryKind.collectors;
  AdminHistoryPageResult? _result;
  bool _loading = true;
  String _error = '';
  String _query = '';
  String _campaignId = '';
  String _period = '';
  String _accountStatus = '';
  String _role = '';
  String _donationType = '';
  String _donationStatus = '';
  DateTime? _dateFrom;
  DateTime? _dateTo;
  int _page = 1;
  int _requestVersion = 0;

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
    final version = ++_requestVersion;
    setState(() {
      _loading = true;
      _error = '';
    });
    final filters = <String, dynamic>{
      'q': _query.trim(),
      'page': _page,
      'limit': 20,
      if (_campaignId.isNotEmpty) 'campanaId': _campaignId,
      if (_period.isNotEmpty) 'periodoAcademico': _period,
      if (_dateFrom != null) 'fechaDesde': _dateOnly(_dateFrom!),
      if (_dateTo != null) 'fechaHasta': _dateOnly(_dateTo!),
    };
    if (_kind == _HistoryKind.collectors) {
      if (_accountStatus.isNotEmpty) {
        filters['estadoCuenta'] = _accountStatus;
      }
      if (_role.isNotEmpty) filters['rol'] = _role;
    } else {
      if (_donationType.isNotEmpty) filters['tipo'] = _donationType;
      if (_donationStatus.isNotEmpty) filters['estado'] = _donationStatus;
    }

    try {
      final source = sl<AdminHistoryRemoteDataSource>();
      final result = _kind == _HistoryKind.collectors
          ? await source.getCollectors(filters)
          : await source.getDonors(filters);
      if (mounted && version == _requestVersion) {
        setState(() {
          _result = result;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted && version == _requestVersion) {
        setState(() {
          _error = _message(error);
          _loading = false;
        });
      }
    }
  }

  String _dateOnly(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-'
      '${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  String _message(Object error) =>
      error.toString().replaceFirst('Failure: ', '');

  void _scheduleSearch(String value) {
    _query = value;
    _page = 1;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), _load);
  }

  Future<void> _pickDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: (start ? _dateFrom : _dateTo) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        _dateFrom = selected;
      } else {
        _dateTo = selected;
      }
      _page = 1;
    });
    await _load();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _campaignId = '';
      _period = '';
      _accountStatus = '';
      _role = '';
      _donationType = '';
      _donationStatus = '';
      _dateFrom = null;
      _dateTo = null;
      _page = 1;
    });
    _load();
  }

  Future<void> _changeKind(_HistoryKind kind) async {
    if (_kind == kind) return;
    setState(() {
      _kind = kind;
      _accountStatus = '';
      _role = '';
      _donationType = '';
      _donationStatus = '';
      _page = 1;
    });
    await _load();
  }

  String _dateLabel(DateTime? date) {
    if (date == null) return 'Cualquier fecha';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final campaignState = context.watch<CampaignAdminBloc>().state;
    final availableCampaigns = campaignState is CampaignAdminLoaded
        ? campaignState.campaigns
        : <AdminCampaign>[];
    final periods =
        availableCampaigns
            .map((campaign) => campaign.periodoAcademico)
            .where((period) => period.isNotEmpty)
            .toSet()
            .toList()
          ..sort((left, right) => right.compareTo(left));
    final result = _result;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: SegmentedButton<_HistoryKind>(
            segments: const [
              ButtonSegment(
                value: _HistoryKind.collectors,
                icon: Icon(Icons.badge_outlined),
                label: Text('Recolectores'),
              ),
              ButtonSegment(
                value: _HistoryKind.donors,
                icon: Icon(Icons.volunteer_activism_outlined),
                label: Text('Donantes'),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (selection) => _changeKind(selection.first),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
              children: [
                _buildFilters(availableCampaigns, periods),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error.isNotEmpty)
                  _HistoryError(message: _error, onRetry: _load)
                else if (result == null || result.items.isEmpty)
                  const _HistoryEmpty()
                else ...[
                  Text(
                    '${result.total} ${_kind == _HistoryKind.collectors ? 'recolectores' : 'donantes'}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    color: Colors.white,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        border: const TableBorder(
                          top: BorderSide(color: Color(0xFFCBD5E1)),
                          bottom: BorderSide(color: Color(0xFFCBD5E1)),
                          left: BorderSide(color: Color(0xFFCBD5E1)),
                          right: BorderSide(color: Color(0xFFCBD5E1)),
                          horizontalInside: BorderSide(
                            color: Color(0xFFCBD5E1),
                          ),
                          verticalInside: BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        headingRowColor: const WidgetStatePropertyAll(
                          Color(0xFF2F5D8A),
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        headingRowHeight: 72,
                        dataRowMinHeight: 60,
                        dataRowMaxHeight: 120,
                        horizontalMargin: 16,
                        columnSpacing: 18,
                        columns: _kind == _HistoryKind.collectors
                            ? const [
                                DataColumn(label: Text('Nombre')),
                                DataColumn(label: Text('Correo')),
                                DataColumn(label: Text('Facultad / carrera')),
                                DataColumn(label: Text('Campañas')),
                                DataColumn(label: Text('Asignadas')),
                                DataColumn(label: Text('Recolectadas')),
                                DataColumn(label: Text('Estado')),
                                DataColumn(label: Text('Acción')),
                              ]
                            : const [
                                DataColumn(label: Text('Nombre')),
                                DataColumn(label: Text('Correo')),
                                DataColumn(label: Text('Facultad / carrera')),
                                DataColumn(label: Text('Campañas')),
                                DataColumn(label: Text('Total donaciones')),
                                DataColumn(label: Text('Última donación')),
                                DataColumn(label: Text('Acción')),
                              ],
                        rows: result.items
                            .map(
                              (item) => DataRow(
                                cells: _kind == _HistoryKind.collectors
                                    ? [
                                        DataCell(
                                          Text(
                                            '${_text(item['nombre'])} ${_text(item['apellido'])}'
                                                    .trim()
                                                    .isEmpty
                                                ? 'Sin nombre'
                                                : '${_text(item['nombre'])} ${_text(item['apellido'])}'
                                                      .trim(),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            _text(item['email']),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            _text(
                                                  item['universidad'],
                                                ).isNotEmpty
                                                ? '${_text(item['universidad'])}${_text(item['carrera']).isNotEmpty ? ' / ${_text(item['carrera'])}' : ''}'
                                                : _text(item['carrera']),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        DataCell(
                                          Text(_count(item['totalCampanas'])),
                                        ),
                                        DataCell(
                                          Text(
                                            _count(
                                              item['totalDonacionesAsignadas'],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            _count(
                                              item['totalDonacionesRecolectadas'],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            (item['estadoCuenta'] == true)
                                                ? 'Activa'
                                                : 'Inactiva',
                                          ),
                                        ),
                                        DataCell(
                                          TextButton(
                                            onPressed: () => _openDetail(item),
                                            child: const Text('Detalle'),
                                          ),
                                        ),
                                      ]
                                    : [
                                        DataCell(
                                          Text(
                                            '${_text(item['nombre'])} ${_text(item['apellido'])}'
                                                    .trim()
                                                    .isEmpty
                                                ? 'Sin nombre'
                                                : '${_text(item['nombre'])} ${_text(item['apellido'])}'
                                                      .trim(),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            _text(item['email']),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            _text(
                                                  item['universidad'],
                                                ).isNotEmpty
                                                ? '${_text(item['universidad'])}${_text(item['carrera']).isNotEmpty ? ' / ${_text(item['carrera'])}' : ''}'
                                                : _text(item['carrera']),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        DataCell(
                                          Text(_count(item['totalCampanas'])),
                                        ),
                                        DataCell(
                                          Text(_count(item['totalDonaciones'])),
                                        ),
                                        DataCell(
                                          Text(
                                            _dateValue(
                                              item['fechaUltimaDonacion'],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          TextButton(
                                            onPressed: () => _openDetail(item),
                                            child: const Text('Detalle'),
                                          ),
                                        ),
                                      ],
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Pagination(
                    page: result.page,
                    totalPages: result.totalPages,
                    onChanged: (page) {
                      setState(() => _page = page);
                      _load();
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilters(List<AdminCampaign> campaigns, List<String> periods) {
    InputDecoration decoration(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      isDense: true,
      border: const OutlineInputBorder(),
    );

    return Column(
      children: [
        TextField(
          controller: _searchController,
          onChanged: _scheduleSearch,
          decoration:
              decoration(
                _kind == _HistoryKind.collectors
                    ? 'Buscar nombre, apellido o correo'
                    : 'Buscar nombre, apellido o correo',
                Icons.search,
              ).copyWith(
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: () {
                          _searchController.clear();
                          _scheduleSearch('');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _campaignId,
          decoration: decoration('Campaña', Icons.campaign_outlined),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Todas las campañas'),
            ),
            for (final campaign in campaigns)
              DropdownMenuItem(
                value: campaign.id,
                child: Text(campaign.nombre, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            setState(() {
              _campaignId = value ?? '';
              _page = 1;
            });
            _load();
          },
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _period,
          decoration: decoration('Período académico', Icons.calendar_month),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Todos los períodos'),
            ),
            for (final period in periods)
              DropdownMenuItem(value: period, child: Text(period)),
          ],
          onChanged: (value) {
            setState(() {
              _period = value ?? '';
              _page = 1;
            });
            _load();
          },
        ),
        const SizedBox(height: 8),
        if (_kind == _HistoryKind.collectors)
          DropdownButtonFormField<String>(
            initialValue: _accountStatus,
            decoration: decoration('Estado de cuenta', Icons.person_outline),
            items: const [
              DropdownMenuItem(value: '', child: Text('Todos los estados')),
              DropdownMenuItem(value: 'activa', child: Text('Activa')),
              DropdownMenuItem(value: 'inactiva', child: Text('Inactiva')),
            ],
            onChanged: (value) {
              setState(() {
                _accountStatus = value ?? '';
                _page = 1;
              });
              _load();
            },
          )
        else
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _donationType,
                  decoration: decoration('Tipo', Icons.category_outlined),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos los tipos')),
                    DropdownMenuItem(value: 'fisica', child: Text('Física')),
                    DropdownMenuItem(
                      value: 'monetaria',
                      child: Text('Monetaria'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _donationType = value ?? '';
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _donationStatus,
                  decoration: decoration('Estado', Icons.flag_outlined),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos')),
                    DropdownMenuItem(
                      value: 'pendiente',
                      child: Text('Pendiente'),
                    ),
                    DropdownMenuItem(
                      value: 'asignada',
                      child: Text('Asignada'),
                    ),
                    DropdownMenuItem(
                      value: 'pendiente_recoleccion',
                      child: Text('Pend. recolección'),
                    ),
                    DropdownMenuItem(
                      value: 'recolectada',
                      child: Text('Recolectada'),
                    ),
                    DropdownMenuItem(
                      value: 'clasificada',
                      child: Text('Clasificada'),
                    ),
                    DropdownMenuItem(
                      value: 'en_entrega',
                      child: Text('En entrega'),
                    ),
                    DropdownMenuItem(
                      value: 'entregada',
                      child: Text('Entregada'),
                    ),
                    DropdownMenuItem(
                      value: 'cancelada',
                      child: Text('Cancelada'),
                    ),
                    DropdownMenuItem(
                      value: 'devolucion',
                      child: Text('Devolución'),
                    ),
                    DropdownMenuItem(
                      value: 'devuelta',
                      child: Text('Devuelta'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _donationStatus = value ?? '';
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
        if (_kind == _HistoryKind.collectors) ...[
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _role,
            decoration: decoration('Rol desempeñado', Icons.groups_outlined),
            items: const [
              DropdownMenuItem(value: '', child: Text('Todos los roles')),
              DropdownMenuItem(value: 'principal', child: Text('Principal')),
              DropdownMenuItem(value: 'secundario', child: Text('Secundario')),
            ],
            onChanged: (value) {
              setState(() {
                _role = value ?? '';
                _page = 1;
              });
              _load();
            },
          ),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickDate(start: true),
                icon: const Icon(Icons.event_outlined),
                label: Text('Desde: ${_dateLabel(_dateFrom)}'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickDate(start: false),
                icon: const Icon(Icons.event_outlined),
                label: Text('Hasta: ${_dateLabel(_dateTo)}'),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _clearFilters,
            icon: const Icon(Icons.filter_alt_off),
            label: const Text('Limpiar filtros'),
          ),
        ),
      ],
    );
  }

  Future<void> _openDetail(Map<String, dynamic> item) async {
    final id = _text(item['_id'] ?? item['id']);
    if (id.isEmpty) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _HistoryDetailPage(
          collector: _kind == _HistoryKind.collectors,
          id: id,
        ),
      ),
    );
  }
}

class _HistoryDetailPage extends StatefulWidget {
  final bool collector;
  final String id;

  const _HistoryDetailPage({required this.collector, required this.id});

  @override
  State<_HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<_HistoryDetailPage> {
  final TextEditingController _campaignSearchController =
      TextEditingController();
  bool _loading = true;
  String _error = '';
  String _campaignQuery = '';
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _campaignSearchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final source = sl<AdminHistoryRemoteDataSource>();
      final result = widget.collector
          ? await source.getCollectorDetail(widget.id)
          : await source.getDonorDetail(widget.id);
      if (mounted) {
        setState(() => _data = result);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Failure: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final profile = data?[widget.collector ? 'recolector' : 'donante'];
    final rawCampaigns = data?['campanas'];
    final campaigns = rawCampaigns is List
        ? rawCampaigns
              .whereType<Map>()
              .map((campaign) {
                return Map<String, dynamic>.fromEntries(
                  campaign.entries.map(
                    (entry) => MapEntry(entry.key.toString(), entry.value),
                  ),
                );
              })
              .where((campaign) {
                final query = _campaignQuery.trim().toLowerCase();
                if (query.isEmpty) return true;
                final searchable = [
                  campaign['campanaNombre'] ?? campaign['nombre'],
                  campaign['periodoAcademico'],
                  campaign['rolDesempenado'],
                  campaign['estadoParticipacion'],
                  (campaign['puntoRecoleccion'] as Map?)?['nombre'],
                ].map(_text).join(' ').toLowerCase();
                return searchable.contains(query);
              })
              .toList()
        : <Map<String, dynamic>>[];

    final profileMap = profile is Map
        ? Map<String, dynamic>.fromEntries(
            profile.entries.map(
              (entry) => MapEntry(entry.key.toString(), entry.value),
            ),
          )
        : const <String, dynamic>{};

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.collector ? 'Detalle del recolector' : 'Detalle del donante',
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
          ? _HistoryError(message: _error, onRetry: _load)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _ProfileCard(profile: profileMap),
                  const SizedBox(height: 16),
                  _SectionTitle('Campañas asociadas'),
                  const SizedBox(height: 8),
                  if (widget.collector)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: _campaignSearchController,
                        onChanged: (value) =>
                            setState(() => _campaignQuery = value),
                        decoration: InputDecoration(
                          labelText: 'Filtrar campañas',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _campaignQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Limpiar filtro',
                                  onPressed: () {
                                    _campaignSearchController.clear();
                                    setState(() => _campaignQuery = '');
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  if (campaigns.isEmpty)
                    const _HistoryEmpty(message: 'No hay campañas asociadas.')
                  else
                    _CampaignsTable(
                      campaigns: campaigns,
                      collector: widget.collector,
                      onOpenCampaign: _openCampaign,
                    ),
                ],
              ),
            ),
    );
  }

  Future<void> _openCampaign(Map<String, dynamic> campaign) async {
    final campaignId = _text(campaign['campanaId'] ?? campaign['_id']);
    if (campaignId.isEmpty || !mounted) return;
    if (widget.collector) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => _CollectorCampaignDonationsPage(
            collectorId: widget.id,
            campaignId: campaignId,
            isPrincipal: isPrincipalCollectorRole(
              _text(campaign['rolDesempenado']),
            ),
            campaignName: _text(
              campaign['campanaNombre'] ?? campaign['nombre'],
            ),
          ),
        ),
      );
    } else {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => _DonorCampaignDonationsPage(
            donorId: widget.id,
            campaignId: campaignId,
            campaignName: _text(
              campaign['campanaNombre'] ?? campaign['nombre'],
            ),
          ),
        ),
      );
    }
  }
}

class _ProfileCard extends StatelessWidget {
  final Map<String, dynamic> profile;

  const _ProfileCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final name = '${_text(profile['nombre'])} ${_text(profile['apellido'])}'
        .trim();
    final rows = <(String, String)>[
      ('Correo', _text(profile['email'])),
      ('Universidad', _text(profile['universidad'])),
      ('Carrera', _text(profile['carrera'])),
      ('Semestre', _text(profile['semestre'])),
      ('Estado', profile['estadoCuenta'] == true ? 'Activa' : 'Inactiva'),
      if (_text(profile['ciudad']).isNotEmpty)
        ('Ciudad', _text(profile['ciudad'])),
      if (_text(profile['telefono']).isNotEmpty)
        ('Teléfono', _text(profile['telefono'])),
    ];

    final visibleRows = rows.where((row) => row.$2.isNotEmpty).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name.isEmpty ? 'Sin nombre' : name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (visibleRows.isEmpty)
              const Text('Sin datos de perfil')
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: MediaQuery.of(context).size.width - 64,
                  ),
                  child: DataTable(
                    headingRowColor: const WidgetStatePropertyAll(
                      Color(0xFF2F5D8A),
                    ),
                    headingTextStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    dataTextStyle: const TextStyle(fontSize: 12),
                    columnSpacing: 16,
                    horizontalMargin: 12,
                    columns: const [
                      DataColumn(label: Text('Campo')),
                      DataColumn(label: Text('Valor')),
                    ],
                    rows: visibleRows
                        .map(
                          (row) => DataRow(
                            cells: [
                              DataCell(Text(row.$1, softWrap: false)),
                              DataCell(Text(row.$2, softWrap: false)),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
    );
  }
}

class _CampaignsTable extends StatelessWidget {
  final List<Map<String, dynamic>> campaigns;
  final bool collector;
  final Future<void> Function(Map<String, dynamic> campaign) onOpenCampaign;

  const _CampaignsTable({
    required this.campaigns,
    required this.collector,
    required this.onOpenCampaign,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: const WidgetStatePropertyAll(Color(0xFF2F5D8A)),
          headingTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          dataTextStyle: const TextStyle(fontSize: 12),
          columnSpacing: 14,
          horizontalMargin: 12,
          columns: const [
            DataColumn(label: Text('Campaña')),
            DataColumn(label: Text('Periodo')),
            DataColumn(label: Text('Fecha asignación')),
            DataColumn(label: Text('Rol')),
            DataColumn(label: Text('Estado')),
            DataColumn(label: Text('Punto')),
            DataColumn(label: Text('Acción')),
          ],
          rows: campaigns
              .map(
                (campaign) => DataRow(
                  cells: [
                    DataCell(
                      Text(
                        _text(campaign['campanaNombre'] ?? campaign['nombre']),
                      ),
                    ),
                    DataCell(Text(_text(campaign['periodoAcademico']))),
                    DataCell(
                      Text(
                        _dateValue(
                          collector
                              ? campaign['fechaAsignacion']
                              : campaign['fechaParticipacion'],
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        collector
                            ? _text(campaign['rolDesempenado'])
                            : _text(campaign['tipo']),
                      ),
                    ),
                    DataCell(
                      Text(
                        collector
                            ? _text(campaign['estadoParticipacion'])
                            : _text(campaign['estadoCampana']),
                      ),
                    ),
                    DataCell(
                      Text(
                        collector
                            ? _text(
                                (campaign['puntoRecoleccion']
                                    as Map?)?['nombre'],
                              )
                            : _text(campaign['lugar']),
                      ),
                    ),
                    DataCell(
                      IconButton.filledTonal(
                        tooltip: 'Ver donaciones de esta campaña',
                        onPressed: () => onOpenCampaign(campaign),
                        icon: const Icon(Icons.visibility_outlined, size: 18),
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _CollectorCampaignDonationsPage extends StatelessWidget {
  final String collectorId;
  final String campaignId;
  final bool isPrincipal;
  final String campaignName;

  const _CollectorCampaignDonationsPage({
    required this.collectorId,
    required this.campaignId,
    required this.isPrincipal,
    required this.campaignName,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(campaignName.isEmpty ? 'Donaciones' : campaignName),
    ),
    body: _CollectorCampaignDonationsBody(
      collectorId: collectorId,
      campaignId: campaignId,
      isPrincipal: isPrincipal,
    ),
  );
}

class _CollectorCampaignDonationsBody extends StatefulWidget {
  final String collectorId;
  final String campaignId;
  final bool isPrincipal;

  const _CollectorCampaignDonationsBody({
    required this.collectorId,
    required this.campaignId,
    required this.isPrincipal,
  });

  @override
  State<_CollectorCampaignDonationsBody> createState() =>
      _CollectorCampaignDonationsBodyState();
}

class _CollectorCampaignDonationsBodyState
    extends State<_CollectorCampaignDonationsBody> {
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future;
  String _query = '';
  String _status = '';

  @override
  void initState() {
    super.initState();
    _future = _loadDonations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadDonations() =>
      sl<AdminHistoryRemoteDataSource>().getCollectorCampaignDonations(
        collectorId: widget.collectorId,
        campaignId: widget.campaignId,
      );

  void _refresh() {
    setState(() {
      _future = _loadDonations();
    });
  }

  List<Map<String, dynamic>> _filterDonations(
    List<Map<String, dynamic>> donations,
  ) {
    final query = _query.trim().toLowerCase();
    return donations.where((donation) {
      final matchesStatus =
          _status.isEmpty || _text(donation['estado']).toLowerCase() == _status;
      final searchable = [
        donation['codigo'],
        donation['nombreBien'],
        donation['descripcion'],
        donation['categoria'],
      ].map(_text).join(' ').toLowerCase();
      return matchesStatus && (query.isEmpty || searchable.contains(query));
    }).toList();
  }

  Widget _donationsTable(List<Map<String, dynamic>> items) {
    final rows = items
        .map(
          (item) => DataRow(
            cells: [
              DataCell(
                Text(
                  _text(item['codigo']).isEmpty
                      ? 'Donación'
                      : _text(item['codigo']),
                ),
              ),
              DataCell(
                Text(
                  collectorVisibleStatusLabel(
                    item['estado'],
                    isPrincipal: widget.isPrincipal,
                  ),
                ),
              ),
              DataCell(Text(_dateValue(item['fechaRecoleccion']))),
              DataCell(
                IconButton.filledTonal(
                  tooltip: 'Ver detalle y trazabilidad',
                  onPressed: () => _showDonation(context, item),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                ),
              ),
            ],
          ),
        )
        .toList();

    return Card(
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: const WidgetStatePropertyAll(Color(0xFF2F5D8A)),
          headingTextStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          dataTextStyle: const TextStyle(fontSize: 12),
          columnSpacing: 16,
          horizontalMargin: 12,
          columns: const [
            DataColumn(label: Text('Código')),
            DataColumn(label: Text('Estado')),
            DataColumn(label: Text('Fecha')),
            DataColumn(label: Text('Ver')),
          ],
          rows: rows,
        ),
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return _HistoryError(
          message: snapshot.error.toString().replaceFirst('Failure: ', ''),
          onRetry: _refresh,
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final allItems = snapshot.data ?? const <Map<String, dynamic>>[];
      final items = _filterDonations(allItems);

      return RefreshIndicator(
        onRefresh: () async => _refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText: 'Buscar donación',
                hintText: 'Código, bien, descripción o categoría',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: InputDecoration(
                labelText: 'Filtrar por estado',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: const [
                DropdownMenuItem(value: '', child: Text('Todos los estados')),
                DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
                DropdownMenuItem(value: 'asignada', child: Text('Asignada')),
                DropdownMenuItem(
                  value: 'pendiente_recoleccion',
                  child: Text('Pendiente de recolección'),
                ),
                DropdownMenuItem(
                  value: 'recolectada',
                  child: Text('Recolectada'),
                ),
                DropdownMenuItem(
                  value: 'en_entrega',
                  child: Text('En entrega'),
                ),
                DropdownMenuItem(value: 'entregada', child: Text('Entregada')),
                DropdownMenuItem(value: 'cancelada', child: Text('Cancelada')),
                DropdownMenuItem(value: 'devuelta', child: Text('Devuelta')),
              ],
              onChanged: (value) => setState(() => _status = value ?? ''),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _query.isEmpty && _status.isEmpty
                    ? null
                    : () => setState(() {
                        _searchController.clear();
                        _query = '';
                        _status = '';
                      }),
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Limpiar filtros'),
              ),
            ),
            if (allItems.isEmpty)
              const _HistoryEmpty(
                message: 'No hay donaciones para esta campaña.',
              )
            else if (items.isEmpty)
              const _HistoryEmpty(
                message: 'Ninguna donación coincide con los filtros.',
              )
            else
              _donationsTable(items),
          ],
        ),
      );
    },
  );

  Future<void> _showDonation(
    BuildContext context,
    Map<String, dynamic> donation,
  ) async {
    final donationId = _text(donation['_id'] ?? donation['id']);
    if (donationId.isEmpty) {
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            _text(donation['codigo']).isEmpty
                ? 'Detalle de donación'
                : _text(donation['codigo']),
          ),
          content: SingleChildScrollView(
            child: Text(
              [
                'Estado: ${collectorVisibleStatusLabel(donation['estado'], isPrincipal: widget.isPrincipal)}',
                'Fecha: ${_dateValue(donation['fechaRecoleccion'])}',
                'Descripción: ${_text(donation['descripcion'])}',
              ].join('\n'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
      return;
    }

    try {
      final trace = await sl<AdminHistoryRemoteDataSource>().getDonationTrace(
        donationId,
      );
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _DonationTraceDialog(
          trace: trace,
          isPrincipalCollector: widget.isPrincipal,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            _text(donation['codigo']).isEmpty
                ? 'Detalle de donación'
                : _text(donation['codigo']),
          ),
          content: SingleChildScrollView(
            child: Text(error.toString().replaceFirst('Failure: ', '')),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cerrar'),
            ),
          ],
        ),
      );
    }
  }
}

class _DonorCampaignDonationsPage extends StatefulWidget {
  final String donorId;
  final String campaignId;
  final String campaignName;

  const _DonorCampaignDonationsPage({
    required this.donorId,
    required this.campaignId,
    required this.campaignName,
  });

  @override
  State<_DonorCampaignDonationsPage> createState() =>
      _DonorCampaignDonationsPageState();
}

class _DonorCampaignDonationsPageState
    extends State<_DonorCampaignDonationsPage> {
  AdminHistoryPageResult? _result;
  bool _loading = true;
  String _error = '';
  int _page = 1;
  String _type = '';
  String _status = '';
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final result = await sl<AdminHistoryRemoteDataSource>()
          .getDonorCampaignDonations(
            donorId: widget.donorId,
            campaignId: widget.campaignId,
            page: _page,
            filters: {
              if (_type.isNotEmpty) 'tipo': _type,
              if (_status.isNotEmpty) 'estado': _status,
              if (_dateFrom != null) 'fechaDesde': _formatDate(_dateFrom!),
              if (_dateTo != null) 'fechaHasta': _formatDate(_dateTo!),
            },
          );
      if (mounted) {
        setState(() => _result = result);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Failure: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _pickDate(bool start) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    setState(() {
      if (start) {
        _dateFrom = date;
      } else {
        _dateTo = date;
      }
      _page = 1;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.campaignName.isEmpty ? 'Donaciones' : widget.campaignName,
      ),
    ),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration: const InputDecoration(labelText: 'Tipo'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos')),
                    DropdownMenuItem(value: 'fisica', child: Text('Física')),
                    DropdownMenuItem(
                      value: 'monetaria',
                      child: Text('Monetaria'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _type = value ?? '';
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Todos')),
                    DropdownMenuItem(
                      value: 'pendiente',
                      child: Text('Pendiente'),
                    ),
                    DropdownMenuItem(
                      value: 'asignada',
                      child: Text('Asignada'),
                    ),
                    DropdownMenuItem(
                      value: 'recolectada',
                      child: Text('Recolectada'),
                    ),
                    DropdownMenuItem(
                      value: 'clasificada',
                      child: Text('Clasificada'),
                    ),
                    DropdownMenuItem(
                      value: 'en_entrega',
                      child: Text('En entrega'),
                    ),
                    DropdownMenuItem(
                      value: 'entregada',
                      child: Text('Entregada'),
                    ),
                    DropdownMenuItem(
                      value: 'cancelada',
                      child: Text('Cancelada'),
                    ),
                    DropdownMenuItem(
                      value: 'devolucion',
                      child: Text('Devolución'),
                    ),
                    DropdownMenuItem(
                      value: 'devuelta',
                      child: Text('Devuelta'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _status = value ?? '';
                      _page = 1;
                    });
                    _load();
                  },
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => _pickDate(true),
                child: Text('Desde: ${_dateLabel(_dateFrom)}'),
              ),
              TextButton(
                onPressed: () => _pickDate(false),
                child: Text('Hasta: ${_dateLabel(_dateTo)}'),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _type = '';
                    _status = '';
                    _dateFrom = null;
                    _dateTo = null;
                    _page = 1;
                  });
                  _load();
                },
                child: const Text('Limpiar'),
              ),
            ],
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error.isNotEmpty)
            _HistoryError(message: _error, onRetry: _load)
          else if (_result == null || _result!.items.isEmpty)
            const _HistoryEmpty(
              message: 'No hay donaciones para estos filtros.',
            )
          else ...[
            Card(
              color: Colors.white,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: const WidgetStatePropertyAll(
                    Color(0xFF2F5D8A),
                  ),
                  headingTextStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  dataTextStyle: const TextStyle(fontSize: 12),
                  columnSpacing: 14,
                  horizontalMargin: 12,
                  columns: const [
                    DataColumn(label: Text('Donación')),
                    DataColumn(label: Text('Tipo')),
                    DataColumn(label: Text('Estado')),
                    DataColumn(label: Text('Fecha')),
                    DataColumn(label: Text('Acción')),
                  ],
                  rows: _result!.items
                      .map(
                        (item) => DataRow(
                          cells: [
                            DataCell(
                              Text(
                                _text(item['nombreBien']).isEmpty
                                    ? _text(item['descripcion']).isEmpty
                                          ? 'Donación'
                                          : _text(item['descripcion'])
                                    : _text(item['nombreBien']),
                              ),
                            ),
                            DataCell(Text(_text(item['tipo']))),
                            DataCell(
                              Text(_donationStatusLabel(item['estado'])),
                            ),
                            DataCell(Text(_dateValue(item['fechaRegistro']))),
                            DataCell(
                              TextButton(
                                onPressed: () => _showDonation(item),
                                child: const Text('Ver'),
                              ),
                            ),
                          ],
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            _Pagination(
              page: _result!.page,
              totalPages: _result!.totalPages,
              onChanged: (page) {
                setState(() => _page = page);
                _load();
              },
            ),
          ],
        ],
      ),
    ),
  );

  String _dateLabel(DateTime? date) => date == null
      ? 'Cualquier fecha'
      : '${date.day}/${date.month}/${date.year}';

  Future<void> _showDonation(Map<String, dynamic> donation) async {
    final donationId = _text(donation['_id'] ?? donation['id']);
    if (donationId.isEmpty) {
      _showSimpleDonationDialog(donation);
      return;
    }

    try {
      final trace = await sl<AdminHistoryRemoteDataSource>().getDonationTrace(
        donationId,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => _DonationTraceDialog(trace: trace),
      );
    } catch (error) {
      if (!mounted) return;
      _showSimpleDonationDialog(donation, fallbackMessage: error.toString());
    }
  }

  void _showSimpleDonationDialog(
    Map<String, dynamic> donation, {
    String? fallbackMessage,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          _text(donation['nombreBien']).isEmpty
              ? 'Detalle de donación'
              : _text(donation['nombreBien']),
        ),
        content: SingleChildScrollView(
          child: Text(
            fallbackMessage ??
                [
                  'Tipo: ${_text(donation['tipo'])}',
                  'Estado: ${_donationStatusLabel(donation['estado'])}',
                  'Descripción: ${_text(donation['descripcion'])}',
                  'Categoría: ${_text(donation['categoria'])}',
                  'Cantidad: ${_text(donation['cantidad'])}',
                  'Fecha: ${_dateValue(donation['fechaRegistro'])}',
                ].join('\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _DonationTraceDialog extends StatelessWidget {
  final Map<String, dynamic> trace;
  final bool? isPrincipalCollector;

  const _DonationTraceDialog({required this.trace, this.isPrincipalCollector});

  @override
  Widget build(BuildContext context) {
    final donation = trace['donacion'] is Map
        ? Map<String, dynamic>.from(trace['donacion'] as Map)
        : <String, dynamic>{};
    final rawHistory = trace['historialEstados'] is List
        ? (trace['historialEstados'] as List)
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList()
        : <Map<String, dynamic>>[];
    final history = isPrincipalCollector == null
        ? rawHistory
        : collectorVisibleTraceHistory(
            rawHistory,
            isPrincipal: isPrincipalCollector!,
          );
    final latestEvent = _latestTraceEvent(history);
    final rawDonationStatus = _text(donation['estado']);
    final latestStatus = rawDonationStatus.isNotEmpty
        ? (isPrincipalCollector == null
              ? _donationStatusLabel(donation['estado'])
              : collectorVisibleStatusLabel(
                  donation['estado'],
                  isPrincipal: isPrincipalCollector!,
                ))
        : latestEvent == null
        ? ''
        : _donationStatusLabel(latestEvent['estado']);
    final name = _text(donation['nombreBien']).isNotEmpty
        ? _text(donation['nombreBien'])
        : 'Detalle de donación';

    final theme = Theme.of(context);
    return AlertDialog(
      constraints: const BoxConstraints(maxWidth: 560),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      title: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _traceInfoChip(
                    context,
                    Icons.flag_outlined,
                    isPrincipalCollector == null
                        ? _donationStatusLabel(donation['estado'])
                        : collectorVisibleStatusLabel(
                            donation['estado'],
                            isPrincipal: isPrincipalCollector!,
                          ),
                  ),
                  if (_text(donation['tipo']).isNotEmpty)
                    _traceInfoChip(
                      context,
                      Icons.category_outlined,
                      _text(donation['tipo']),
                    ),
                  if (_text(donation['cantidad']).isNotEmpty)
                    _traceInfoChip(
                      context,
                      Icons.numbers_outlined,
                      'Cantidad ${_text(donation['cantidad'])}',
                    ),
                ],
              ),
              if (latestStatus.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withValues(
                      alpha: 0.14,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.route_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Último estado alcanzado',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              latestStatus,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            if (latestEvent != null) ...[
                              _traceResponsibleText(latestEvent),
                              if (_text(latestEvent['fecha']).isNotEmpty)
                                Text(
                                  'Actualizado: ${_dateTimeValue(latestEvent['fecha'])}',
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_text(donation['descripcion']).isNotEmpty) ...[
                const SizedBox(height: 12),
                _traceDetailLine('Descripción', _text(donation['descripcion'])),
              ],
              if (_text(donation['categoria']).isNotEmpty)
                _traceDetailLine('Categoría', _text(donation['categoria'])),
              _traceDetailLine(
                'Fecha registrada',
                _dateValue(donation['fechaRegistro']),
              ),
              const SizedBox(height: 16),
              Text(
                'Trazabilidad',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              if (history.isEmpty)
                const Text('Sin trazabilidad disponible.')
              else ...[
                for (var index = 0; index < history.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            if (index < history.length - 1)
                              Container(
                                width: 2,
                                height: 52,
                                color: theme.colorScheme.outlineVariant,
                              ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _traceHistoryCard(context, history[index]),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }

  Widget _traceInfoChip(BuildContext context, IconData icon, String label) {
    final theme = Theme.of(context);
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      visualDensity: VisualDensity.compact,
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      side: BorderSide.none,
    );
  }

  Widget _traceDetailLine(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(value),
      ],
    ),
  );

  Widget _traceHistoryCard(BuildContext context, Map<String, dynamic> entry) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _donationStatusLabel(entry['estado']),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Text(
            _dateTimeValue(entry['fecha']),
            style: theme.textTheme.bodySmall,
          ),
          _traceResponsibleText(entry),
          if (_text(entry['observaciones']).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Observación: ${_text(entry['observaciones'])}'),
            ),
        ],
      ),
    );
  }

  Widget _traceResponsibleText(Map<String, dynamic> entry) {
    final responsable =
        entry['responsable'] ??
        entry['responsableDetalle'] ??
        entry['recolector'] ??
        entry['usuario'];
    if (responsable is! Map) {
      return const SizedBox.shrink();
    }
    final person = Map<String, dynamic>.from(responsable);
    final name = '${_text(person['nombre'])} ${_text(person['apellido'])}'
        .trim();
    if (name.isEmpty && _text(person['rol']).isEmpty) {
      return const SizedBox.shrink();
    }
    return Text(
      'Recolector: ${name.isEmpty ? _text(person['rol']) : name}'
      '${_text(person['rol']).isEmpty ? '' : ' (${_text(person['rol'])})'}',
    );
  }

  Map<String, dynamic>? _latestTraceEvent(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return null;
    Map<String, dynamic>? latest;
    DateTime? latestDate;
    for (final event in history) {
      final date = DateTime.tryParse(_text(event['fecha']));
      if (latest == null ||
          (date != null && (latestDate == null || date.isAfter(latestDate)))) {
        latest = event;
        latestDate = date;
      }
    }
    return latest;
  }
}

class _Pagination extends StatelessWidget {
  final int page;
  final int totalPages;
  final ValueChanged<int> onChanged;

  const _Pagination({
    required this.page,
    required this.totalPages,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: page > 1 ? () => onChanged(page - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text('$page / $totalPages'),
        IconButton(
          onPressed: page < totalPages ? () => onChanged(page + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class _HistoryError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _HistoryError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
      ),
    ),
  );
}

class _HistoryEmpty extends StatelessWidget {
  final String message;

  const _HistoryEmpty({
    this.message = 'No hay resultados para los filtros seleccionados.',
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Center(child: Text(message, textAlign: TextAlign.center)),
  );
}

String _text(dynamic value) => value == null ? '' : value.toString().trim();

String _donationStatusLabel(dynamic value) {
  final raw = _text(value);
  final status = donationStatusFromString(raw);
  return status == DonationStatus.unknown ? raw : status.label;
}

String _count(dynamic value) => value is num
    ? value.toInt().toString()
    : int.tryParse('$value')?.toString() ?? '0';

String _dateValue(dynamic value) {
  if (value == null || value.toString().isEmpty) return 'No registrada';
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return 'No registrada';
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _dateTimeValue(dynamic value) {
  if (value == null || value.toString().isEmpty) return 'No registrada';
  final date = DateTime.tryParse(value.toString())?.toLocal();
  if (date == null) return 'No registrada';
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

String _formatDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
