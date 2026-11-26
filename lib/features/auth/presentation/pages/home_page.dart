// PANTALLA: Inicio principal por rol.
// FUNCIÓN: Muestra las secciones disponibles para el rol autenticado.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_service.dart';
import 'package:donaty_movil/core/widgets/donaty_app_bar.dart';
import 'package:donaty_movil/core/notifications/push_notification_service.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/auth/domain/entities/user.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_admin_bloc.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/admin_campaigns_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/campaign_history_page.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/pages/admin_statistics_page.dart';
import 'package:donaty_movil/features/campaigns/presentation/bloc/campaigns_bloc.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/presentation/pages/campaigns_page.dart';
import 'package:donaty_movil/features/campaigns/presentation/pages/campaign_detail_page.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/chat/presentation/pages/chats_page.dart';
import 'package:donaty_movil/features/chat/data/chat_remote_data_source.dart';
import 'package:donaty_movil/features/donation_admin/presentation/pages/admin_donation_detail_page.dart';
import 'package:donaty_movil/features/donation_admin/presentation/bloc/admin_donations_bloc.dart';
import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_assigned_campaigns_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_donations_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_location_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donor_donations_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/collector_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/presentation/pages/donor_donation_detail_page.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:donaty_movil/features/profile/presentation/pages/settings_menu_page.dart';
import 'package:donaty_movil/features/qr_scan/presentation/pages/qr_entry_page.dart';
import 'package:donaty_movil/features/users/presentation/bloc/users_bloc.dart';
import 'package:donaty_movil/features/users/presentation/pages/users_page.dart';
import 'package:donaty_movil/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:donaty_movil/features/admin_history/presentation/pages/admin_history_page.dart';

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String subtitle;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.subtitle,
  });
}

class HomePage extends StatefulWidget {
  final User user;

  const HomePage({super.key, required this.user});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int _index = 0;
  bool _trackingStartInProgress = false;
  BuildContext? _navigationContext;

  String get _role => AppRoles.normalize(widget.user.role);
  bool get _isDonor => _role == AppRoles.donante;
  bool get _isCollector => _role == AppRoles.recolector;
  bool get _isAdmin => _role == AppRoles.admin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    sl<PushNotificationService>().setTapHandler(_openNotification);
    if (_isCollector) {
      unawaited(_startCollectorTracking());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isCollector && state == AppLifecycleState.resumed) {
      unawaited(_startCollectorTracking());
    }
    if (state == AppLifecycleState.resumed) {
      _refreshSelectedSection();
    }
  }

  void _refreshSelectedSection() {
    if (!mounted || _index >= _items.length) return;
    switch (_items[_index].label) {
      case 'Campañas':
        context.read<CampaignsBloc>().add(
          CampaignsRequested(includeDonorHistory: _isDonor),
        );
        break;
      case 'Mis donaciones':
        context.read<DonorDonationsBloc>().add(const DonorDonationsRequested());
        break;
      case 'Campañas y donaciones':
        context.read<CampaignsBloc>().add(
          const CampaignsRequested(includeCollectorHistory: true),
        );
        context.read<CollectorDonationsBloc>().add(
          const CollectorDonationsRequested(),
        );
        break;
      case 'Gestión':
        context.read<UsersBloc>().add(const UsersRequested());
        context.read<CampaignAdminBloc>().add(const CampaignAdminRequested());
        break;
    }
  }

  Future<void> _startCollectorTracking() async {
    if (_trackingStartInProgress || !mounted) return;
    _trackingStartInProgress = true;
    try {
      await sl<CollectorLocationTrackingService>().start();
    } catch (error, stackTrace) {
      debugPrint('No se pudo reactivar el seguimiento GPS: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _trackingStartInProgress = false;
    }
  }

  Future<void> _openCollectorLocation() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const CollectorLocationPage()),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    sl<PushNotificationService>().clearTapHandler();
    super.dispose();
  }

  Future<void> _openNotification(Map<String, String> data) async {
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final navigationContext = _navigationContext;
    if (navigationContext == null || !navigationContext.mounted) return;
    final type = data['tipo'] ?? data['type'];
    final donationId =
        (data['donacionId'] ?? data['donationId'] ?? data['donation_id'])
            ?.trim();
    final campaignId =
        (data['campanaId'] ?? data['campaignId'] ?? data['campaign_id'] ?? '')
            .trim();
    debugPrint(
      'Abriendo notificación: campanaId="$campaignId", '
      'donacionId="${donationId ?? ''}"',
    );
    if (type == 'message') {
      final roomId = data['roomId'];
      if (roomId == null || roomId.isEmpty) return;
      final conversations = await sl<ChatRemoteDataSource>().getConversations();
      if (!mounted) return;
      final conversation = conversations.firstWhere(
        (item) => item.roomId == roomId || item.id == roomId,
        orElse: () => throw StateError('Conversación no encontrada'),
      );
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            conversation: conversation,
            currentUserId: widget.user.id,
            currentUserRole: widget.user.role,
            remote: sl<ChatRemoteDataSource>(),
          ),
        ),
      );
      return;
    }
    if (type == 'collector_geofence' && _isAdmin) {
      final outside = data['state'] == 'fuera';
      final capturedAt = DateTime.tryParse(data['capturedAt'] ?? '')?.toLocal();
      final capturedAtText = capturedAt == null
          ? 'No disponible'
          : '${capturedAt.day.toString().padLeft(2, '0')}/'
                '${capturedAt.month.toString().padLeft(2, '0')}/'
                '${capturedAt.year} ${capturedAt.hour.toString().padLeft(2, '0')}:'
                '${capturedAt.minute.toString().padLeft(2, '0')}';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            outside
                ? 'Alerta: recolector fuera del área'
                : 'Recolector dentro del área autorizada',
          ),
          content: Text(
            'Recolector: ${data['collectorName'] ?? data['collectorId'] ?? 'No disponible'}\n'
            'Campaña: ${data['campaignName'] ?? data['campaignId'] ?? 'No disponible'}\n'
            'Punto: ${data['pointName'] ?? data['pointId'] ?? 'No disponible'}\n'
            'Fecha de captura: $capturedAtText\n'
            'Coordenadas: ${data['latitude'] ?? '—'}, ${data['longitude'] ?? '—'}',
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
    if ((donationId == null || donationId.isEmpty) && _isCollector) {
      if (campaignId.isEmpty) return;
      try {
        final campaigns = await sl<GetCampaignsUseCase>()();
        if (!mounted) return;
        Campaign? campaign;
        for (final item in campaigns) {
          if (item.id == campaignId) {
            campaign = item;
            break;
          }
        }
        final selectedCampaign = campaign;
        if (selectedCampaign == null) {
          AppDialog.message(
            context,
            'La campaña de la notificación ya no está disponible.',
          );
          return;
        }
        await Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => CampaignDetailPage(
              campaign: selectedCampaign,
              role: AppRoles.recolector,
              userId: widget.user.id,
            ),
          ),
        );
      } catch (error) {
        if (!mounted) return;
        AppDialog.message(
          context,
          'No se pudo abrir la campaña de la notificación: '
          '${error.toString().replaceFirst('Failure: ', '')}',
        );
      }
      return;
    }
    if (donationId == null || donationId.isEmpty) return;
    if (!mounted || !navigationContext.mounted) return;
    final page = _isAdmin
        ? AdminDonationDetailPage(donationId: donationId)
        : _isCollector
        ? CollectorDonationDetailPage(donationId: donationId)
        : DonorDonationDetailPage(donationId: donationId);
    final pageWithBloc = _isAdmin
        ? BlocProvider.value(
            value: navigationContext.read<AdminDonationsBloc>(),
            child: page,
          )
        : _isCollector
        ? BlocProvider.value(
            value: navigationContext.read<CollectorDonationsBloc>(),
            child: page,
          )
        : BlocProvider.value(
            value: navigationContext.read<DonorDonationsBloc>(),
            child: page,
          );
    await Navigator.of(
      navigationContext,
    ).push<void>(MaterialPageRoute(builder: (_) => pageWithBloc));
  }

  // Para agregar más secciones: suma un _NavItem y su página en el mismo orden.
  List<_NavItem> get _items => [
    if (_isDonor)
      const _NavItem(
        icon: Icons.campaign_outlined,
        selectedIcon: Icons.campaign,
        label: 'Campañas',
        subtitle: 'Descubre campañas activas y realiza aportes',
      ),
    if (_isDonor)
      const _NavItem(
        icon: Icons.volunteer_activism_outlined,
        selectedIcon: Icons.volunteer_activism,
        label: 'Mis donaciones',
        subtitle: 'Consulta el estado de tus aportes',
      ),
    if (_isCollector)
      const _NavItem(
        icon: Icons.campaign_outlined,
        selectedIcon: Icons.campaign,
        label: 'Campañas y donaciones',
        subtitle: 'Consulta campañas y gestiona tus donaciones asignadas',
      ),
    if (_isCollector)
      const _NavItem(
        icon: Icons.history,
        selectedIcon: Icons.history,
        label: 'Historial',
        subtitle: 'Campañas y bienes registrados',
      ),
    if (_isAdmin)
      const _NavItem(
        icon: Icons.manage_accounts_outlined,
        selectedIcon: Icons.manage_accounts,
        label: 'Gestión',
        subtitle: 'Administra usuarios y campañas',
      ),
    if (_isAdmin)
      const _NavItem(
        icon: Icons.bar_chart_outlined,
        selectedIcon: Icons.bar_chart,
        label: 'Estadísticas',
        subtitle: 'Resumen general y estadísticas por campaña',
      ),
    const _NavItem(
      icon: Icons.forum_outlined,
      selectedIcon: Icons.forum,
      label: 'Chats',
      subtitle: 'Conversaciones autorizadas de Donaty-EC',
    ),
    const _NavItem(
      icon: Icons.qr_code_scanner,
      selectedIcon: Icons.qr_code_scanner,
      label: 'Escanear',
      subtitle: 'Consulta donaciones mediante su código QR',
    ),
    const _NavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: 'Ajustes',
      subtitle: 'Perfil, seguridad y preferencias de cuenta',
    ),
  ];

  List<Widget> get _pages => [
    if (_isDonor) CampaignsPage(role: widget.user.role, userId: widget.user.id),
    if (_isDonor) const DonorDonationsPage(),
    if (_isCollector)
      _CollectorCampaignsAndDonationsPage(collectorId: widget.user.id),
    if (_isCollector) const CampaignHistoryPage(administrator: false),
    if (_isAdmin) const _AdminManagementPage(),
    if (_isAdmin) const AdminStatisticsPage(),
    ChatsPage(user: widget.user),
    QrEntryPage(role: widget.user.role),
    SettingsMenuPage(user: widget.user),
  ];

  Future<void> _selectSection(String label) async {
    final targetLabel =
        _isCollector &&
            (label == 'Donaciones asignadas' || label == 'Donaciones')
        ? 'Campañas y donaciones'
        : label;
    final index = _items.indexWhere((item) => item.label == targetLabel);
    if (index >= 0 && mounted) setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final items = _items;

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              sl<ProfileBloc>()
                ..add(ProfileLoadRequested(role: widget.user.role)),
        ),
        if (_isDonor || _isCollector)
          BlocProvider(
            create: (_) => sl<CampaignsBloc>()
              ..add(
                CampaignsRequested(
                  includeCollectorHistory: _isCollector,
                  includeDonorHistory: _isDonor,
                ),
              ),
          ),
        if (_isDonor)
          BlocProvider(
            create: (_) =>
                sl<DonorDonationsBloc>()..add(const DonorDonationsRequested()),
          ),
        if (_isCollector)
          BlocProvider(
            create: (_) =>
                sl<CollectorDonationsBloc>()
                  ..add(const CollectorDonationsRequested()),
          ),
        if (_isAdmin)
          BlocProvider(
            create: (_) => sl<UsersBloc>()..add(const UsersRequested()),
          ),
        if (_isAdmin)
          BlocProvider(
            create: (_) =>
                sl<CampaignAdminBloc>()..add(const CampaignAdminRequested()),
          ),
        if (_isAdmin)
          BlocProvider(
            create: (_) =>
                sl<AdminDonationsBloc>()..add(const AdminDonationsRequested()),
          ),
      ],
      child: Builder(
        builder: (navigationContext) {
          _navigationContext = navigationContext;
          return Scaffold(
            appBar: DonatyAppBar(
              title: items[_index].label,
              subtitle: items[_index].subtitle,
              actions: [
                if (_isCollector)
                  IconButton(
                    tooltip: 'Registrar ubicación GPS',
                    onPressed: _openCollectorLocation,
                    icon: const Icon(Icons.gps_fixed),
                  ),
                NotificationBell(
                  user: widget.user,
                  onOpenNotification: _openNotification,
                ),
              ],
            ),
            body: IndexedStack(index: _index, children: _pages),
            bottomNavigationBar: keyboardOpen
                ? null
                : _BottomBar(
                    items: items,
                    currentIndex: _index,
                    onTap: (i) => _selectSection(items[i].label),
                  ),
          );
        },
      ),
    );
  }
}

enum _ManagementSection { users, campaigns, history }

class _AdminManagementPage extends StatefulWidget {
  const _AdminManagementPage();

  @override
  State<_AdminManagementPage> createState() => _AdminManagementPageState();
}

class _AdminManagementPageState extends State<_AdminManagementPage> {
  _ManagementSection _section = _ManagementSection.users;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<_ManagementSection>(
              segments: const [
                ButtonSegment(
                  value: _ManagementSection.users,
                  icon: Icon(Icons.people_outline),
                  label: Text('Usuarios'),
                ),
                ButtonSegment(
                  value: _ManagementSection.campaigns,
                  icon: Icon(Icons.campaign_outlined),
                  label: Text('Campañas'),
                ),
                ButtonSegment(
                  value: _ManagementSection.history,
                  icon: Icon(Icons.history),
                  label: Text('Historial'),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (selection) {
                final selected = selection.first;
                setState(() => _section = selected);
                switch (selected) {
                  case _ManagementSection.users:
                    context.read<UsersBloc>().add(const UsersRequested());
                    break;
                  case _ManagementSection.campaigns:
                    context.read<CampaignAdminBloc>().add(
                      const CampaignAdminRequested(),
                    );
                    break;
                  case _ManagementSection.history:
                    break;
                }
              },
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _section.index,
            children: [
              const UsersPage(),
              const AdminCampaignsPage(),
              const AdminHistoryPage(),
            ],
          ),
        ),
      ],
    );
  }
}

class _CollectorCampaignsAndDonationsPage extends StatefulWidget {
  final String collectorId;

  const _CollectorCampaignsAndDonationsPage({required this.collectorId});

  @override
  State<_CollectorCampaignsAndDonationsPage> createState() =>
      _CollectorCampaignsAndDonationsPageState();
}

class _CollectorCampaignsAndDonationsPageState
    extends State<_CollectorCampaignsAndDonationsPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: SegmentedButton<int>(
          segments: const [
            ButtonSegment(
              value: 0,
              icon: Icon(Icons.campaign_outlined),
              label: Text('Campañas'),
            ),
            ButtonSegment(
              value: 1,
              icon: Icon(Icons.inventory_2_outlined),
              label: Text('Donaciones'),
            ),
          ],
          selected: {_tab},
          onSelectionChanged: (selection) =>
              setState(() => _tab = selection.first),
        ),
      ),
      Expanded(
        child: IndexedStack(
          index: _tab,
          children: [
            CollectorAssignedCampaignsPage(collectorId: widget.collectorId),
            CollectorDonationsPage(),
          ],
        ),
      ),
    ],
  );
}

class AdminDonationsHistoryPage extends StatefulWidget {
  const AdminDonationsHistoryPage({super.key});

  @override
  State<AdminDonationsHistoryPage> createState() =>
      _AdminDonationsHistoryPageState();
}

class _AdminDonationsHistoryPageState extends State<AdminDonationsHistoryPage> {
  String? _collectorId;
  String? _campaignId;

  Future<void> _refresh() {
    final completer = Completer<void>();
    context.read<AdminDonationsBloc>().add(
      AdminDonationsRequested(silent: true, completer: completer),
    );
    return completer.future;
  }

  Future<void> _openDonation(AdminDonation donation) async {
    final bloc = context.read<AdminDonationsBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: AdminDonationDetailPage(donationId: donation.id),
        ),
      ),
    );
    if (mounted) await _refresh();
  }

  String _status(AdminDonation donation) => switch (donation.status) {
    DonationStatus.returned => 'Devuelta',
    DonationStatus.delivered => 'Donada',
    _ => donation.status.label,
  };

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<AdminDonationsBloc, AdminDonationsState>(
    builder: (context, state) {
      if (state is AdminDonationsInitial || state is AdminDonationsLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state is AdminDonationsFailure) {
        return Center(
          child: TextButton.icon(
            onPressed: () => context.read<AdminDonationsBloc>().add(
              const AdminDonationsRequested(),
            ),
            icon: const Icon(Icons.refresh),
            label: Text(state.message),
          ),
        );
      }
      if (state is! AdminDonationsLoaded) {
        return const SizedBox.shrink();
      }
      final donations = state.items;
      final collectors = <String, String>{
        for (final item in donations)
          if (item.recolectorId.isNotEmpty)
            item.recolectorId: item.recolectorNombre.isEmpty
                ? 'Recolector sin nombre'
                : item.recolectorNombre,
      };
      final campaigns = <String, String>{
        for (final item in donations)
          if (item.campanaId.isNotEmpty)
            item.campanaId: item.campanaNombre.isEmpty
                ? 'Campaña'
                : item.campanaNombre,
      };
      final selectedCollector = collectors.containsKey(_collectorId)
          ? _collectorId
          : null;
      final selectedCampaign = campaigns.containsKey(_campaignId)
          ? _campaignId
          : null;
      final filtered = donations.where((item) {
        return (selectedCollector == null ||
                item.recolectorId == selectedCollector) &&
            (selectedCampaign == null || item.campanaId == selectedCampaign);
      }).toList();

      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedCollector,
                      decoration: const InputDecoration(
                        labelText: 'Recolector',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Todos los recolectores'),
                        ),
                        ...collectors.entries.map(
                          (entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _collectorId = value),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCampaign,
                      decoration: const InputDecoration(
                        labelText: 'Campaña',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Todas las campañas'),
                        ),
                        ...campaigns.entries.map(
                          (entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        ),
                      ],
                      onChanged: (value) => setState(() => _campaignId = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (filtered.isEmpty)
              const Card(
                color: Colors.white,
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No hay donaciones para estos filtros.'),
                ),
              )
            else
              Card(
                color: Colors.white,
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    border: TableBorder(
                      horizontalInside: BorderSide(
                        color: Theme.of(context).dividerColor,
                      ),
                      verticalInside: BorderSide(
                        color: Theme.of(context).dividerColor,
                      ),
                    ),
                    columns: const [
                      DataColumn(label: Text('Donante')),
                      DataColumn(label: Text('Campaña')),
                      DataColumn(label: Text('Recolector')),
                      DataColumn(label: Text('Fecha')),
                      DataColumn(label: Text('Estado')),
                    ],
                    rows: filtered
                        .map(
                          (donation) => DataRow(
                            cells: [
                              DataCell(
                                TextButton(
                                  onPressed: () => _openDonation(donation),
                                  child: Text(
                                    donation.donanteNombre.isEmpty
                                        ? 'Sin nombre'
                                        : donation.donanteNombre,
                                  ),
                                ),
                              ),
                              DataCell(Text(donation.campanaNombre)),
                              DataCell(
                                Text(
                                  donation.recolectorNombre.isEmpty
                                      ? 'No asignado'
                                      : donation.recolectorNombre,
                                ),
                              ),
                              DataCell(
                                Text(
                                  donation.createdAt == null
                                      ? 'No registrada'
                                      : formatDonationDate(
                                          donation.createdAt!.toLocal(),
                                        ),
                                ),
                              ),
                              DataCell(Text(_status(donation))),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _BottomBar extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Material(
      elevation: 8,
      color: scheme.surface,
      surfaceTintColor: scheme.surfaceTint,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          i == currentIndex
                              ? items[i].selectedIcon
                              : items[i].icon,
                          color: i == currentIndex
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[i].label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: items[i].label.length > 14 ? 10 : 12,
                            fontWeight: i == currentIndex
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: i == currentIndex
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
