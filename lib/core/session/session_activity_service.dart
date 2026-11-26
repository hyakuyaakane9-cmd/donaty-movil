import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:donaty_movil/core/navigation/app_navigator.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';

class SessionActivityService with WidgetsBindingObserver {
  static const idleLimit = Duration(minutes: 30);

  final TokenStorage _tokenStorage;
  Timer? _timer;
  DateTime? _lastActivity;
  String? _role;
  bool _started = false;
  bool _endingSession = false;

  SessionActivityService(this._tokenStorage);

  Future<void> start() async {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    await _restoreTimer();
  }

  Future<void> sessionStarted() async {
    final role = await _tokenStorage.readRole();
    if (role == null || role.isEmpty) return;
    _role = role;
    _lastActivity = DateTime.now();
    await _tokenStorage.saveLastActivity(_lastActivity!, role: role);
    _schedule();
  }

  void sessionEnded() {
    _timer?.cancel();
    _timer = null;
    _lastActivity = null;
    _role = null;
  }

  Future<void> recordUserInteraction() async {
    final role = await _tokenStorage.readRole();
    final token = await _tokenStorage.read();
    if (role == null || role.isEmpty || token == null || token.isEmpty) {
      sessionEnded();
      return;
    }
    _role = role;
    _lastActivity = DateTime.now();
    await _tokenStorage.saveLastActivity(_lastActivity!, role: role);
    _schedule();
  }

  Future<void> _restoreTimer() async {
    final role = await _tokenStorage.readRole();
    final token = await _tokenStorage.read();
    if (role == null || role.isEmpty || token == null || token.isEmpty) {
      sessionEnded();
      return;
    }
    _role = role;
    _lastActivity = await _tokenStorage.readLastActivity(role: role);
    if (_lastActivity == null) {
      _lastActivity = DateTime.now();
      await _tokenStorage.saveLastActivity(_lastActivity!, role: role);
    }
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final lastActivity = _lastActivity;
    if (lastActivity == null) return;
    final remaining = idleLimit - DateTime.now().difference(lastActivity);
    if (remaining <= Duration.zero) {
      unawaited(_expireIfInactive());
      return;
    }
    _timer = Timer(remaining, _expireIfInactive);
  }

  Future<void> _expireIfInactive() async {
    if (_endingSession) return;
    final role = _role;
    if (role == null) return;
    final storedActivity = await _tokenStorage.readLastActivity(role: role);
    if (storedActivity != null) _lastActivity = storedActivity;
    final lastActivity = _lastActivity;
    if (lastActivity == null ||
        DateTime.now().difference(lastActivity) < idleLimit) {
      _schedule();
      return;
    }

    _endingSession = true;
    try {
      await _tokenStorage.clear(role: role);
      sessionEnded();
      goToLogin(message: 'La sesión terminó por 30 minutos de inactividad.');
    } finally {
      _endingSession = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      final lastActivity = _lastActivity;
      final role = _role;
      if (lastActivity != null && role != null) {
        unawaited(_tokenStorage.saveLastActivity(lastActivity, role: role));
      }
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_restoreTimer());
    }
  }

  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

class SessionActivityHost extends StatelessWidget {
  final SessionActivityService activityService;
  final Widget child;

  const SessionActivityHost({
    super.key,
    required this.activityService,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => unawaited(activityService.recordUserInteraction()),
    onPointerSignal: (_) => unawaited(activityService.recordUserInteraction()),
    child: Focus(
      onKeyEvent: (_, _) {
        unawaited(activityService.recordUserInteraction());
        return KeyEventResult.ignored;
      },
      child: child,
    ),
  );
}
