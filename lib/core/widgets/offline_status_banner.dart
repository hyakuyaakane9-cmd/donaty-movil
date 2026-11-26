import 'package:flutter/material.dart';
import 'package:donaty_movil/core/network/dio_client.dart';

class OfflineStatusBanner extends StatelessWidget {
  final DioClient client;
  final Widget child;

  const OfflineStatusBanner({
    super.key,
    required this.client,
    required this.child,
  });

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<OfflineSyncState>(
        valueListenable: client.offlineState,
        builder: (context, state, _) => Column(
          children: [
            if (state.showIndicator)
              Material(
                color: state.error.isNotEmpty
                    ? const Color(0xFFFFE5E5)
                    : state.connected
                    ? const Color(0xFFFFF3CD)
                    : const Color(0xFFE7EBF0),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          state.syncing
                              ? Icons.sync
                              : state.error.isNotEmpty
                              ? Icons.sync_problem
                              : state.connected
                              ? Icons.cloud_upload_outlined
                              : Icons.cloud_off_outlined,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _message(state),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        if (state.connected &&
                            !state.syncing &&
                            state.pendingOperations > 0)
                          TextButton(
                            onPressed: client.syncPendingOperations,
                            child: const Text('Reintentar'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            Expanded(child: child),
          ],
        ),
      );

  String _message(OfflineSyncState state) {
    if (state.syncing) {
      return 'Sincronizando cambios guardados (${state.pendingOperations})…';
    }
    if (!state.connected) {
      return state.pendingOperations > 0
          ? 'Sin conexión · ${state.pendingOperations} cambios pendientes'
          : 'Sin conexión · se mostrarán los datos guardados disponibles';
    }
    if (state.error.isNotEmpty) {
      return '${state.error} · ${state.pendingOperations} pendientes';
    }
    return 'Cambios pendientes: ${state.pendingOperations}';
  }
}
