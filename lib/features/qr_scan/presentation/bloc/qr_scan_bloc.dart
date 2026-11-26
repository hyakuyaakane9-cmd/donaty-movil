import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:donaty_movil/core/error/failures.dart';
import 'package:donaty_movil/features/qr_scan/domain/entities/scanned_donation.dart';
import 'package:donaty_movil/features/qr_scan/domain/qr_failures.dart';
import 'package:donaty_movil/features/qr_scan/domain/usecases/scan_donation_qr_usecase.dart';

// ---------- Eventos ----------
abstract class QrScanEvent extends Equatable {
  const QrScanEvent();
  @override
  List<Object?> get props => [];
}

class QrCodeScanned extends QrScanEvent {
  final String code;
  const QrCodeScanned(this.code);

  @override
  List<Object?> get props => [code];
}

/// Vuelve al estado inicial para escanear de nuevo.
class QrScanReset extends QrScanEvent {
  const QrScanReset();
}

// ---------- Estados ----------
abstract class QrScanState extends Equatable {
  const QrScanState();
  @override
  List<Object?> get props => [];
}

class QrScanIdle extends QrScanState {}

class QrScanLooking extends QrScanState {}

class QrScanFound extends QrScanState {
  final ScannedDonation donation;
  final int stamp;

  QrScanFound(this.donation) : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [donation, stamp];
}

enum QrIssue { invalid, notFound, forbidden, service }

class QrScanRejected extends QrScanState {
  final QrIssue issue;
  final String message;
  final int stamp;

  QrScanRejected(this.issue, this.message)
    : stamp = DateTime.now().microsecondsSinceEpoch;

  @override
  List<Object?> get props => [issue, message, stamp];
}

// ---------- Bloc ----------
class QrScanBloc extends Bloc<QrScanEvent, QrScanState> {
  final ScanDonationQrUseCase scanUseCase;

  QrScanBloc(this.scanUseCase) : super(QrScanIdle()) {
    on<QrCodeScanned>(_onScanned);
    on<QrScanReset>((event, emit) => emit(QrScanIdle()));
  }

  Future<void> _onScanned(
    QrCodeScanned event,
    Emitter<QrScanState> emit,
  ) async {
    if (state is QrScanLooking) return;

    final code = event.code.trim();
    if (code.isEmpty || code.length > 500) {
      emit(
        QrScanRejected(
          QrIssue.invalid,
          'El código QR no es válido: no corresponde a una donación de Donaty',
        ),
      );
      return;
    }

    emit(QrScanLooking());
    try {
      final donation = await scanUseCase(code);
      emit(QrScanFound(donation));
    } on QrInvalidFailure catch (f) {
      emit(QrScanRejected(QrIssue.invalid, f.message));
    } on QrNotFoundFailure catch (f) {
      emit(QrScanRejected(QrIssue.notFound, f.message));
    } on QrForbiddenFailure catch (f) {
      emit(QrScanRejected(QrIssue.forbidden, f.message));
    } on Failure catch (f) {
      emit(QrScanRejected(QrIssue.service, f.message));
    } catch (_) {
      emit(QrScanRejected(QrIssue.service, 'Ocurrió un error inesperado'));
    }
  }
}
