import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

class ScannedDynamicField extends Equatable {
  final String key;
  final String label;
  final String type;
  final dynamic value;
  final Map<String, String> options;

  const ScannedDynamicField({
    required this.key,
    required this.label,
    required this.type,
    required this.value,
    this.options = const {},
  });

  String get displayValue => _displayDynamicValue(value, options);

  static String _displayDynamicValue(
    dynamic value,
    Map<String, String> options,
  ) {
    if (value == null) return '';
    if (value is bool) return value ? 'Sí' : 'No';
    if (value is List) {
      return value
          .map((item) => _displayDynamicValue(item, options))
          .where((item) => item.isNotEmpty)
          .join(', ');
    }
    if (value is Map) {
      final label = value['label'] ?? value['nombre'] ?? value['name'];
      if (label != null) return label.toString();
      return jsonEncode(value);
    }
    final text = value.toString().trim();
    return options[text] ?? text;
  }

  @override
  List<Object?> get props => [key, label, type, value, options];
}

class ScannedTraceRecord extends Equatable {
  final String status;
  final String kind;
  final DateTime? changedAt;
  final String responsible;
  final String observation;
  final String imageUrl;
  final List<String> imageUrls;

  const ScannedTraceRecord({
    required this.status,
    this.kind = 'status',
    this.changedAt,
    this.responsible = '',
    this.observation = '',
    this.imageUrl = '',
    this.imageUrls = const [],
  });

  @override
  List<Object?> get props => [
    status,
    kind,
    changedAt,
    responsible,
    observation,
    imageUrl,
    imageUrls,
  ];
}

class ScannedCollector extends Equatable {
  final String id;
  final String name;
  final String phone;

  const ScannedCollector({this.id = '', this.name = '', this.phone = ''});

  String get label => name.isNotEmpty ? name : id;

  @override
  List<Object?> get props => [id, name, phone];
}

class ScannedDonation extends Equatable {
  final String id;
  final String tipo;
  final String categoria;
  final String descripcion;
  final String nombreBien;
  final String imagenUrl;
  final int? cantidad;
  final num? monto;
  final String moneda;
  final String metodoPago;
  final String direccionEntrega;
  final String telefonoContacto;
  final String estadoRaw;
  final String campanaId;
  final String campanaNombre;
  final String donanteNombre;
  final String donanteEmail;
  final String donanteTelefono;
  final String recolectorNombre;
  final String recolectorTelefono;
  final List<ScannedCollector> recolectoresRelacionados;
  final List<DonationEvidence> evidencias;
  final String motivoDevolucion;
  final String receptorNombre;
  final String receptorIdentificacion;
  final String receptorInstitucion;
  final String receptorTelefono;
  final String receptorCargo;
  final String descripcionEntrega;
  final DateTime? fechaEntrega;
  final String puntoId;
  final String puntoNombre;
  final String edificioId;
  final String nombreEdificio;
  final String edificio;
  final String piso;
  final String aula;
  final bool hasPickupPoint;
  final double? latitudPunto;
  final double? longitudPunto;
  final List<ScannedDynamicField> campos;
  final List<ScannedTraceRecord> historial;
  final double? latitudRecolector;
  final double? longitudRecolector;
  final bool? gpsActivo;
  final DateTime? gpsActualizadoEn;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ScannedDonation({
    required this.id,
    this.tipo = '',
    this.categoria = '',
    this.descripcion = '',
    this.nombreBien = '',
    this.imagenUrl = '',
    this.cantidad,
    this.monto,
    this.moneda = 'usd',
    this.metodoPago = '',
    this.direccionEntrega = '',
    this.telefonoContacto = '',
    this.estadoRaw = '',
    this.campanaId = '',
    this.campanaNombre = '',
    this.donanteNombre = '',
    this.donanteEmail = '',
    this.donanteTelefono = '',
    this.recolectorNombre = '',
    this.recolectorTelefono = '',
    this.recolectoresRelacionados = const [],
    this.evidencias = const [],
    this.motivoDevolucion = '',
    this.receptorNombre = '',
    this.receptorIdentificacion = '',
    this.receptorInstitucion = '',
    this.receptorTelefono = '',
    this.receptorCargo = '',
    this.descripcionEntrega = '',
    this.fechaEntrega,
    this.puntoId = '',
    this.puntoNombre = '',
    this.edificioId = '',
    this.nombreEdificio = '',
    this.edificio = '',
    this.piso = '',
    this.aula = '',
    this.hasPickupPoint = false,
    this.latitudPunto,
    this.longitudPunto,
    this.campos = const [],
    this.historial = const [],
    this.latitudRecolector,
    this.longitudRecolector,
    this.gpsActivo,
    this.gpsActualizadoEn,
    this.createdAt,
    this.updatedAt,
  });

  DonationStatus get status => donationStatusFromString(estadoRaw);

  bool get isMoney => tipo == 'dinero';

  String get typeLabel => isMoney ? 'Donación en dinero' : 'Donación física';

  bool get hasCollector => recolectorNombre.isNotEmpty;
  bool get hasCollectorCoordinates =>
      latitudRecolector != null && longitudRecolector != null;
  bool get hasPickupCoordinates =>
      latitudPunto != null && longitudPunto != null;

  String get title {
    if (nombreBien.isNotEmpty) return nombreBien;
    if (descripcion.isNotEmpty) return descripcion;
    if (categoria.isNotEmpty) return categoria;
    return typeLabel;
  }

  /// El servidor guarda el monto en centavos.
  String? get amountLabel {
    final value = monto;
    if (!isMoney || value == null) return null;
    final symbol = moneda == 'usd' ? '\$' : '${moneda.toUpperCase()} ';
    return '$symbol${(value / 100).toStringAsFixed(2)}';
  }

  String get methodLabel {
    switch (metodoPago) {
      case 'efectivo':
        return 'Efectivo';
      case 'transferencia':
        return 'Transferencia';
      default:
        return '';
    }
  }

  @override
  List<Object?> get props => [
    id,
    tipo,
    categoria,
    descripcion,
    nombreBien,
    imagenUrl,
    cantidad,
    monto,
    moneda,
    metodoPago,
    direccionEntrega,
    telefonoContacto,
    estadoRaw,
    campanaId,
    campanaNombre,
    donanteNombre,
    donanteEmail,
    donanteTelefono,
    recolectorNombre,
    recolectorTelefono,
    recolectoresRelacionados,
    evidencias,
    motivoDevolucion,
    receptorNombre,
    receptorIdentificacion,
    receptorInstitucion,
    receptorTelefono,
    receptorCargo,
    descripcionEntrega,
    fechaEntrega,
    puntoId,
    puntoNombre,
    edificioId,
    nombreEdificio,
    edificio,
    piso,
    aula,
    hasPickupPoint,
    latitudPunto,
    longitudPunto,
    campos,
    historial,
    latitudRecolector,
    longitudRecolector,
    gpsActivo,
    gpsActualizadoEn,
    createdAt,
    updatedAt,
  ];
}
