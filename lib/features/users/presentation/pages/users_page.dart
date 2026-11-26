import 'dart:async';

// PANTALLA: Administración de usuarios.
// FUNCIÓN: Buscar, filtrar y abrir el detalle de usuarios.

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/constants/app_roles.dart';
import 'package:donaty_movil/core/widgets/app_dialog.dart';
import 'package:donaty_movil/features/users/domain/entities/managed_user.dart';
import 'package:donaty_movil/features/users/presentation/bloc/users_bloc.dart';
import 'package:donaty_movil/features/users/presentation/pages/user_detail_page.dart';
import 'package:donaty_movil/features/users/presentation/widgets/user_widgets.dart';

enum _UserFilter { all, donors, collectors, pending, inactive }

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  final _searchController = TextEditingController();
  _UserFilter _filter = _UserFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    final completer = Completer<void>();
    context.read<UsersBloc>().add(
      UsersRequested(silent: true, completer: completer),
    );
    return completer.future;
  }

  void _retry() {
    context.read<UsersBloc>().add(const UsersRequested());
  }

  void _openDetail(ManagedUser user) {
    // La pantalla de detalle usa el mismo bloc para ver los cambios al instante.
    final bloc = context.read<UsersBloc>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: bloc,
          child: UserDetailPage(userId: user.id),
        ),
      ),
    );
  }

  bool _matches(ManagedUser u, _UserFilter f) {
    switch (f) {
      case _UserFilter.all:
        return true;
      case _UserFilter.donors:
        return u.role == AppRoles.donante;
      case _UserFilter.collectors:
        return u.isCollector;
      case _UserFilter.pending:
        return u.isPendingCollector;
      case _UserFilter.inactive:
        return !u.activo;
    }
  }

  List<ManagedUser> _apply(List<ManagedUser> all) {
    final q = _query.trim().toLowerCase();
    return all.where((u) {
      if (!_matches(u, _filter)) return false;
      if (q.isEmpty) return true;
      return u.fullName.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
    }).toList();
  }

  Widget _chip(String label, _UserFilter value, List<ManagedUser> all) {
    final selected = _filter == value;
    final count = all.where((u) => _matches(u, value)).length;
    final isPending = value == _UserFilter.pending;

    // Colores basados en el diseño del HTML (Primary: #001026, Secondary/Accent: #FE932C, Surface: #E7EEFF)
    final backgroundColor = selected
        ? const Color(0xFF2B3440)
        : isPending && count > 0
        ? const Color(0xFF9AA6B2).withOpacity(0.18)
        : const Color(0xFFF2F4F7);

    final textColor = selected
        ? Colors.white
        : isPending && count > 0
        ? const Color(0xFF566575)
        : const Color(0xFF566575);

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
              color: backgroundColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? const Color(0xFF2B3440)
                    : isPending && count > 0
                    ? const Color(0xFF9AA6B2)
                    : const Color(0xFF9AA6B2),
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isPending) ...[
                  const Icon(
                    Icons.pending_actions,
                    size: 14,
                    color: Color(0xFF566575),
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  '$label ($count)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFD1D7DE), // Color de fondo general suave
      child: BlocConsumer<UsersBloc, UsersState>(
        listener: (context, state) {
          // Solo la pantalla que está al frente muestra el aviso.
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is UsersRefreshFailure) {
            AppDialog.info(
              context,
              state.message,
              title: 'No se pudo actualizar',
            );
          }
        },
        builder: (context, state) {
          if (state is UsersFailure) {
            return _ErrorView(message: state.message, onRetry: _retry);
          }
          if (state is! UsersLoaded) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF2B3440)),
            );
          }

          final all = state.users;
          final visible = _apply(all);

          return RefreshIndicator(
            onRefresh: _refresh,
            color: const Color(0xFF2B3440),
            backgroundColor: const Color(0xFFF2F4F7),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                // Barra de Búsqueda Moderna con Bordes Redondeados y Tonos Suaves
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre o correo',
                    hintStyle: const TextStyle(
                      color: Color(0xFF566575),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF566575),
                      size: 20,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(
                              Icons.close,
                              size: 18,
                              color: Color(0xFF566575),
                            ),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          ),
                    filled: true,
                    fillColor: const Color(0xFFF2F4F7),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 16,
                    ),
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
                const SizedBox(height: 14),

                // Filtros Deslizables (Chips)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _chip('Todos', _UserFilter.all, all),
                      _chip('Pendientes', _UserFilter.pending, all),
                      _chip('Donantes', _UserFilter.donors, all),
                      _chip('Recolectores', _UserFilter.collectors, all),
                      _chip('Inactivos', _UserFilter.inactive, all),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Contador de resultados e indicador de restablecer
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Mostrando ${visible.length} usuario${visible.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF566575),
                        ),
                      ),
                      if (_query.isNotEmpty || _filter != _UserFilter.all)
                        InkWell(
                          onTap: () {
                            setState(() {
                              _query = '';
                              _searchController.clear();
                              _filter = _UserFilter.all;
                            });
                          },
                          child: const Text(
                            'Restablecer filtros',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF566575),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Lista de Usuarios o Estado Vacío
                if (visible.isEmpty)
                  _EmptyView(hasUsers: all.isNotEmpty)
                else
                  ...visible.map(
                    (user) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: UserCard(
                        user: user,
                        onTap: () => _openDetail(user),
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
  final bool hasUsers;

  const _EmptyView({required this.hasUsers});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      margin: const EdgeInsets.only(top: 12),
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
              Icons.person_search,
              size: 32,
              color: Color(0xFF2B3440),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasUsers
                ? 'No hay usuarios con ese filtro o búsqueda'
                : 'Aún no hay usuarios registrados',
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
                'No se pudo cargar la lista de usuarios',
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
