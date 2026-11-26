import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';
import 'package:donaty_movil/features/qr_scan/domain/repositories/qr_repository.dart';

class ScanDonationQrUseCase {
  final QrRepository repository;

  ScanDonationQrUseCase(this.repository);

  Future<ScannedDonation> call(String code) => repository.lookup(code);
}
