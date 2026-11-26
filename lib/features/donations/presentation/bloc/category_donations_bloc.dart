import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';

abstract class CategoryDonationsEvent extends Equatable {
  const CategoryDonationsEvent();

  @override
  List<Object?> get props => [];
}

class CategoryDonationsRequested extends CategoryDonationsEvent {
  final String categoryId;

  const CategoryDonationsRequested(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

abstract class CategoryDonationsState extends Equatable {
  const CategoryDonationsState();

  @override
  List<Object?> get props => [];
}

class CategoryDonationsInitial extends CategoryDonationsState {}

class CategoryDonationsLoading extends CategoryDonationsState {}

class CategoryDonationsFailure extends CategoryDonationsState {
  final String message;

  const CategoryDonationsFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class CategoryDonationsLoaded extends CategoryDonationsState {
  final List<CategoryDonation> donations;

  const CategoryDonationsLoaded(this.donations);

  @override
  List<Object?> get props => [donations];
}

class CategoryDonationsBloc
    extends Bloc<CategoryDonationsEvent, CategoryDonationsState> {
  final GetCategoryDonationsUseCase getDonations;

  CategoryDonationsBloc(this.getDonations) : super(CategoryDonationsInitial()) {
    on<CategoryDonationsRequested>(_onRequested);
  }

  Future<void> _onRequested(
    CategoryDonationsRequested event,
    Emitter<CategoryDonationsState> emit,
  ) async {
    emit(CategoryDonationsLoading());
    try {
      emit(CategoryDonationsLoaded(await getDonations(event.categoryId)));
    } on Failure catch (failure) {
      emit(CategoryDonationsFailure(failure.message));
    } catch (_) {
      emit(
        const CategoryDonationsFailure('No se pudieron cargar las donaciones.'),
      );
    }
  }
}
