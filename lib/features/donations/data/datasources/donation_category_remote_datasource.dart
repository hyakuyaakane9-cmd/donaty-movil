import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:donaty_movil/core/error/dio_error_mapper.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';

class DonationCategoryRemoteDataSource {
  final Dio dio;

  DonationCategoryRemoteDataSource(this.dio);

  Future<List<DonationCategory>> getActiveCategories({
    String? campaignId,
  }) async {
    try {
      final response = await dio.get(
        campaignId == null
            ? '/api/categorias'
            : '/api/campanas/$campaignId/categorias',
      );
      final responseData = response.data;
      final rawCategories = responseData is Map
          ? responseData['categorias']
          : responseData;
      if (rawCategories is! List) {
        throw const Failure(
          'El catálogo de categorías tiene un formato inválido.',
        );
      }

      return rawCategories
          .whereType<Map>()
          .map((value) => Map<String, dynamic>.from(value))
          .where((json) => json['activa'] == true)
          .map(_parseCategory)
          .toList();
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró el catálogo /api/categorias.',
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error al interpretar el catálogo de categorías: $error');
      throw const Failure('No se pudieron interpretar las categorías.');
    }
  }

  Future<List<DonationCategory>> getCampaignCategories(
    String campaignId,
  ) async {
    try {
      final response = await dio.get('/api/campanas/$campaignId/categorias');
      final rawCategories = response.data is Map
          ? response.data['categorias']
          : null;
      if (rawCategories is! List) {
        throw const Failure(
          'La respuesta de categorías de campaña es inválida.',
        );
      }
      return rawCategories
          .whereType<Map>()
          .map((value) => Map<String, dynamic>.from(value))
          .map(_parseCategory)
          .toList();
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontraron categorías para esta campaña.',
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error al interpretar categorías de campaña: $error');
      throw const Failure('No se pudieron interpretar las categorías.');
    }
  }

  Future<DonationCategory> createCategory({
    String? campaignId,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  }) async {
    try {
      if (campaignId == null || campaignId.trim().isEmpty) {
        throw const Failure(
          'Debes seleccionar una campaña para crear la categoría.',
        );
      }
      final response = await dio.post(
        '/api/campanas/${campaignId.trim()}/categorias',
        data: {
          'nombre': name.trim(),
          'descripcion': description.trim(),
          'formularioTitulo': formTitle.trim(),
          'formularioDescripcion': formDescription.trim(),
          'iconKey': iconKey.trim(),
          'maxUnidadesPorDonacion': maxUnitsPerDonation,
          'campos': fields,
        },
      );
      final category = response.data is Map ? response.data['categoria'] : null;
      if (category is! Map) {
        throw const Failure('El servidor devolvió una categoría inválida.');
      }
      return _parseCategory(Map<String, dynamic>.from(category));
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró la ruta de categorías.',
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error al crear categoría: $error');
      throw const Failure('No se pudo crear la categoría.');
    }
  }

  Future<DonationCategory> updateCategory({
    required String id,
    required String name,
    required String description,
    required String formTitle,
    required String formDescription,
    required String iconKey,
    int? maxUnitsPerDonation,
    required List<Map<String, dynamic>> fields,
  }) async {
    try {
      final response = await dio.patch(
        '/api/categorias/$id',
        data: {
          'nombre': name.trim(),
          'descripcion': description.trim(),
          'formularioTitulo': formTitle.trim(),
          'formularioDescripcion': formDescription.trim(),
          'iconKey': iconKey.trim(),
          'maxUnidadesPorDonacion': maxUnitsPerDonation,
          'campos': fields,
        },
      );
      final category = response.data is Map ? response.data['categoria'] : null;
      if (category is! Map) {
        throw const Failure('El servidor devolvió una categoría inválida.');
      }
      return _parseCategory(Map<String, dynamic>.from(category));
    } on DioException catch (error) {
      throw mapDioError(error, notFoundMessage: 'No se encontró la categoría.');
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error al editar categoría: $error');
      throw const Failure('No se pudo editar la categoría.');
    }
  }

  Future<DonationCategory> setCategoryActive(String id, bool active) async {
    try {
      final response = await dio.patch(
        '/api/categorias/$id',
        data: {'activa': active},
      );
      final category = response.data is Map ? response.data['categoria'] : null;
      if (category is! Map) {
        throw const Failure('El servidor devolvió una categoría inválida.');
      }
      return _parseCategory(Map<String, dynamic>.from(category));
    } on DioException catch (error) {
      throw mapDioError(error, notFoundMessage: 'No se encontró la categoría.');
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error al actualizar categoría: $error');
      throw const Failure('No se pudo actualizar la categoría.');
    }
  }

  Future<void> deleteCategory(String id) async {
    try {
      await dio.delete('/api/categorias/$id');
    } on DioException catch (error) {
      if (error.response?.statusCode == 409) {
        final data = error.response?.data;
        final message = data is Map
            ? _string(data['msg'] ?? data['message'])
            : '';
        throw CategoryInUseFailure(
          message.isEmpty
              ? 'No se puede eliminar la categoría porque tiene donaciones asociadas.'
              : message,
        );
      }
      throw mapDioError(error, notFoundMessage: 'No se encontró la categoría.');
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error al eliminar categoría: $error');
      throw const Failure('No se pudo eliminar la categoría.');
    }
  }

  Future<List<CategoryDonation>> getCategoryDonations(String id) async {
    try {
      final response = await dio.get('/api/categorias/$id/donaciones');
      final rawDonations = response.data is Map
          ? response.data['donaciones']
          : null;
      if (rawDonations is! List) {
        throw const Failure(
          'El historial de donaciones tiene un formato inválido.',
        );
      }
      return rawDonations
          .whereType<Map>()
          .map((value) => Map<String, dynamic>.from(value))
          .map((json) {
            final campaign = json['campana'];
            return CategoryDonation(
              id: _string(json['_id']),
              campaignId: campaign is Map
                  ? _string(campaign['_id'])
                  : _string(campaign),
              categoryName: _string(json['categoria']),
              type: _string(json['tipo']),
              status: _string(json['estado']),
              description: _string(json['descripcion']),
              createdAt: DateTime.tryParse(
                _string(json['createdAt']),
              )?.toLocal(),
            );
          })
          .toList();
    } on DioException catch (error) {
      throw mapDioError(
        error,
        notFoundMessage: 'No se encontró el historial de esta categoría.',
      );
    } on Failure {
      rethrow;
    } catch (error) {
      debugPrint('Error al interpretar donaciones de categoría: $error');
      throw const Failure('No se pudieron interpretar las donaciones.');
    }
  }

  DonationCategory _parseCategory(Map<String, dynamic> json) {
    final rawMaxUnits =
        json['maxUnidadesPorDonacion'] ??
        json['maxProductosPorDonacion'] ??
        json['maxUnitsPerDonation'];
    final maxUnits = _positiveInteger(rawMaxUnits);
    if (rawMaxUnits != null && maxUnits == null) {
      throw const Failure(
        'El límite de unidades por donación debe ser un entero positivo.',
      );
    }

    final rawFields = json['fields'] ?? json['campos'];
    final fields = rawFields is List
        ? rawFields
              .whereType<Map>()
              .map(
                (value) => DonationCategoryField.fromJson(
                  Map<String, dynamic>.from(value),
                ),
              )
              .where((field) => field.key.isNotEmpty && field.label.isNotEmpty)
              .where((field) => field.active)
              .toList()
        : <DonationCategoryField>[];
    fields.sort((left, right) => left.order.compareTo(right.order));
    final rawSubcategories = json['subcategorias'];
    final subcategories = rawSubcategories is List
        ? rawSubcategories
              .whereType<Map>()
              .map((value) => Map<String, dynamic>.from(value))
              .where((value) => value['activa'] == true)
              .map(
                (value) => DonationSubcategory(
                  id: _string(value['_id']),
                  name: _string(value['nombre']),
                  description: _string(value['descripcion']),
                  iconKey: _string(value['iconKey']),
                ),
              )
              .where((subcategory) => subcategory.name.isNotEmpty)
              .toList()
        : const <DonationSubcategory>[];

    return DonationCategory(
      id: _string(json['_id']),
      campaignId: json['campana'] is Map
          ? _string(json['campana']['_id'])
          : _string(json['campana']),
      name: _string(json['nombre']),
      description: _string(json['descripcion']),
      formTitle: _string(json['formularioTitulo'] ?? json['tituloFormulario']),
      formDescription: _string(
        json['formularioDescripcion'] ?? json['descripcionFormulario'],
      ),
      iconKey: _string(json['iconKey']),
      active: json['activa'] != false,
      totalDonaciones: _integer(json['totalDonaciones']),
      maxUnitsPerDonation: maxUnits,
      subcategories: subcategories,
      fields: fields,
    );
  }

  int? _positiveInteger(dynamic value) {
    if (value is int) return value > 0 ? value : null;
    if (value is num) {
      return value > 0 && value % 1 == 0 ? value.toInt() : null;
    }
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      return parsed != null && parsed > 0 ? parsed : null;
    }
    return null;
  }

  int _integer(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  String _string(dynamic value) => value?.toString().trim() ?? '';
}
