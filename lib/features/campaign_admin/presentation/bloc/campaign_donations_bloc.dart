import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/campaign_admin/domain/entities/admin_campaign.dart';
import 'package:donaty_movil/features/campaign_admin/domain/usecases/campaign_admin_usecases.dart';

abstract class CampaignDonationsEvent extends Equatable {
  const CampaignDonationsEvent();

  @override
  List<Object?> get props => [];
}

class CampaignDonationsRequested extends CampaignDonationsEvent {
  final String campaignId;
  final bool silent;
  final Completer<void>? completer;

  const CampaignDonationsRequested(
    this.campaignId, {
    this.silent = false,
    this.completer,
  });

  @override
  List<Object?> get props => [campaignId, silent];
}

abstract class CampaignDonationsState extends Equatable {
  const CampaignDonationsState();

  @override
  List<Object?> get props => [];
}

class CampaignDonationsInitial extends CampaignDonationsState {}

class CampaignDonationsLoading extends CampaignDonationsState {}

class CampaignDonationsFailure extends CampaignDonationsState {
  final String message;

  const CampaignDonationsFailure(this.message);

  @override
  List<Object?> get props => [message];
}

class CampaignDonationsLoaded extends CampaignDonationsState {
  final CampaignDonationsResult result;

  const CampaignDonationsLoaded(this.result);

  @override
  List<Object?> get props => [
    result.campaign,
    result.donations,
    result.delivery,
  ];
}

class CampaignDonationsRefreshFailure extends CampaignDonationsLoaded {
  final String message;
  final int stamp;

  CampaignDonationsRefreshFailure(super.result, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [
    result.campaign,
    result.donations,
    result.delivery,
    message,
    stamp,
  ];
}

class CampaignDonationsBloc
    extends Bloc<CampaignDonationsEvent, CampaignDonationsState> {
  final GetCampaignDonationsUseCase getDonationsUseCase;

  CampaignDonationsBloc(this.getDonationsUseCase)
    : super(CampaignDonationsInitial()) {
    on<CampaignDonationsRequested>(_onRequested);
  }

  Future<void> _onRequested(
    CampaignDonationsRequested event,
    Emitter<CampaignDonationsState> emit,
  ) async {
    final current = state;
    final previous = current is CampaignDonationsLoaded ? current.result : null;

    if (!event.silent) emit(CampaignDonationsLoading());
    try {
      final result = await getDonationsUseCase(event.campaignId);
      emit(CampaignDonationsLoaded(result));
    } on Failure catch (failure) {
      emit(_failure(previous, failure.message));
    } catch (_) {
      emit(_failure(previous, 'Ocurrió un error inesperado'));
    } finally {
      final completer = event.completer;
      if (completer != null && !completer.isCompleted) completer.complete();
    }
  }

  CampaignDonationsState _failure(
    CampaignDonationsResult? previous,
    String message,
  ) => previous == null
      ? CampaignDonationsFailure(message)
      : CampaignDonationsRefreshFailure(previous, message);
}
