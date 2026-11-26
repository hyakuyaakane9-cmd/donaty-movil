import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';

import 'package:donaty_movil/features/donations/data/datasources/donation_remote_datasource.dart';
import 'package:donaty_movil/features/donations/data/datasources/donation_category_remote_datasource.dart';
import 'package:donaty_movil/features/donations/data/repositories/donation_repository_impl.dart';
import 'package:donaty_movil/features/donations/data/repositories/donation_category_repository_impl.dart';

import 'package:donaty_movil/features/donations/domain/repositories/donation_repository.dart';
import 'package:donaty_movil/features/donations/domain/repositories/donation_category_repository.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_usecases.dart';
import 'package:donaty_movil/features/donations/domain/usecases/donation_category_usecase.dart';

import 'package:donaty_movil/features/donations/presentation/bloc/collector_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donor_donations_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donation_categories_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/donation_category_admin_bloc.dart';
import 'package:donaty_movil/features/donations/presentation/bloc/category_donations_bloc.dart';

void initDonationDependencies() {
  // Data source
  sl.registerLazySingleton<DonationRemoteDataSource>(
    () => DonationRemoteDataSource(sl<DioClient>().dio),
  );

  // Repository
  sl.registerLazySingleton<DonationRepository>(
    () => DonationRepositoryImpl(sl<DonationRemoteDataSource>()),
  );

  sl.registerLazySingleton<DonationCategoryRemoteDataSource>(
    () => DonationCategoryRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton<DonationCategoryRepository>(
    () =>
        DonationCategoryRepositoryImpl(sl<DonationCategoryRemoteDataSource>()),
  );
  sl.registerLazySingleton<GetDonationCategoriesUseCase>(
    () => GetDonationCategoriesUseCase(sl<DonationCategoryRepository>()),
  );
  sl.registerLazySingleton<GetCampaignDonationCategoriesUseCase>(
    () =>
        GetCampaignDonationCategoriesUseCase(sl<DonationCategoryRepository>()),
  );
  sl.registerLazySingleton<CreateDonationCategoryUseCase>(
    () => CreateDonationCategoryUseCase(sl<DonationCategoryRepository>()),
  );
  sl.registerLazySingleton<SetDonationCategoryActiveUseCase>(
    () => SetDonationCategoryActiveUseCase(sl<DonationCategoryRepository>()),
  );
  sl.registerLazySingleton<UpdateDonationCategoryUseCase>(
    () => UpdateDonationCategoryUseCase(sl<DonationCategoryRepository>()),
  );
  sl.registerLazySingleton<DeleteDonationCategoryUseCase>(
    () => DeleteDonationCategoryUseCase(sl<DonationCategoryRepository>()),
  );
  sl.registerLazySingleton<GetCategoryDonationsUseCase>(
    () => GetCategoryDonationsUseCase(sl<DonationCategoryRepository>()),
  );
  sl.registerFactory<DonationCategoriesBloc>(
    () => DonationCategoriesBloc(sl<GetDonationCategoriesUseCase>()),
  );
  sl.registerFactory<DonationCategoryAdminBloc>(
    () => DonationCategoryAdminBloc(
      createCategory: sl<CreateDonationCategoryUseCase>(),
      setCategoryActive: sl<SetDonationCategoryActiveUseCase>(),
      updateCategory: sl<UpdateDonationCategoryUseCase>(),
      deleteCategory: sl<DeleteDonationCategoryUseCase>(),
      getCampaignCategories: sl<GetCampaignDonationCategoriesUseCase>(),
    ),
  );
  sl.registerFactory<CategoryDonationsBloc>(
    () => CategoryDonationsBloc(sl<GetCategoryDonationsUseCase>()),
  );

  // Donor use cases
  sl.registerLazySingleton<GetMyDonationsUseCase>(
    () => GetMyDonationsUseCase(sl<DonationRepository>()),
  );

  sl.registerLazySingleton<SaveDonationUseCase>(
    () => SaveDonationUseCase(sl<DonationRepository>()),
  );

  sl.registerLazySingleton<AnalyzeDonationImageUseCase>(
    () => AnalyzeDonationImageUseCase(sl<DonationRepository>()),
  );

  sl.registerLazySingleton<DeleteDonationUseCase>(
    () => DeleteDonationUseCase(sl<DonationRepository>()),
  );

  // Collector use cases
  sl.registerLazySingleton<GetCollectorDonationsUseCase>(
    () => GetCollectorDonationsUseCase(sl<DonationRepository>()),
  );
  sl.registerLazySingleton<GetDonationByIdUseCase>(
    () => GetDonationByIdUseCase(sl<DonationRepository>()),
  );
  sl.registerLazySingleton<GetCampaignCollectorHistoryUseCase>(
    () => GetCampaignCollectorHistoryUseCase(sl<DonationRepository>()),
  );

  sl.registerLazySingleton<RunCollectorActionUseCase>(
    () => RunCollectorActionUseCase(sl<DonationRepository>()),
  );

  // Register a donation for an external donor.
  // This use case must exist in donation_usecases.dart.
  sl.registerLazySingleton<RegisterExternalDonationUseCase>(
    () => RegisterExternalDonationUseCase(sl<DonationRepository>()),
  );

  // Donor BLoC
  sl.registerFactory<DonorDonationsBloc>(
    () => DonorDonationsBloc(
      getMyUseCase: sl<GetMyDonationsUseCase>(),
      saveUseCase: sl<SaveDonationUseCase>(),
      deleteUseCase: sl<DeleteDonationUseCase>(),
    ),
  );

  // Collector BLoC
  sl.registerFactory<CollectorDonationsBloc>(
    () => CollectorDonationsBloc(
      getUseCase: sl<GetCollectorDonationsUseCase>(),
      actionUseCase: sl<RunCollectorActionUseCase>(),
    ),
  );
}
