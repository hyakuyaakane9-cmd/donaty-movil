import 'package:equatable/equatable.dart';
import 'package:donaty_movil/features/campaigns/domain/entities/campaign_delivery.dart';
import 'package:donaty_movil/features/donations/domain/entities/classified_product.dart';

enum DonationStatus {
  pending,
  assigned,
  pendingPickup,
  collected,
  classified,
  inDelivery,
  delivered,
  returning,
  returned,
  paid,
  cancelled,
  finished, // Added finalized donation status
  unknown,
}

DonationStatus donationStatusFromString(String raw) {
  final normalized = raw
      .trim()
      .toLowerCase()
      .replaceAll('_', ' ')
      .replaceAll('-', ' ')
      .replaceAll('ó', 'o');
  switch (normalized) {
    case 'pendiente':
      return DonationStatus.pending;
    case 'asignada':
    case 'asignado':
    case 'assigned':
      return DonationStatus.assigned;
    case 'pending pickup':
    case 'pendiente recoleccion':
    case 'pendiente de recoleccion':
      return DonationStatus.pendingPickup;
    case 'recolectada':
    case 'recolectado':
    case 'recogida':
    case 'recogido':
      return DonationStatus.collected;
    case 'clasificada':
    case 'clasificado':
      return DonationStatus.classified;
    case 'en entrega':
      return DonationStatus.inDelivery;
    case 'entregada':
    case 'entregado':
      return DonationStatus.delivered;
    case 'devolucion':
    case 'devolución':
      return DonationStatus.returning;
    case 'devuelta':
      return DonationStatus.returned;
    case 'pagado':
      return DonationStatus.paid;
    case 'cancelada':
      return DonationStatus.cancelled;
    case 'finalizada': // Added mapping for finalized status
      return DonationStatus.finished;
    default:
      return DonationStatus.unknown;
  }
}

extension DonationStatusX on DonationStatus {
  int get chronologyOrder => switch (this) {
    DonationStatus.pending => 0,
    DonationStatus.assigned => 1,
    DonationStatus.pendingPickup => 2,
    DonationStatus.collected => 3,
    DonationStatus.classified => 4,
    DonationStatus.inDelivery => 5,
    DonationStatus.delivered => 6,
    DonationStatus.returning => 7,
    DonationStatus.returned => 8,
    DonationStatus.paid => 9,
    DonationStatus.cancelled => 10,
    DonationStatus.finished => 11,
    DonationStatus.unknown => 99,
  };

  String get label {
    switch (this) {
      case DonationStatus.pending:
        return 'Pendiente';
      case DonationStatus.assigned:
        return 'Asignada';
      case DonationStatus.pendingPickup:
        return 'Pendiente de recolección';
      case DonationStatus.collected:
        return 'Recolectada';
      case DonationStatus.classified:
        return 'Clasificada';
      case DonationStatus.inDelivery:
        return 'En entrega';
      case DonationStatus.delivered:
        return 'Entregada';
      case DonationStatus.returning:
        return 'Devolución solicitada';
      case DonationStatus.returned:
        return 'Devuelta';
      case DonationStatus.paid:
        return 'Pagada';
      case DonationStatus.cancelled:
        return 'Cancelada';
      case DonationStatus.finished: // Added label for finalized status
        return 'Finalizada';
      case DonationStatus.unknown:
        return 'Estado desconocido';
    }
  }
}

String formatDonationDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

class DonationEvidence extends Equatable {
  final String id;
  final String collectorId;
  final String collectorName;
  final String stage;
  final String imageUrl;
  final DateTime? registeredAt;

  const DonationEvidence({
    this.id = '',
    this.collectorId = '',
    this.collectorName = '',
    required this.stage,
    required this.imageUrl,
    this.registeredAt,
  });

  @override
  List<Object?> get props => [
    id,
    collectorId,
    collectorName,
    stage,
    imageUrl,
    registeredAt,
  ];
}

class DonationStatusHistory extends Equatable {
  final String status;
  final String responsibleRole;
  final String responsibleName;
  final String responsibleId;
  final String observations;
  final DateTime? date;

  const DonationStatusHistory({
    required this.status,
    this.responsibleRole = '',
    this.responsibleName = '',
    this.responsibleId = '',
    this.observations = '',
    this.date,
  });

  @override
  List<Object?> get props => [
    status,
    responsibleRole,
    responsibleName,
    responsibleId,
    observations,
    date,
  ];
}

class DonationCollectorHistory extends Equatable {
  final String previousCollectorId;
  final String previousCollectorName;
  final String newCollectorId;
  final String newCollectorName;
  final String previousPointId;
  final String newPointId;
  final String status;
  final String reason;
  final String administratorId;
  final String administratorName;
  final DateTime? date;

  const DonationCollectorHistory({
    this.previousCollectorId = '',
    this.previousCollectorName = '',
    this.newCollectorId = '',
    this.newCollectorName = '',
    this.previousPointId = '',
    this.newPointId = '',
    this.status = '',
    this.reason = '',
    this.administratorId = '',
    this.administratorName = '',
    this.date,
  });

  @override
  List<Object?> get props => [
    previousCollectorId,
    previousCollectorName,
    newCollectorId,
    newCollectorName,
    previousPointId,
    newPointId,
    status,
    reason,
    administratorId,
    administratorName,
    date,
  ];
}

class Donation extends Equatable {
  final String id;
  final String tipo;
  final String categoria;
  final String categoriaId;
  final String subcategoria;
  final String descripcion;
  final String nombreBien;
  final String imagenUrl;
  final int? cantidad;
  final String direccionEntrega;
  final String telefonoContacto;
  final String metodoEntrega;
  final String puntoRecoleccionId;
  final String puntoRecoleccionNombre;
  final String puntoRecoleccionEdificioId;
  final String puntoRecoleccionNombreEdificio;
  final String puntoRecoleccionEdificio;
  final String puntoRecoleccionPiso;
  final String puntoRecoleccionAula;
  final String puntoRecoleccionDireccion;
  final String puntoRecoleccionReferencias;
  final String puntoRecoleccionTelefono;
  final double? latitudRecolector;
  final double? longitudRecolector;
  final bool? gpsRecolectorActivo;
  final DateTime? gpsRecolectorActualizadoEn;
  final String referenciasEntrega;
  final String direccionAlternativa;
  final String estadoRaw;
  final String campanaId;
  final String campanaNombre;
  final bool? campanaActiva;
  final bool campanaCerrada;
  final String donanteNombre;
  final String donanteApellido;
  final String donanteTelefono;
  final String donanteDireccion;
  final bool donanteExterno;
  final String registradoPorRecolectorId;
  final String recolectorId;
  final String recolectorNombre;
  final String recolectorTelefono;
  final String motivoDevolucion;
  final String nombresReceptor;
  final String apellidosReceptor;
  final String identificacionReceptor;
  final String institucionReceptor;
  final String telefonoReceptor;
  final String cargoReceptor;
  final String descripcionBienesEntregados;
  final DateTime? fechaEntrega;
  final String evidenciaEntregaUrl;
  final CampaignDelivery? campaignDelivery;
  final List<ClassifiedProduct> classifiedProducts;
  final List<DonationEvidence> evidences;
  final List<DonationStatusHistory> statusHistory;
  final List<DonationCollectorHistory> collectorHistory;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Donation({
    required this.id,
    this.tipo = '',
    this.categoria = '',
    this.categoriaId = '',
    this.subcategoria = '',
    this.descripcion = '',
    this.nombreBien = '',
    this.imagenUrl = '',
    this.cantidad,
    this.direccionEntrega = '',
    this.telefonoContacto = '',
    this.metodoEntrega = '',
    this.puntoRecoleccionId = '',
    this.puntoRecoleccionNombre = '',
    this.puntoRecoleccionEdificioId = '',
    this.puntoRecoleccionNombreEdificio = '',
    this.puntoRecoleccionEdificio = '',
    this.puntoRecoleccionPiso = '',
    this.puntoRecoleccionAula = '',
    this.puntoRecoleccionDireccion = '',
    this.puntoRecoleccionReferencias = '',
    this.puntoRecoleccionTelefono = '',
    this.latitudRecolector,
    this.longitudRecolector,
    this.gpsRecolectorActivo,
    this.gpsRecolectorActualizadoEn,
    this.referenciasEntrega = '',
    this.direccionAlternativa = '',
    this.estadoRaw = '',
    this.campanaId = '',
    this.campanaNombre = '',
    this.campanaActiva,
    this.campanaCerrada = false,
    this.donanteNombre = '',
    this.donanteApellido = '',
    this.donanteTelefono = '',
    this.donanteDireccion = '',
    this.donanteExterno = false,
    this.registradoPorRecolectorId = '',
    this.recolectorId = '',
    this.recolectorNombre = '',
    this.recolectorTelefono = '',
    this.motivoDevolucion = '',
    this.nombresReceptor = '',
    this.apellidosReceptor = '',
    this.identificacionReceptor = '',
    this.institucionReceptor = '',
    this.telefonoReceptor = '',
    this.cargoReceptor = '',
    this.descripcionBienesEntregados = '',
    this.fechaEntrega,
    this.evidenciaEntregaUrl = '',
    this.campaignDelivery,
    this.classifiedProducts = const [],
    this.evidences = const [],
    this.statusHistory = const [],
    this.collectorHistory = const [],
    this.metadata = const {},
    this.createdAt,
    this.updatedAt,
  });

  DonationStatus get status => donationStatusFromString(estadoRaw);
  DonationStatus get collectorStatus => status;

  bool get canModify {
    final donationStatus = donationStatusFromString(estadoRaw);
    return !campanaCerrada &&
        (donationStatus == DonationStatus.pending ||
            donationStatus == DonationStatus.assigned);
  }

  bool get canCancel {
    final donationStatus = donationStatusFromString(estadoRaw);
    return !campanaCerrada &&
        (donationStatus == DonationStatus.pending ||
            donationStatus == DonationStatus.assigned);
  }

  bool get hasCollector =>
      recolectorId.isNotEmpty || recolectorNombre.isNotEmpty;
  List<String> get deliveryEvidenceUrls {
    final urls = <String>{};
    for (final evidence in evidences) {
      final stage = evidence.stage
          .trim()
          .toLowerCase()
          .replaceAll('_', '')
          .replaceAll('-', '');
      if (const {
        'entrega',
        'delivery',
        'finalizacion',
        'finalization',
      }.contains(stage)) {
        final url = evidence.imageUrl.trim();
        if (url.isNotEmpty) urls.add(url);
      }
    }

    final deliveryUrl = evidenciaEntregaUrl.trim();
    if (deliveryUrl.isNotEmpty) urls.add(deliveryUrl);

    final campaign = campaignDelivery;
    if (campaign != null &&
        campanaId.isNotEmpty &&
        campaign.campaignId == campanaId) {
      for (final url in campaign.evidenceUrls) {
        final trimmed = url.trim();
        if (trimmed.isNotEmpty) urls.add(trimmed);
      }
    }
    return List.unmodifiable(urls);
  }

  bool get hasCollectionPoint =>
      puntoRecoleccionId.isNotEmpty ||
      puntoRecoleccionNombre.isNotEmpty ||
      puntoRecoleccionDireccion.isNotEmpty ||
      puntoRecoleccionReferencias.isNotEmpty;
  bool get hasCollectorCoordinates =>
      latitudRecolector != null && longitudRecolector != null;
  String get nombreCompletoDonante => '$donanteNombre $donanteApellido'.trim();
  String get title => nombreBien.isNotEmpty
      ? nombreBien
      : descripcion.isNotEmpty
      ? descripcion
      : categoria.isNotEmpty
      ? categoria
      : 'Donación física';

  @override
  List<Object?> get props => [
    id,
    tipo,
    categoria,
    categoriaId,
    subcategoria,
    descripcion,
    nombreBien,
    imagenUrl,
    cantidad,
    direccionEntrega,
    telefonoContacto,
    metodoEntrega,
    puntoRecoleccionId,
    puntoRecoleccionNombre,
    puntoRecoleccionEdificioId,
    puntoRecoleccionNombreEdificio,
    puntoRecoleccionEdificio,
    puntoRecoleccionPiso,
    puntoRecoleccionAula,
    puntoRecoleccionDireccion,
    puntoRecoleccionReferencias,
    puntoRecoleccionTelefono,
    latitudRecolector,
    longitudRecolector,
    gpsRecolectorActivo,
    gpsRecolectorActualizadoEn,
    referenciasEntrega,
    direccionAlternativa,
    estadoRaw,
    campanaId,
    campanaNombre,
    campanaActiva,
    campanaCerrada,
    donanteNombre,
    donanteApellido,
    donanteTelefono,
    donanteDireccion,
    donanteExterno,
    registradoPorRecolectorId,
    recolectorId,
    recolectorNombre,
    recolectorTelefono,
    motivoDevolucion,
    nombresReceptor,
    apellidosReceptor,
    identificacionReceptor,
    institucionReceptor,
    telefonoReceptor,
    cargoReceptor,
    descripcionBienesEntregados,
    fechaEntrega,
    evidenciaEntregaUrl,
    campaignDelivery,
    classifiedProducts,
    evidences,
    statusHistory,
    collectorHistory,
    metadata,
    createdAt,
    updatedAt,
  ];
}

class DonationInput {
  final String campanaId;
  final String categoriaId;
  final String categoria;
  final String subcategoria;
  final String subcategoriaId;
  final String descripcion;
  final String nombreBien;
  final String? imagePath;
  final int cantidad;
  final String direccionEntrega;
  final String telefonoContacto;
  final Map<String, dynamic> customFields;
  final double? locationLatitude;
  final double? locationLongitude;
  final String? locationSource;
  final int? collectionBuildingId;
  final String? collectionBuildingName;
  final String? metodoEntrega;
  final String? puntoRecoleccionId;
  final String? referenciasEntrega;
  final String? direccionAlternativa;
  final bool telefonoDesdePerfil;
  final bool omitirDireccionEntrega;

  const DonationInput({
    required this.campanaId,
    required this.categoriaId,
    required this.categoria,
    this.subcategoria = '',
    this.subcategoriaId = '',
    required this.descripcion,
    required this.nombreBien,
    this.imagePath,
    required this.cantidad,
    required this.direccionEntrega,
    required this.telefonoContacto,
    this.customFields = const {},
    this.locationLatitude,
    this.locationLongitude,
    this.locationSource,
    this.collectionBuildingId,
    this.collectionBuildingName,
    this.metodoEntrega,
    this.puntoRecoleccionId,
    this.referenciasEntrega,
    this.direccionAlternativa,
    this.telefonoDesdePerfil = false,
    this.omitirDireccionEntrega = false,
  });
}

class ExternalDonorInput {
  final String nombre;
  final String apellido;
  final String telefono;

  const ExternalDonorInput({
    required this.nombre,
    required this.apellido,
    required this.telefono,
  });

  Map<String, dynamic> toJson() => {
    'nombre': nombre.trim(),
    'apellido': apellido.trim(),
    'telefono': telefono.trim(),
  };
}

class DonationActionResult {
  final String message;
  final Donation? donation;

  const DonationActionResult(this.message, {this.donation});
}

class CollectorDonations {
  final List<Donation> assigned;

  const CollectorDonations({required this.assigned});
}

enum CollectorAction {
  markPendingPickup,
  collect,
  classify,
  startDelivery,
  deliver,
  returnToDonor,
  confirmReturn,
}
