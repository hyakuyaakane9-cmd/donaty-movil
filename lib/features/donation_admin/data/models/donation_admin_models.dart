import 'dart:convert';

import 'package:donaty_movil/features/donation_admin/domain/entities/admin_donation.dart';

String _str(dynamic v) => v == null ? '' : v.toString().trim();

String _person(dynamic v) {
  if (v is! Map) return '';
  return '${_str(v['nombre'] ?? v['nombreDonante'])} '
          '${_str(v['apellido'] ?? v['apellidoDonante'])}'
      .trim();
}

String _idOf(dynamic v) {
  if (v is Map) return _str(v['_id'] ?? v['id']);
  return _str(v);
}

int _cantidad(Map<String, dynamic> json) {
  final directValue = json['cantidad'];
  if (directValue is num) return directValue.toInt();
  if (directValue is String) return int.tryParse(directValue.trim()) ?? 1;
  final metadata = json['metadata'];
  if (metadata is Map) {
    final value = metadata['cantidad'];
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 1;
  }
  return 1;
}

int _int(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v.trim()) ?? 0;
  return 0;
}

DateTime? _date(dynamic v) {
  if (v is! String || v.trim().isEmpty) return null;
  return DateTime.tryParse(v.trim())?.toLocal();
}

Map? _collectionLocation(Map<String, dynamic> json) {
  final location = json['ubicacionRecoleccion'];
  if (location is Map) return location;
  if (location is String && location.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(location);
      return decoded is Map ? decoded : null;
    } on FormatException {
      return null;
    }
  }
  return null;
}

class AdminDonationModel extends AdminDonation {
  const AdminDonationModel({
    required super.id,
    super.categoria,
    super.categoriaId,
    super.nombreBien,
    super.descripcion,
    super.imagenUrl,
    super.cantidad,
    super.direccionEntrega,
    super.collectionBuildingId,
    super.collectionBuildingName,
    super.telefonoContacto,
    super.estadoRaw,
    super.campanaId,
    super.campanaNombre,
    super.campanaCerrada,
    super.donanteNombre,
    super.donanteEmail,
    super.donanteTelefono,
    super.recolectorId,
    super.recolectorNombre,
    super.recolectorTelefono,
    super.motivoDevolucion,
    super.createdAt,
    super.updatedAt,
  });

  factory AdminDonationModel.fromJson(Map<String, dynamic> json) {
    final campana = json['campana'];
    final donante = json['donante'];
    final donanteExterno = json['donanteExterno'];
    final recolector = json['recolector'];
    final rawCategory = json['categoria'];
    final rawCategoryRef = json['categoriaRef'];
    final donorData = donante is Map && donante.isNotEmpty
        ? donante
        : donanteExterno;
    final collectionLocation = _collectionLocation(json);
    final rawBuildingId = collectionLocation?['buildingId'];
    final buildingId = rawBuildingId is num
        ? rawBuildingId.toInt()
        : int.tryParse(rawBuildingId?.toString() ?? '');

    return AdminDonationModel(
      id: _str(json['_id'] ?? json['id']),
      categoria: rawCategory is Map
          ? _str(rawCategory['nombre'] ?? rawCategory['name'])
          : _str(rawCategory),
      categoriaId: _idOf(rawCategoryRef).isNotEmpty
          ? _idOf(rawCategoryRef)
          : rawCategory is Map
          ? _idOf(rawCategory)
          : '',
      nombreBien: _str(json['nombreBien'] ?? json['nombre']),
      descripcion: _str(json['descripcion']),
      imagenUrl: _str(json['imagenUrl']),
      cantidad: _cantidad(json),
      direccionEntrega: _str(json['direccionEntrega']),
      collectionBuildingId: buildingId,
      collectionBuildingName: _str(collectionLocation?['buildingName']),
      telefonoContacto: _str(json['telefonoContacto']),
      estadoRaw: _str(json['estado']).toLowerCase(),
      campanaId: _idOf(campana),
      campanaNombre: campana is Map
          ? _str(campana['nombre'] ?? campana['titulo'] ?? campana['title'])
          : '',
      campanaCerrada: campana is Map
          ? campana['cerrada'] == true ||
                campana['closed'] == true ||
                ((campana['estado'] ?? campana['status'])
                            ?.toString()
                            .toLowerCase()
                            .contains('final') ==
                        true &&
                    (campana['entregaGeneralRegistrada'] == true ||
                        campana['deliveryRegistered'] == true ||
                        campana['entregaGeneral'] is Map))
          : json['campanaCerrada'] == true || json['cerrada'] == true,
      donanteNombre: _person(donorData),
      donanteEmail: donorData is Map ? _str(donorData['email']) : '',
      donanteTelefono: donorData is Map ? _str(donorData['telefono']) : '',
      recolectorId: _idOf(recolector),
      recolectorNombre: _person(recolector),
      recolectorTelefono: recolector is Map ? _str(recolector['telefono']) : '',
      motivoDevolucion: _str(json['motivoDevolucion']),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }
}

class AssignableCollectorModel extends AssignableCollector {
  const AssignableCollectorModel({
    required super.id,
    required super.nombre,
    required super.apellido,
    super.email,
    super.telefono,
    super.asignadasActivas,
  });

  factory AssignableCollectorModel.fromJson(Map<String, dynamic> json) {
    return AssignableCollectorModel(
      id: _str(json['_id'] ?? json['id']),
      nombre: _str(json['nombre']),
      apellido: _str(json['apellido']),
      email: _str(json['email']),
      telefono: _str(json['telefono']),
      asignadasActivas: _int(json['asignadasActivas']),
    );
  }
}
