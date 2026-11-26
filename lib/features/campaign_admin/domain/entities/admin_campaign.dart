import 'package:equatable/equatable.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';

String formatAdminDate(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day/$month/${d.year}';
}

class AdminCampaign extends Equatable {
  final String id;
  final String nombre;
  final String descripcion;
  final String imagenUrl;
  final String ubicacion;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final String periodoAcademico;
  final List<int> diasAtencion;
  final String horaInicio;
  final String horaFin;
  final String estado;
  final bool activa;
  final int numeroRecolectores;
  final List<String> categoriasPermitidas;
  final int totalDonaciones;
  final int totalPuntos;
  final List<CampaignCollectionPoint> puntosRecoleccion;
  final num? meta;
  final num? recaudado;
  final int? metaDonaciones;
  final DateTime? createdAt;
  final bool deliveryRegistered;
  final bool cerrada;
  final bool puedeEntregar;

  const AdminCampaign({
    required this.id,
    required this.nombre,
    this.descripcion = '',
    this.imagenUrl = '',
    this.ubicacion = '',
    this.fechaInicio,
    this.fechaFin,
    this.periodoAcademico = '',
    this.diasAtencion = const [],
    this.horaInicio = '',
    this.horaFin = '',
    this.estado = '',
    this.activa = true,
    this.numeroRecolectores = 0,
    this.categoriasPermitidas = const [],
    this.totalDonaciones = 0,
    this.totalPuntos = 0,
    this.puntosRecoleccion = const [],
    this.meta,
    this.recaudado,
    this.metaDonaciones,
    this.createdAt,
    this.deliveryRegistered = false,
    this.cerrada = false,
    this.puedeEntregar = false,
  });

  bool get hasDonations => totalDonaciones > 0;
  bool get isFinalized {
    final normalizedStatus = estado
        .trim()
        .toLowerCase()
        .replaceAll('ó', 'o')
        .replaceAll('á', 'a');
    return const [
      'final',
      'cerrad',
      'conclu',
      'terminad',
      'completed',
      'complete',
      'finished',
      'ended',
    ].any(normalizedStatus.contains);
  }

  bool get isClosed => cerrada || isFinalized;

  double? get progress {
    final goal = meta;
    final collected = recaudado;
    if (goal == null || collected == null || goal <= 0) return null;
    return (collected / goal).clamp(0.0, 1.0).toDouble();
  }

  String? get dateRangeLabel {
    final start = fechaInicio;
    final end = fechaFin;
    if (start != null && end != null) {
      return 'Del ${formatAdminDate(start)} al ${formatAdminDate(end)}';
    }
    if (end != null) return 'Hasta el ${formatAdminDate(end)}';
    if (start != null) return 'Desde el ${formatAdminDate(start)}';
    return null;
  }

  String? get dailyScheduleLabel =>
      campaignDailyScheduleLabel(start: horaInicio, end: horaFin);

  AdminCampaign copyWith({
    int? totalDonaciones,
    int? totalPuntos,
    List<CampaignCollectionPoint>? puntosRecoleccion,
    bool? deliveryRegistered,
    bool? cerrada,
  }) {
    return AdminCampaign(
      id: id,
      nombre: nombre,
      descripcion: descripcion,
      imagenUrl: imagenUrl,
      ubicacion: ubicacion,
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
      periodoAcademico: periodoAcademico,
      diasAtencion: diasAtencion,
      horaInicio: horaInicio,
      horaFin: horaFin,
      estado: estado,
      activa: activa,
      numeroRecolectores: numeroRecolectores,
      categoriasPermitidas: categoriasPermitidas,
      totalDonaciones: totalDonaciones ?? this.totalDonaciones,
      totalPuntos: totalPuntos ?? this.totalPuntos,
      puntosRecoleccion: puntosRecoleccion ?? this.puntosRecoleccion,
      meta: meta,
      recaudado: recaudado,
      metaDonaciones: metaDonaciones,
      createdAt: createdAt,
      deliveryRegistered: deliveryRegistered ?? this.deliveryRegistered,
      cerrada: cerrada ?? this.cerrada,
      puedeEntregar: puedeEntregar,
    );
  }

  @override
  List<Object?> get props => [
    id,
    nombre,
    descripcion,
    imagenUrl,
    ubicacion,
    fechaInicio,
    fechaFin,
    periodoAcademico,
    diasAtencion,
    horaInicio,
    horaFin,
    estado,
    activa,
    numeroRecolectores,
    categoriasPermitidas,
    totalDonaciones,
    totalPuntos,
    puntosRecoleccion,
    meta,
    recaudado,
    metaDonaciones,
    createdAt,
    deliveryRegistered,
    cerrada,
    puedeEntregar,
  ];
}

class CampaignCollectionPoint extends Equatable {
  final String id;
  final String campaignId;
  final String edificio;
  final String piso;
  final String aula;
  final List<CollectionPointSchedule> horariosAtencion;
  final String nombre;
  final String direccion;
  final String descripcion;
  final String referenciasLugar;
  final int recolectoresAsignados;
  final int recolectoresRequeridos;
  final String estado;
  final double? latitud;
  final double? longitud;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CampaignCollectionPoint({
    required this.id,
    required this.campaignId,
    this.edificio = '',
    this.piso = '',
    this.aula = '',
    this.horariosAtencion = const [],
    this.nombre = '',
    this.direccion = '',
    this.descripcion = '',
    this.referenciasLugar = '',
    this.recolectoresAsignados = 0,
    this.recolectoresRequeridos = 0,
    this.estado = 'activo',
    this.latitud,
    this.longitud,
    this.createdAt,
    this.updatedAt,
  });

  int get capacidad => 3;

  String get label {
    final title = edificio.trim().isNotEmpty ? edificio : nombre;
    return [
      title,
      piso,
      aula,
    ].where((value) => value.trim().isNotEmpty).join(' / ');
  }

  @override
  List<Object?> get props => [
    id,
    campaignId,
    edificio,
    piso,
    aula,
    horariosAtencion,
    nombre,
    direccion,
    descripcion,
    referenciasLugar,
    recolectoresAsignados,
    recolectoresRequeridos,
    estado,
    latitud,
    longitud,
    createdAt,
    updatedAt,
  ];
}

class CampaignCollectorPointRole extends Equatable {
  final String pointId;
  final String collectorId;
  final String role;

  const CampaignCollectorPointRole({
    required this.pointId,
    required this.collectorId,
    required this.role,
  });

  @override
  List<Object?> get props => [pointId, collectorId, role];
}

class CollectionPointSchedule extends Equatable {
  final int dayOfWeek;
  final String startTime;
  final String endTime;

  const CollectionPointSchedule({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  String get dayLabel => switch (dayOfWeek) {
    1 => 'Lunes',
    2 => 'Martes',
    3 => 'Miércoles',
    4 => 'Jueves',
    5 => 'Viernes',
    6 => 'Sábado',
    7 => 'Domingo',
    _ => 'Día sin definir',
  };

  String get displayLabel => '$dayLabel $startTime–$endTime';

  @override
  List<Object?> get props => [dayOfWeek, startTime, endTime];
}

List<CollectionPointSchedule> collectionPointScheduleForCampaign(
  AdminCampaign? campaign,
) {
  if (campaign == null) return const [];
  final days =
      campaign.diasAtencion.where((day) => day >= 1 && day <= 5).toList()
        ..sort();
  return days
      .map(
        (day) => CollectionPointSchedule(
          dayOfWeek: day,
          startTime: campaign.horaInicio,
          endTime: campaign.horaFin,
        ),
      )
      .toList();
}

class CampaignDistributionSummary extends Equatable {
  final int capacidadTotal;
  final int puntosDisponibles;
  final int recolectoresAsignados;
  final int puntosConRecoletores;
  final List<String> recolectoresSinAsignar;
  final String mensaje;

  const CampaignDistributionSummary({
    required this.capacidadTotal,
    required this.puntosDisponibles,
    required this.recolectoresAsignados,
    required this.puntosConRecoletores,
    required this.recolectoresSinAsignar,
    required this.mensaje,
  });

  bool get hayCapacidad => capacidadTotal >= recolectoresAsignados;

  @override
  List<Object?> get props => [
    capacidadTotal,
    puntosDisponibles,
    recolectoresAsignados,
    puntosConRecoletores,
    recolectoresSinAsignar,
    mensaje,
  ];
}

/// Datos del formulario de crear o editar una campaña.
class CampaignInput {
  final String nombre;
  final String descripcion;
  final String? imagePath;
  final String ubicacion;
  final int numeroRecolectores;
  final int? metaDonaciones;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final String periodoAcademico;
  final List<int> diasAtencion;
  final String horaInicio;
  final String horaFin;
  final bool activa;

  const CampaignInput({
    required this.nombre,
    this.descripcion = '',
    this.imagePath,
    this.ubicacion = '',
    this.numeroRecolectores = 0,
    this.metaDonaciones,
    this.fechaInicio,
    this.fechaFin,
    this.periodoAcademico = '',
    this.diasAtencion = const [],
    this.horaInicio = '',
    this.horaFin = '',
    this.activa = false,
  });
}

class CampaignSaveResult {
  final AdminCampaign campaign;
  final String message;

  const CampaignSaveResult({required this.campaign, required this.message});
}

class CampaignDeleteResult {
  final String id;
  final String message;

  const CampaignDeleteResult({required this.id, required this.message});
}

class CampaignDonation extends Equatable {
  final String id;
  final String tipo;
  final String categoria;
  final String descripcion;
  final String imagenUrl;
  final num? monto;
  final String moneda;
  final String estado;
  final bool? campanaActiva;
  final String donanteNombre;
  final String donanteApellido;
  final String donanteEmail;
  final String donanteTelefono;
  final String donanteDireccion;
  final bool donanteExterno;
  final String recolectorNombre;
  final String recolectorTelefono;
  final String motivoDevolucion;
  final int? cantidad;
  final String direccionEntrega;
  final String telefonoContacto;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const CampaignDonation({
    required this.id,
    required this.tipo,
    this.categoria = '',
    this.descripcion = '',
    this.imagenUrl = '',
    this.monto,
    this.moneda = 'usd',
    this.estado = '',
    this.campanaActiva,
    this.donanteNombre = '',
    this.donanteApellido = '',
    this.donanteEmail = '',
    this.donanteTelefono = '',
    this.donanteDireccion = '',
    this.donanteExterno = false,
    this.recolectorNombre = '',
    this.recolectorTelefono = '',
    this.motivoDevolucion = '',
    this.createdAt,
    this.updatedAt,
    this.cantidad,
    this.direccionEntrega = '',
    this.telefonoContacto = '',
  });

  bool get isMoney => tipo == 'dinero';

  String get title {
    if (descripcion.isNotEmpty) return descripcion;
    if (categoria.isNotEmpty) return categoria;
    return isMoney ? 'Donación en dinero' : 'Donación física';
  }

  /// El servidor guarda el monto en centavos.
  String? get amountLabel {
    final value = monto;
    if (!isMoney || value == null) return null;
    final symbol = moneda == 'usd' ? '\$' : '${moneda.toUpperCase()} ';
    return '$symbol${(value / 100).toStringAsFixed(2)}';
  }

  String get estadoLabel {
    if (campanaActiva == false) return 'Finalizada';
    switch (estado) {
      case 'pendiente':
        return 'Pendiente';
      case 'pagado':
        return 'Pagado';
      case 'asignada':
        return 'Asignada';
      case 'entregada':
        return 'Entregada';
      case 'cancelada':
        return 'Cancelada';
      default:
        return estado.isEmpty ? '—' : estado;
    }
  }

  @override
  List<Object?> get props => [
    id,
    tipo,
    categoria,
    descripcion,
    imagenUrl,
    monto,
    moneda,
    estado,
    campanaActiva,
    donanteNombre,
    donanteApellido,
    donanteEmail,
    donanteTelefono,
    donanteDireccion,
    donanteExterno,
    recolectorNombre,
    recolectorTelefono,
    motivoDevolucion,
    cantidad,
    direccionEntrega,
    telefonoContacto,
    createdAt,
    updatedAt,
  ];
}

class CampaignDonationsResult {
  final AdminCampaign campaign;
  final List<CampaignDonation> donations;
  final CampaignDelivery? delivery;
  final List<CampaignPointClassificationSummary> classificationsByPoint;

  const CampaignDonationsResult({
    required this.campaign,
    required this.donations,
    this.delivery,
    this.classificationsByPoint = const [],
  });
}

class CampaignPointClassificationSummary {
  final String pointId;
  final String pointName;
  final List<CampaignCategoryClassificationSummary> categories;

  const CampaignPointClassificationSummary({
    required this.pointId,
    required this.pointName,
    this.categories = const [],
  });

  factory CampaignPointClassificationSummary.fromJson(Map value) {
    final point = value['puntoRecoleccion'];
    final pointMap = point is Map ? point : const {};
    final rawCategories = value['categorias'];
    return CampaignPointClassificationSummary(
      pointId: _classificationId(pointMap['_id'] ?? pointMap['id'] ?? point),
      pointName: _classificationString(
        pointMap['nombre'] ?? pointMap['nombrePunto'],
      ),
      categories: rawCategories is List
          ? rawCategories
                .whereType<Map>()
                .map(CampaignCategoryClassificationSummary.fromJson)
                .toList()
          : const [],
    );
  }
}

class CampaignCategoryClassificationSummary {
  final String id;
  final String category;
  final int quantityTotal;
  final List<CampaignClassifiedDonationDetail> details;

  const CampaignCategoryClassificationSummary({
    this.id = '',
    required this.category,
    required this.quantityTotal,
    this.details = const [],
  });

  factory CampaignCategoryClassificationSummary.fromJson(Map value) {
    final rawClassification =
        value['clasificacion'] ?? value['clasificacionRef'];
    final classification = rawClassification is Map
        ? rawClassification
        : const <dynamic, dynamic>{};
    final rawDetails = value['detalles'];
    return CampaignCategoryClassificationSummary(
      id: _classificationId(
        value['clasificacionId'] ??
            value['clasificacionRef'] ??
            value['id'] ??
            rawClassification,
      ),
      category: _classificationString(
        classification['nombre'] ??
            classification['name'] ??
            value['categoria'] ??
            value['nombre'],
      ),
      quantityTotal: _classificationInt(value['cantidadTotal']),
      details: rawDetails is List
          ? rawDetails
                .whereType<Map>()
                .map(CampaignClassifiedDonationDetail.fromJson)
                .toList()
          : const [],
    );
  }
}

class CampaignClassifiedDonationDetail {
  final String donationId;
  final String donorName;
  final String product;
  final String itemName;
  final int quantity;

  const CampaignClassifiedDonationDetail({
    required this.donationId,
    required this.donorName,
    required this.product,
    required this.itemName,
    required this.quantity,
  });

  factory CampaignClassifiedDonationDetail.fromJson(Map value) {
    final donor = value['donante'];
    final donorMap = donor is Map ? donor : const {};
    return CampaignClassifiedDonationDetail(
      donationId: _classificationId(value['donacionId'] ?? value['donacion']),
      donorName: [
        _classificationString(donorMap['nombre']),
        _classificationString(donorMap['apellido']),
      ].where((part) => part.isNotEmpty).join(' '),
      product: _classificationString(value['producto']),
      itemName: _classificationString(value['nombreBien']),
      quantity: _classificationInt(value['cantidad']),
    );
  }
}

String _classificationString(dynamic value) => value?.toString().trim() ?? '';

String _classificationId(dynamic value) {
  if (value is Map) return _classificationString(value['_id'] ?? value['id']);
  return _classificationString(value);
}

int _classificationInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
