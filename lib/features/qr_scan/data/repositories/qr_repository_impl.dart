import 'package:donaty_movil/features/qr_scan/data/datasources/qr_remote_datasource.dart';
import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';
import 'package:donaty_movil/features/qr_scan/domain/repositories/qr_repository.dart';

class QrRepositoryImpl implements QrRepository {
  final QrRemoteDataSource remote;

  QrRepositoryImpl(this.remote);

  @override
  Future<ScannedDonation> lookup(String code) => remote.lookup(code);
}
