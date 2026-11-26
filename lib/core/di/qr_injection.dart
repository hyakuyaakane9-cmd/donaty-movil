import 'package:donaty_movil/core/di/injection.dart';
import 'package:donaty_movil/core/network/dio_client.dart';
import 'package:donaty_movil/features/qr_scan/data/datasources/qr_remote_datasource.dart';
import 'package:donaty_movil/features/qr_scan/data/repositories/qr_repository_impl.dart';
import 'package:donaty_movil/features/qr_scan/domain/repositories/qr_repository.dart';
import 'package:donaty_movil/features/qr_scan/domain/usecases/scan_donation_qr_usecase.dart';
import 'package:donaty_movil/features/qr_scan/presentation/bloc/qr_scan_bloc.dart';

void initQrDependencies() {
  sl.registerLazySingleton(() => QrRemoteDataSource(sl<DioClient>().dio));
  sl.registerLazySingleton<QrRepository>(() => QrRepositoryImpl(sl()));
  sl.registerLazySingleton(() => ScanDonationQrUseCase(sl()));
  sl.registerFactory(() => QrScanBloc(sl()));
}
