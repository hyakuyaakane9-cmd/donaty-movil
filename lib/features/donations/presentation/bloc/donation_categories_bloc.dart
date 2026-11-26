import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/donations/domain/entities/donation_category.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';

abstract class DonationCategoriesEvent extends Equatable {
  const DonationCategoriesEvent();

  @override
  List<Object?> get props => [];
}

class DonationCategoriesRequested extends DonationCategoriesEvent {
  final String? campaignId;

  const DonationCategoriesRequested({this.campaignId});

  @override
  List<Object?> get props => [campaignId];
}

abstract class DonationCategoriesState extends Equatable {
  const DonationCategoriesState();

  @override
  List<Object?> get props => [];
}

class DonationCategoriesInitial extends DonationCategoriesState {}

class DonationCategoriesLoading extends DonationCategoriesState {}

class DonationCategoriesFailure extends DonationCategoriesState {
  final String message;

  const DonationCategoriesFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class DonationCategoriesLoaded extends DonationCategoriesState {
  final List<DonationCategory> categories;

  const DonationCategoriesLoaded(this.categories);

  @override
  List<Object?> get props => [categories];
}

class DonationCategoriesBloc
    extends Bloc<DonationCategoriesEvent, DonationCategoriesState> {
  final GetDonationCategoriesUseCase getCategories;

  DonationCategoriesBloc(this.getCategories)
    : super(DonationCategoriesInitial()) {
    on<DonationCategoriesRequested>(_onRequested);
  }

  Future<void> _onRequested(
    DonationCategoriesRequested event,
    Emitter<DonationCategoriesState> emit,
  ) async {
    emit(DonationCategoriesLoading());
    try {
      emit(
        DonationCategoriesLoaded(
          await getCategories(campaignId: event.campaignId),
        ),
      );
    } on Failure catch (failure) {
      emit(DonationCategoriesFailure(failure.message));
    } catch (_) {
      emit(
        const DonationCategoriesFailure(
          'No se pudieron cargar las categorías.',
        ),
      );
    }
  }
}
