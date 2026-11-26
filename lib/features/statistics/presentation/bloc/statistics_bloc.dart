import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/features/statistics/domain/entities/statistics.dart';
import 'package:donaty_movil/features/statistics/domain/usecases/statistics_usecases.dart';

abstract class StatisticsEvent extends Equatable {
  const StatisticsEvent();
  @override
  List<Object?> get props => [];
}

class LoadGeneralStatistics extends StatisticsEvent {
  final String period;
  const LoadGeneralStatistics([this.period = 'all']);
  @override
  List<Object?> get props => [period];
}

class LoadCampaignStatistics extends StatisticsEvent {
  final String campaignId;
  final String period;
  const LoadCampaignStatistics(this.campaignId, [this.period = 'all']);
  @override
  List<Object?> get props => [campaignId, period];
}

abstract class StatisticsState extends Equatable {
  const StatisticsState();
  @override
  List<Object?> get props => [];
}

class StatisticsInitial extends StatisticsState {}

class StatisticsLoading extends StatisticsState {}

class GeneralStatisticsLoaded extends StatisticsState {
  final GeneralStatistics data;
  final String period;
  const GeneralStatisticsLoaded(this.data, this.period);
  @override
  List<Object?> get props => [data, period];
}

class CampaignStatisticsLoaded extends StatisticsState {
  final CampaignStatistics data;
  final String period;
  const CampaignStatisticsLoaded(this.data, this.period);
  @override
  List<Object?> get props => [data, period];
}

class StatisticsFailure extends StatisticsState {
  final String message;
  const StatisticsFailure(this.message);
  @override
  List<Object?> get props => [message];
}

class StatisticsBloc extends Bloc<StatisticsEvent, StatisticsState> {
  final GetGeneralStatisticsUseCase getGeneral;
  final GetCampaignStatisticsUseCase getCampaign;

  StatisticsBloc({required this.getGeneral, required this.getCampaign})
    : super(StatisticsInitial()) {
    on<LoadGeneralStatistics>((event, emit) async {
      emit(StatisticsLoading());
      try {
        emit(
          GeneralStatisticsLoaded(await getGeneral(event.period), event.period),
        );
      } catch (error) {
        emit(StatisticsFailure('$error'.replaceFirst('Exception: ', '')));
      }
    });
    on<LoadCampaignStatistics>((event, emit) async {
      emit(StatisticsLoading());
      try {
        emit(
          CampaignStatisticsLoaded(
            await getCampaign(event.campaignId, event.period),
            event.period,
          ),
        );
      } catch (error) {
        emit(StatisticsFailure('$error'.replaceFirst('Exception: ', '')));
      }
    });
  }
}
