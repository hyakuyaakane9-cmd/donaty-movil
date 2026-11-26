import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:local_auth/local_auth.dart';
import 'package:donaty_movil/core/biometric/biometric_service.dart';
import 'package:donaty_movil/core/di/campaign_admin_injection.dart';
import 'package:donaty_movil/core/google/google_sign_in_service.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/core/location/collector_location_tracking_service.dart';
import 'package:donaty_movil/core/notifications/push_notification_service.dart';
import 'package:donaty_movil/features/notifications/data/notification_remote_data_source.dart';
import 'package:donaty_movil/core/storage/token_storage.dart';
import 'package:donaty_movil/core/storage/offline_store.dart';
import 'package:donaty_movil/core/session/session_activity_service.dart';
import 'package:donaty_movil/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:donaty_movil/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:donaty_movil/features/auth/domain/repositories/auth_repository.dart';
import 'package:donaty_movil/features/auth/domain/usecases/biometric_login_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/confirm_email_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/forgot_password_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/google_login_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/login_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/register_usecase.dart';
import 'package:donaty_movil/features/auth/domain/usecases/reset_password_usecases.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/confirm_email_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/forgot_password_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/register_bloc.dart';
import 'package:donaty_movil/features/auth/presentation/bloc/reset_password_bloc.dart';
import 'package:donaty_movil/features/campaigns/data/datasources/campaign_remote_datasource.dart';
import 'package:donaty_movil/features/campaigns/data/repositories/campaign_repository_impl.dart';
import 'package:donaty_movil/features/campaigns/domain/repositories/campaign_repository.dart';
import 'package:donaty_movil/features/campaigns/domain/usecases/campaign_usecases.dart';
import 'package:donaty_movil/features/campaigns/presentation/bloc/campaigns_bloc.dart';
import 'package:donaty_movil/features/chat/data/chat_remote_data_source.dart';
import 'package:donaty_movil/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:donaty_movil/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:donaty_movil/features/profile/domain/repositories/profile_repository.dart';
import 'package:donaty_movil/features/profile/domain/usecases/profile_usecases.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/change_password_bloc.dart';
import 'package:donaty_movil/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:donaty_movil/features/users/data/datasources/user_admin_remote_datasource.dart';
import 'package:donaty_movil/features/users/data/repositories/user_admin_repository_impl.dart';
import 'package:donaty_movil/features/users/domain/repositories/user_admin_repository.dart';
import 'package:donaty_movil/features/users/domain/usecases/user_admin_usecases.dart';
import 'package:donaty_movil/features/users/presentation/bloc/users_bloc.dart';
import 'package:donaty_movil/core/di/donation_injection.dart';
import 'package:donaty_movil/core/di/donation_admin_injection.dart';
import 'package:donaty_movil/core/di/qr_injection.dart';
import 'package:donaty_movil/features/statistics/data/datasources/statistics_remote_datasource.dart';
import 'package:donaty_movil/features/statistics/data/repositories/statistics_repository_impl.dart';
import 'package:donaty_movil/features/statistics/domain/repositories/statistics_repository.dart';
import 'package:donaty_movil/features/statistics/domain/usecases/statistics_usecases.dart';
import 'package:donaty_movil/features/statistics/presentation/bloc/statistics_bloc.dart';
import 'package:donaty_movil/features/admin_history/data/datasources/admin_history_remote_datasource.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // Core
  sl.registerLazySingleton(() => const FlutterSecureStorage());
  sl.registerLazySingleton(() => TokenStorage(sl()));
  sl.registerLazySingleton(() => OfflineStore(sl()));
  sl.registerLazySingleton(
    () => AdminHistoryRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton(() => SessionActivityService(sl<TokenStorage>()));
  sl.registerLazySingleton(() => DioClient(sl(), offlineStore: sl()));
  sl.registerLazySingleton(() => CollectorLocationTrackingService(sl()));
  sl.registerLazySingleton(() => PushNotificationService(sl<DioClient>().dio));
  sl.registerLazySingleton(
    () => NotificationRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton(
    () => ChatRemoteDataSource(
      dio: sl<DioClient>().dio,
      tokenStorage: sl<TokenStorage>(),
    ),
  );
  sl.registerLazySingleton(() => LocalAuthentication());
  sl.registerLazySingleton(() => BiometricService(sl(), sl(), sl()));
  sl.registerLazySingleton(() => GoogleSignInService());

  // Auth
  sl.registerLazySingleton(() => AuthRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl(), sl(), sl()),
  );
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => RegisterUseCase(sl()));
  sl.registerLazySingleton(() => ResendConfirmationUseCase(sl()));
  sl.registerLazySingleton(() => GoogleLoginUseCase(sl(), sl()));
  sl.registerLazySingleton(() => BiometricLoginUseCase(sl(), sl()));
  sl.registerLazySingleton(() => ForgotPasswordUseCase(sl()));
  sl.registerLazySingleton(() => ConfirmEmailUseCase(sl()));
  sl.registerLazySingleton(() => ValidateResetTokenUseCase(sl()));
  sl.registerLazySingleton(() => ResetPasswordUseCase(sl()));
  sl.registerFactory(
    () => AuthBloc(
      loginUseCase: sl(),
      googleLoginUseCase: sl(),
      biometricLoginUseCase: sl(),
    ),
  );
  sl.registerFactory(() => RegisterBloc(sl(), sl()));
  sl.registerFactory(() => ForgotPasswordBloc(sl()));
  sl.registerFactory(() => ConfirmEmailBloc(sl()));
  sl.registerFactory(
    () => ResetPasswordBloc(
      validateTokenUseCase: sl(),
      resetPasswordUseCase: sl(),
    ),
  );

  // Profile
  sl.registerLazySingleton(() => ProfileRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetProfileUseCase(sl()));
  sl.registerLazySingleton(() => UpdateProfileUseCase(sl()));
  sl.registerLazySingleton(() => ChangePasswordUseCase(sl()));
  sl.registerFactory(
    () => ProfileBloc(getProfileUseCase: sl(), updateProfileUseCase: sl()),
  );
  sl.registerFactory(() => ChangePasswordBloc(sl()));

  // Campaigns
  sl.registerLazySingleton(() => CampaignRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton<CampaignRepository>(
    () => CampaignRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetCampaignsUseCase(sl()));
  sl.registerLazySingleton(() => GetCollectorCampaignHistoryUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignHistoryUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignDeliveryReadinessUseCase(sl()));
  sl.registerLazySingleton(() => RegisterCampaignDeliveryUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignDeliveryUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignClassificationsUseCase(sl()));
  sl.registerFactory(
    () => CampaignsBloc(sl(), getCampaignHistoryUseCase: sl()),
  );

  // Users (administrador)
  sl.registerLazySingleton(
    () => UserAdminRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton<UserAdminRepository>(
    () => UserAdminRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetManagedUsersUseCase(sl()));
  sl.registerLazySingleton(() => SearchCollectorsUseCase(sl()));
  sl.registerLazySingleton(() => SetUserActiveUseCase(sl()));
  sl.registerLazySingleton(() => DecideCollectorUseCase(sl()));
  sl.registerLazySingleton(() => UpdateManagedUserUseCase(sl()));
  sl.registerFactory(
    () => UsersBloc(
      getUsersUseCase: sl(),
      setActiveUseCase: sl(),
      decideCollectorUseCase: sl(),
      updateUserUseCase: sl(),
    ),
  );

  initCampaignAdminDependencies();
  initDonationDependencies();
  initDonationAdminDependencies();
  initQrDependencies();

  sl.registerLazySingleton(
    () => StatisticsRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton<StatisticsRepository>(
    () => StatisticsRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetGeneralStatisticsUseCase(sl()));
  sl.registerLazySingleton(() => GetCampaignStatisticsUseCase(sl()));
  sl.registerFactory(() => StatisticsBloc(getGeneral: sl(), getCampaign: sl()));
}
