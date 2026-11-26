import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';

abstract class DonationCategoryAdminEvent extends Equatable {
  const DonationCategoryAdminEvent();

  @override
  List<Object?> get props => [];
}

class DonationCategoryAdminRequested extends DonationCategoryAdminEvent {
  final String campaignId;

  const DonationCategoryAdminRequested(this.campaignId);

  @override
  List<Object?> get props => [campaignId];
}

class DonationCategoryCreateRequested extends DonationCategoryAdminEvent {
  final String campaignId;
  final String name;
  final String description;
  final String formTitle;
  final String formDescription;
  final String iconKey;
  final int? maxUnitsPerDonation;
  final List<Map<String, dynamic>> fields;

  const DonationCategoryCreateRequested({
    required this.campaignId,
    required this.name,
    required this.description,
    required this.formTitle,
    required this.formDescription,
    required this.iconKey,
    this.maxUnitsPerDonation,
    this.fields = const [],
  });

  @override
  List<Object?> get props => [
    campaignId,
    name,
    description,
    formTitle,
    formDescription,
    iconKey,
    maxUnitsPerDonation,
    fields,
  ];
}

class DonationCategoryUpdateRequested extends DonationCategoryAdminEvent {
  final String id;
  final String name;
  final String description;
  final String formTitle;
  final String formDescription;
  final String iconKey;
  final int? maxUnitsPerDonation;
  final List<Map<String, dynamic>> fields;

  const DonationCategoryUpdateRequested({
    required this.id,
    required this.name,
    required this.description,
    required this.formTitle,
    required this.formDescription,
    required this.iconKey,
    this.maxUnitsPerDonation,
    this.fields = const [],
  });

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    formTitle,
    formDescription,
    iconKey,
    maxUnitsPerDonation,
    fields,
  ];
}

class DonationCategoryActiveRequested extends DonationCategoryAdminEvent {
  final String campaignId;
  final String id;
  final bool active;

  const DonationCategoryActiveRequested({
    required this.campaignId,
    required this.id,
    required this.active,
  });

  @override
  List<Object?> get props => [campaignId, id, active];
}

class DonationCategoryDeleteRequested extends DonationCategoryAdminEvent {
  final String id;
  final String campaignId;

  const DonationCategoryDeleteRequested({
    required this.id,
    required this.campaignId,
  });

  @override
  List<Object?> get props => [id, campaignId];
}

abstract class DonationCategoryAdminState extends Equatable {
  const DonationCategoryAdminState();

  @override
  List<Object?> get props => [];
}

class DonationCategoryAdminInitial extends DonationCategoryAdminState {}

class DonationCategoryAdminLoading extends DonationCategoryAdminState {}

class DonationCategoryAdminFailure extends DonationCategoryAdminState {
  final String message;

  const DonationCategoryAdminFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class DonationCategoryAdminLoaded extends DonationCategoryAdminState {
  final List<DonationCategory> categories;
  final bool saving;
  final String? message;
  final String? error;
  final List<CategoryDonation>? donations;
  final String? failedDeleteId;

  const DonationCategoryAdminLoaded(
    this.categories, {
    this.saving = false,
    this.message,
    this.error,
    this.donations,
    this.failedDeleteId,
  });

  @override
  List<Object?> get props => [
    categories,
    saving,
    message,
    error,
    donations,
    failedDeleteId,
  ];
}

class DonationCategoryAdminBloc
    extends Bloc<DonationCategoryAdminEvent, DonationCategoryAdminState> {
  final CreateDonationCategoryUseCase createCategory;
  final SetDonationCategoryActiveUseCase setCategoryActive;
  final UpdateDonationCategoryUseCase updateCategory;
  final DeleteDonationCategoryUseCase deleteCategory;
  final GetCampaignDonationCategoriesUseCase getCampaignCategories;

  String _campaignId = '';

  DonationCategoryAdminBloc({
    required this.createCategory,
    required this.setCategoryActive,
    required this.updateCategory,
    required this.deleteCategory,
    required this.getCampaignCategories,
  }) : super(DonationCategoryAdminInitial()) {
    on<DonationCategoryAdminRequested>(_onRequested);
    on<DonationCategoryCreateRequested>(_onCreate);
    on<DonationCategoryUpdateRequested>(_onUpdate);
    on<DonationCategoryActiveRequested>(_onSetActive);
    on<DonationCategoryDeleteRequested>(_onDelete);
  }

  Future<void> _onRequested(
    DonationCategoryAdminRequested event,
    Emitter<DonationCategoryAdminState> emit,
  ) async {
    _campaignId = event.campaignId;
    emit(DonationCategoryAdminLoading());
    try {
      emit(
        DonationCategoryAdminLoaded(
          await getCampaignCategories(event.campaignId),
        ),
      );
    } on Failure catch (failure) {
      emit(DonationCategoryAdminFailure(failure.message));
    } catch (_) {
      emit(
        const DonationCategoryAdminFailure(
          'No se pudieron cargar las categorías.',
        ),
      );
    }
  }

  Future<void> _onCreate(
    DonationCategoryCreateRequested event,
    Emitter<DonationCategoryAdminState> emit,
  ) async {
    final current = state;
    if (current is! DonationCategoryAdminLoaded || current.saving) return;
    final previous = current.categories;
    emit(DonationCategoryAdminLoaded(previous, saving: true));
    try {
      await createCategory(
        campaignId: event.campaignId,
        name: event.name,
        description: event.description,
        formTitle: event.formTitle,
        formDescription: event.formDescription,
        iconKey: event.iconKey,
        maxUnitsPerDonation: event.maxUnitsPerDonation,
        fields: event.fields,
      );
      emit(
        DonationCategoryAdminLoaded(
          await getCampaignCategories(event.campaignId),
          message: 'Categoría creada correctamente.',
        ),
      );
    } on Failure catch (failure) {
      emit(DonationCategoryAdminLoaded(previous, error: failure.message));
    } catch (_) {
      emit(
        DonationCategoryAdminLoaded(
          previous,
          error: 'No se pudo crear la categoría.',
        ),
      );
    }
  }

  Future<void> _onUpdate(
    DonationCategoryUpdateRequested event,
    Emitter<DonationCategoryAdminState> emit,
  ) async {
    final current = state;
    if (current is! DonationCategoryAdminLoaded || current.saving) return;
    final previous = current.categories;
    emit(DonationCategoryAdminLoaded(previous, saving: true));
    try {
      await updateCategory(
        id: event.id,
        name: event.name,
        description: event.description,
        formTitle: event.formTitle,
        formDescription: event.formDescription,
        iconKey: event.iconKey,
        maxUnitsPerDonation: event.maxUnitsPerDonation,
        fields: event.fields,
      );
      emit(
        DonationCategoryAdminLoaded(
          await getCampaignCategories(_campaignId),
          message: 'Categoría actualizada correctamente.',
        ),
      );
    } on Failure catch (failure) {
      emit(DonationCategoryAdminLoaded(previous, error: failure.message));
    } catch (_) {
      emit(
        DonationCategoryAdminLoaded(
          previous,
          error: 'No se pudo editar la categoría.',
        ),
      );
    }
  }

  Future<void> _onSetActive(
    DonationCategoryActiveRequested event,
    Emitter<DonationCategoryAdminState> emit,
  ) async {
    final current = state;
    if (current is! DonationCategoryAdminLoaded || current.saving) return;
    final previous = current.categories;
    emit(DonationCategoryAdminLoaded(previous, saving: true));
    try {
      await setCategoryActive(event.id, event.active);
      emit(
        DonationCategoryAdminLoaded(
          await getCampaignCategories(event.campaignId),
          message: event.active
              ? 'Categoría activada correctamente.'
              : 'Categoría desactivada correctamente.',
        ),
      );
    } on Failure catch (failure) {
      emit(DonationCategoryAdminLoaded(previous, error: failure.message));
    } catch (_) {
      emit(
        DonationCategoryAdminLoaded(
          previous,
          error: 'No se pudo actualizar la categoría.',
        ),
      );
    }
  }

  Future<void> _onDelete(
    DonationCategoryDeleteRequested event,
    Emitter<DonationCategoryAdminState> emit,
  ) async {
    final current = state;
    if (current is! DonationCategoryAdminLoaded || current.saving) return;
    final previous = current.categories;
    emit(DonationCategoryAdminLoaded(previous, saving: true));
    try {
      await deleteCategory(event.id);
      emit(
        DonationCategoryAdminLoaded(
          await getCampaignCategories(event.campaignId),
          message: 'Categoría eliminada correctamente.',
        ),
      );
    } on Failure catch (failure) {
      emit(
        DonationCategoryAdminLoaded(
          previous,
          error: failure.message,
          failedDeleteId: failure is CategoryInUseFailure ? event.id : null,
        ),
      );
    } catch (_) {
      emit(
        DonationCategoryAdminLoaded(
          previous,
          error: 'No se pudo eliminar la categoría.',
          failedDeleteId: null,
        ),
      );
    }
  }
}
