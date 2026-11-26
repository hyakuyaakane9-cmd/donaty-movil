import 'dart:async';

import 'package:flutter/material.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_donations_page.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_history_entry.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_campaign_history_page.dart';

class CampaignHistoryPage extends StatefulWidget {
  final bool administrator;
  final String collectorId;

  const CampaignHistoryPage({
    super.key,
    required this.administrator,
    this.collectorId = '',
  });

  @override
  State<CampaignHistoryPage> createState() => _CampaignHistoryPageState();
}

class _CampaignHistoryPageState extends State<CampaignHistoryPage>
    with WidgetsBindingObserver {
  bool _loading = true;
  String _error = '';
  List<CampaignHistoryEntry> _campaigns = const [];
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  String _query = '';
  String _selectedPeriod = '';
  String _selectedCampaign = '';
  String _selectedStatus = '';
  int _requestVersion = 0;
  final Map<String, String> _knownCampaigns = {};
  final Set<String> _knownPeriods = {};
  final Set<String> _knownStatuses = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final requestVersion = ++_requestVersion;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = '';
      });
    }
    try {
      final campaigns = await sl<GetCampaignHistoryUseCase>()(
        query: _query,
        periodoAcademico: _selectedPeriod,
        campaignId: _selectedCampaign,
        status: _selectedStatus,
        collectorId: widget.administrator ? widget.collectorId : '',
      );
      if (mounted && requestVersion == _requestVersion) {
        setState(() {
          _campaigns = campaigns;
          for (final campaign in campaigns) {
            if (campaign.id.isNotEmpty) {
              _knownCampaigns[campaign.id] = campaign.name;
            }
            if (campaign.periodoAcademico.isNotEmpty) {
              _knownPeriods.add(campaign.periodoAcademico);
            }
            if (campaign.status.isNotEmpty &&
                campaign.status != 'No disponible') {
              _knownStatuses.add(campaign.status);
            }
          }
          _loading = false;
        });
      }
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
    _searchDebounce = Timer(const Duration(milliseconds: 350), () => _load());
  }

  Future<void> _select(CampaignHistoryEntry campaign) async {
    if (widget.administrator) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CampaignDonationsPage(
            campaign: AdminCampaign(id: campaign.id, nombre: campaign.name),
          ),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CollectorCampaignHistoryPage(
            campaignId: campaign.id,
            campaignName: campaign.name,
            campaignPeriod: campaign.periodoAcademico,
          ),
        ),
      );
    }
    if (mounted) await _load();
  }

  String _date(DateTime? date) {
    if (date == null) return 'No registrada';
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
  }

  Widget _filters() {
    final theme = Theme.of(context);
    InputDecoration decoration(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );

    return Column(
      children: [
        TextField(
          controller: _searchController,
          onChanged: _onSearchChanged,
          decoration: decoration('Buscar campaña', Icons.search).copyWith(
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
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _selectedPeriod,
          decoration: decoration(
            'Período académico',
            Icons.calendar_month_outlined,
          ),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Todos los períodos'),
            ),
            for (final period in _knownPeriods)
              DropdownMenuItem(value: period, child: Text(period)),
          ],
          onChanged: (value) {
            setState(() => _selectedPeriod = value ?? '');
            _load();
          },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _selectedCampaign,
          decoration: decoration('Campaña', Icons.campaign_outlined),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Todas las campañas'),
            ),
            for (final entry in _knownCampaigns.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: (value) {
            setState(() => _selectedCampaign = value ?? '');
            _load();
          },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _selectedStatus,
          decoration: decoration('Estado', Icons.flag_outlined),
          items: [
            const DropdownMenuItem(value: '', child: Text('Todos los estados')),
            for (final status in _knownStatuses)
              DropdownMenuItem(value: status, child: Text(status)),
          ],
          onChanged: (value) {
            setState(() => _selectedStatus = value ?? '');
            _load();
          },
        ),
        if (_loading) ...[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _error,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.administrator
          ? const DonatyAppBar(
              title: 'Historial de campañas',
              subtitle: 'Campañas y bienes registrados',
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _filters(),
            const SizedBox(height: 12),
            if (!_loading && _error.isEmpty && _campaigns.isEmpty)
              const Card(
                color: Colors.white,
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No hay campañas para los filtros seleccionados.',
                  ),
                ),
              )
            else if (!_loading && _error.isEmpty)
              Card(
                color: Colors.white,
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: const WidgetStatePropertyAll(
                      Color(0xFF2F5D8A),
                    ),
                    headingTextStyle: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                    columns: const [
                      DataColumn(label: Text('Campaña')),
                      DataColumn(label: Text('Registro')),
                      DataColumn(label: Text('Período')),
                      DataColumn(label: Text('Bienes')),
                      DataColumn(label: Text('Estado')),
                      DataColumn(label: Text('Recolector')),
                      DataColumn(label: Text('Acción')),
                    ],
                    rows: _campaigns
                        .map(
                          (campaign) => DataRow(
                            cells: [
                              DataCell(Text(campaign.name)),
                              DataCell(Text(_date(campaign.registeredAt))),
                              DataCell(
                                Text(
                                  campaign.periodoAcademico.isEmpty
                                      ? 'No disponible'
                                      : campaign.periodoAcademico,
                                ),
                              ),
                              DataCell(Text(campaign.totalGoodsLabel)),
                              DataCell(Text(campaign.status)),
                              DataCell(
                                Text(
                                  campaign.collectors.isEmpty
                                      ? 'No asignado'
                                      : campaign.collectors.join(', '),
                                ),
                              ),
                              DataCell(
                                TextButton(
                                  onPressed: () => _select(campaign),
                                  child: const Text('Seleccionar'),
                                ),
                              ),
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
