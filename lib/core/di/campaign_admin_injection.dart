import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/features/campaign_admin/data/datasources/campaign_admin_remote_datasource.dart';
import 'package:donaty_movil/features/campaign_admin/data/repositories/campaign_admin_repository_impl.dart';
import 'package:donaty_movil/features/campaign_admin/domain/repositories/campaign_admin_repository.dart';
import 'package:donaty_movil/features/campaign_admin/domain/usecases/campaign_admin_usecases.dart';
import 'package:donaty_movil/features/campaign_admin/presentation/bloc/campaign_admin_bloc.dart';

void initCampaignAdminDependencies() {
  sl.registerLazySingleton(
    () => CampaignAdminRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton<CampaignAdminRepository>(
    () => CampaignAdminRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetAdminCampaignsUseCase(sl()));
  sl.registerLazySingleton(() => SaveCampaignUseCase(sl()));
  sl.registerLazySingleton(() => SetCampaignActiveUseCase(sl()));
  sl.registerLazySingleton(() => SetCampaignStatusUseCase(sl()));
  sl.registerLazySingleton(() => DeleteCampaignUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignDonationsUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignCollectionPointsUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignCollectorPointRolesUseCase(sl()));
  sl.registerFactory(
    () => CampaignAdminBloc(
      getCampaignsUseCase: sl(),
      saveCampaignUseCase: sl(),
      setActiveUseCase: sl(),
      setStatusUseCase: sl(),
      deleteCampaignUseCase: sl(),
    ),
  );
}
