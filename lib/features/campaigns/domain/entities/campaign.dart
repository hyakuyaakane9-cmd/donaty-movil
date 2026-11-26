import 'package:equatable/equatable.dart';

enum CampaignStatus { active, upcoming, finished }

String formatCampaignDate(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day/$month/${d.year}';
}

String formatCampaignTime(String value) {
  final time = value.trim();
  final twentyFourHour = RegExp(
    r'^(\d{1,2}):(\d{2})(?::\d{2})?$',
  ).firstMatch(time);
  if (twentyFourHour != null) {
    final hour = int.parse(twentyFourHour.group(1)!);
    final minute = int.parse(twentyFourHour.group(2)!);
    if (hour < 24 && minute < 60) {
      return '${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')}';
    }
  }

  final twelveHour = RegExp(
    r'^(\d{1,2}):(\d{2})(?::\d{2})?\s*(AM|PM)$',
    caseSensitive: false,
  ).firstMatch(time);
  if (twelveHour != null) {
    final hour = int.parse(twelveHour.group(1)!);
    final minute = int.parse(twelveHour.group(2)!);
    if (hour >= 1 && hour <= 12 && minute < 60) {
      final suffix = twelveHour.group(3)!.toUpperCase();
      final hour24 = (hour % 12) + (suffix == 'PM' ? 12 : 0);
      return '${hour24.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')}';
    }
  }
  return time;
}

String? campaignDailyScheduleLabel({
  required String start,
  required String end,
}) {
  final startTime = start.trim().isEmpty ? '' : formatCampaignTime(start);
  final endTime = end.trim().isEmpty ? '' : formatCampaignTime(end);
  if (startTime.isEmpty && endTime.isEmpty) return null;
  if (startTime.isEmpty) {
    return 'Todos los días, hasta $endTime (hora de Ecuador)';
  }
  if (endTime.isEmpty) {
    return 'Todos los días, desde $startTime (hora de Ecuador)';
  }
  return 'Todos los días, de $startTime a $endTime (hora de Ecuador)';
}

DateTime? parseCampaignCalendarDate(dynamic value) {
  if (value is! String || value.trim().isEmpty) return null;
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})(?:$|T| )',
  ).firstMatch(value.trim());
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

String formatCampaignAttentionDays(List<int> days) {
  const labels = {
    1: 'Lunes',
    2: 'Martes',
    3: 'Miércoles',
    4: 'Jueves',
    5: 'Viernes',
    6: 'Sábado',
    7: 'Domingo',
  };
  final sortedDays = days.where(labels.containsKey).toSet().toList()..sort();
  return sortedDays.map((day) => labels[day]!).join(', ');
}

class Campaign extends Equatable {
  final String id;
  final String titulo;
  final String descripcion;
  final String imagenUrl;
  final String categoria;
  final List<String> categoriasPermitidas;
  final List<String> categoriasPermitidasNombres;
  final String ubicacion;
  final String horaInicio;
  final String horaFin;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final String periodoAcademico;
  final List<int> diasAtencion;
  final DateTime? createdAt;
  final num? meta;
  final num? recaudado;
  final int? numeroRecolectores;
  final int totalPuntosRecoleccion;
  final int? donacionesRegistradas;
  final int? donacionesAsignadas;

  /// Marca explícita recibida del servidor (true/false), si existe.
  final bool? activaFlag;

  /// Texto de estado recibido (ej.: "activa", "finalizada"), si existe.
  final String estadoTexto;
  final bool puedeEntregar;
  final bool cerrada;

  const Campaign({
    required this.id,
    required this.titulo,
    required this.descripcion,
    this.imagenUrl = '',
    this.categoria = '',
    this.categoriasPermitidas = const [],
    this.categoriasPermitidasNombres = const [],
    this.ubicacion = '',
    this.horaInicio = '',
    this.horaFin = '',
    this.fechaInicio,
    this.fechaFin,
    this.periodoAcademico = '',
    this.diasAtencion = const [],
    this.createdAt,
    this.meta,
    this.recaudado,
    this.numeroRecolectores,
    this.totalPuntosRecoleccion = 0,
    this.donacionesRegistradas,
    this.donacionesAsignadas,
    this.activaFlag,
    this.estadoTexto = '',
    this.puedeEntregar = false,
    this.cerrada = false,
  });

  bool get isInactive {
    final text = estadoTexto.toLowerCase().replaceAll('ó', 'o');
    if (text.contains('inactiv')) return true;
    if (isFinalized) return false;
    if (text == 'activa' ||
        text == 'activo' ||
        text == 'en curso' ||
        text == 'publicada' ||
        text == 'publicado') {
      return false;
    }
    return activaFlag == false && !_hasEnded;
  }

  bool get isFinalized {
    final text = estadoTexto.toLowerCase().replaceAll('ó', 'o');
    return cerrada ||
        text.contains('final') ||
        text.contains('cerr') ||
        text.contains('conclu') ||
        (_hasEnded && !text.contains('inactiv'));
  }

  bool get canAcceptDonations =>
      !cerrada &&
      status == CampaignStatus.active &&
      !isInactive &&
      !isFinalized;

  bool get isWithinAttentionSchedule =>
      isWithinAttentionScheduleAt(DateTime.now());

  bool isWithinAttentionScheduleAt(DateTime now) {
    final start = _minutesSinceMidnight(horaInicio);
    final end = _minutesSinceMidnight(horaFin);
    final hasStart = horaInicio.trim().isNotEmpty;
    final hasEnd = horaFin.trim().isNotEmpty;
    if ((hasStart && start == null) || (hasEnd && end == null)) return false;
    if (!hasStart && !hasEnd && diasAtencion.isEmpty) return true;

    final today = now.weekday;
    final yesterday = today == DateTime.monday ? DateTime.sunday : today - 1;
    final todayIsOpen = diasAtencion.isEmpty || diasAtencion.contains(today);
    final yesterdayIsOpen =
        diasAtencion.isEmpty || diasAtencion.contains(yesterday);
    final currentMinutes = now.hour * 60 + now.minute;

    if (start != null && end != null && start > end) {
      return (todayIsOpen && currentMinutes >= start) ||
          (yesterdayIsOpen && currentMinutes < end);
    }

    if (!todayIsOpen) return false;
    if (start != null && end != null && start == end) return true;
    return (start == null || currentMinutes >= start) &&
        (end == null || currentMinutes < end);
  }

  bool canAcceptDonationsAt(DateTime now) =>
      canAcceptDonations && isWithinAttentionScheduleAt(now);

  bool isVisibleToDonor(Set<String> donatedCampaignIds) =>
      (!isInactive && !isFinalized) || donatedCampaignIds.contains(id);

  bool get _hasEnded {
    final end = fechaFin;
    if (end == null) return false;
    final endOfDay = DateTime(end.year, end.month, end.day, 23, 59, 59);
    return DateTime.now().isAfter(endOfDay);
  }

  CampaignStatus get status {
    final text = estadoTexto.toLowerCase();
    if (isInactive || isFinalized) return CampaignStatus.finished;
    if (text.contains('próx') ||
        text.contains('prox') ||
        text.contains('pendiente')) {
      return CampaignStatus.upcoming;
    }
    final now = DateTime.now();
    final end = fechaFin;
    if (end != null) {
      final endOfDay = DateTime(end.year, end.month, end.day, 23, 59, 59);
      if (now.isAfter(endOfDay)) return CampaignStatus.finished;
    }
    final start = fechaInicio;
    if (start != null && now.isBefore(start)) return CampaignStatus.upcoming;
    return CampaignStatus.active;
  }

  int? _minutesSinceMidnight(String value) {
    if (value.trim().isEmpty) return null;
    final time = formatCampaignTime(value);
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(time);
    if (match == null) return null;
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59) return null;
    return hour * 60 + minute;
  }

  double? get progress {
    final goal = meta;
    final done = recaudado;
    if (goal == null || done == null || goal <= 0) return null;
    return (done / goal).clamp(0.0, 1.0).toDouble();
  }

  String? get dateRangeLabel {
    final start = fechaInicio;
    final end = fechaFin;
    if (start != null && end != null) {
      return 'Del ${formatCampaignDate(start)} al ${formatCampaignDate(end)}';
    }
    if (end != null) return 'Hasta el ${formatCampaignDate(end)}';
    if (start != null) return 'Desde el ${formatCampaignDate(start)}';
    return null;
  }

  String? get dailyScheduleLabel =>
      campaignDailyScheduleLabel(start: horaInicio, end: horaFin);

  @override
  List<Object?> get props => [
    id,
    titulo,
    descripcion,
    imagenUrl,
    categoria,
    categoriasPermitidas,
    categoriasPermitidasNombres,
    ubicacion,
    horaInicio,
    horaFin,
    fechaInicio,
    fechaFin,
    periodoAcademico,
    diasAtencion,
    createdAt,
    meta,
    recaudado,
    numeroRecolectores,
    totalPuntosRecoleccion,
    donacionesRegistradas,
    donacionesAsignadas,
    activaFlag,
    estadoTexto,
    puedeEntregar,
    cerrada,
  ];
}
