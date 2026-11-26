import 'package:equatable/equatable.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation.dart';

class AdminDonation extends Equatable {
  final String id;
  final String categoria;
  final String categoriaId;
  final String nombreBien;
  final String descripcion;
  final String imagenUrl;
  final int cantidad;
  final String direccionEntrega;
  final int? collectionBuildingId;
  final String collectionBuildingName;
  final String collectionPointId;
  final String telefonoContacto;
  final String estadoRaw;
  final String campanaId;
  final String campanaNombre;
  final bool campanaCerrada;
  final String donanteNombre;
  final String donanteEmail;
  final String donanteTelefono;
  final String recolectorId;
  final String recolectorNombre;
  final String recolectorTelefono;
  final String motivoDevolucion;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AdminDonation({
    required this.id,
    this.categoria = '',
    this.categoriaId = '',
    this.nombreBien = '',
    this.descripcion = '',
    this.imagenUrl = '',
    this.cantidad = 1,
    this.direccionEntrega = '',
    this.collectionBuildingId,
    this.collectionBuildingName = '',
    this.collectionPointId = '',
    this.telefonoContacto = '',
    this.estadoRaw = '',
    this.campanaId = '',
    this.campanaNombre = '',
    this.campanaCerrada = false,
    this.donanteNombre = '',
    this.donanteEmail = '',
    this.donanteTelefono = '',
    this.recolectorId = '',
    this.recolectorNombre = '',
    this.recolectorTelefono = '',
    this.motivoDevolucion = '',
    this.createdAt,
    this.updatedAt,
  });

  factory AdminDonation.fromDonation(Donation donation) => AdminDonation(
    id: donation.id,
    categoria: donation.categoria,
    categoriaId: donation.categoriaId,
    nombreBien: donation.nombreBien,
    descripcion: donation.descripcion,
    imagenUrl: donation.imagenUrl,
    cantidad: donation.cantidad ?? 1,
    direccionEntrega: donation.direccionEntrega,
    collectionBuildingName: donation.puntoRecoleccionNombre,
    collectionPointId: donation.puntoRecoleccionId,
    telefonoContacto: donation.telefonoContacto,
    estadoRaw: donation.estadoRaw,
    campanaId: donation.campanaId,
    campanaNombre: donation.campanaNombre,
    donanteNombre: donation.nombreCompletoDonante,
    donanteTelefono: donation.donanteTelefono,
    recolectorId: donation.recolectorId,
    recolectorNombre: donation.recolectorNombre,
    recolectorTelefono: donation.recolectorTelefono,
    campanaCerrada: donation.campanaCerrada,
    motivoDevolucion: donation.motivoDevolucion,
    createdAt: donation.createdAt,
    updatedAt: donation.updatedAt,
  );

  DonationStatus get status => donationStatusFromString(estadoRaw);

  /// Pendiente de recolección: se puede asignar a un recolector.
  bool get canAssign => !campanaCerrada && status == DonationStatus.pending;

  /// Asignada y aún no recolectada: se puede reasignar a otro recolector.
  bool get canReassign => !campanaCerrada && status == DonationStatus.assigned;

  bool get hasCollector => recolectorId.isNotEmpty;

  String get title {
    if (nombreBien.isNotEmpty) return nombreBien;
    if (descripcion.isNotEmpty) return descripcion;
    if (categoria.isNotEmpty) return categoria;
    return 'Donación física';
  }

  @override
  List<Object?> get props => [
    id,
    categoria,
    categoriaId,
    nombreBien,
    descripcion,
    imagenUrl,
    cantidad,
    direccionEntrega,
    collectionBuildingId,
    collectionBuildingName,
    collectionPointId,
    telefonoContacto,
    estadoRaw,
    campanaId,
    campanaNombre,
    campanaCerrada,
    donanteNombre,
    donanteEmail,
    donanteTelefono,
    recolectorId,
    recolectorNombre,
    recolectorTelefono,
    motivoDevolucion,
    createdAt,
    updatedAt,
  ];
}

class AssignableCollector extends Equatable {
  final String id;
  final String nombre;
  final String apellido;
  final String email;
  final String telefono;
  final int asignadasActivas;

  const AssignableCollector({
    required this.id,
    required this.nombre,
    required this.apellido,
    this.email = '',
    this.telefono = '',
    this.asignadasActivas = 0,
  });

  String get fullName {
    final name = '$nombre $apellido'.trim();
    return name.isEmpty ? 'Sin nombre' : name;
  }

  @override
  List<Object?> get props => [
    id,
    nombre,
    apellido,
    email,
    telefono,
    asignadasActivas,
  ];
}

class AssignResult {
  final String message;

  const AssignResult(this.message);
}
