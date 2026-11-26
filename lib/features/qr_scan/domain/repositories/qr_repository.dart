import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';

abstract class QrRepository {
  Future<ScannedDonation> lookup(String code);
}
