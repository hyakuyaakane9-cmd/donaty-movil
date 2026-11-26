import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/features/profile/data/models/profile_model.dart';

void main() {
  test('profile reads the fields submitted during account registration', () {
    final profile = ProfileModel.fromJson({
      '_id': 'user-1',
      'nombre': 'Ana',
      'apellido': 'Pérez',
      'direccion': 'Av. Principal',
      'ciudad': 'Quito',
      'sector': 'La Floresta',
      'fechaNacimiento': '2000-04-15',
      'telefono': '0990000000',
      'email': 'ana@example.test',
      'rol': 'donante',
      'universidad': 'Escuela Politécnica Nacional (EPN)',
      'carrera': 'Computación',
      'semestre': '6',
      'perteneceAsociacion': true,
      'asociacionEstudiantil': 'Aso',
      'cargoAsociacion': 'Vocal',
    });

    expect(profile.direccion, 'Av. Principal');
    expect(profile.ciudad, 'Quito');
    expect(profile.sector, 'La Floresta');
    expect(profile.fechaNacimiento, '2000-04-15');
    expect(profile.universidad, 'Escuela Politécnica Nacional (EPN)');
    expect(profile.carrera, 'Computación');
    expect(profile.semestre, '6');
    expect(profile.perteneceAsociacion, isTrue);
    expect(profile.asociacionEstudiantil, 'Aso');
    expect(profile.cargoAsociacion, 'Vocal');
  });

  test('profile parses an explicit negative association answer', () {
    final profile = ProfileModel.fromJson({
      '_id': 'user-2',
      'perteneceAsociacion': false,
    });

    expect(profile.perteneceAsociacion, isFalse);
    expect(profile.asociacionEstudiantil, isEmpty);
    expect(profile.cargoAsociacion, isEmpty);
  });
}
