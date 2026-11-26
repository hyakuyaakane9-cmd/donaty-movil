import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/features/donation_admin/data/datasources/donation_admin_remote_datasource.dart';
import 'package:donaty_movil/features/donation_admin/data/repositories/donation_admin_repository_impl.dart';
import 'package:donaty_movil/features/donation_admin/domain/repositories/donation_admin_repository.dart';
import 'package:donaty_movil/features/donation_admin/domain/usecases/donation_admin_usecases.dart';
import 'package:donaty_movil/features/donation_admin/presentation/bloc/admin_donations_bloc.dart';

void initDonationAdminDependencies() {
  sl.registerLazySingleton(
    () => DonationAdminRemoteDataSource(sl<DioClient>().dio),
  );
  sl.registerLazySingleton<DonationAdminRepository>(
    () => DonationAdminRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => GetAdminDonationsUseCase(sl()));
  sl.registerLazySingleton(() => GetAssignableCollectorsUseCase(sl()));
  sl.registerLazySingleton(() => AssignDonationUseCase(sl()));
  sl.registerFactory(
    () => AdminDonationsBloc(getDonationsUseCase: sl(), assignUseCase: sl()),
  );
}
