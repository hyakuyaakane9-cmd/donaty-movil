import 'package:flutter/foundation.dart';

const _donatyEnvironment = String.fromEnvironment(
  'DONATY_ENV',
  defaultValue: '',
);
const _enableGpsSimulatorForRelease = bool.fromEnvironment(
  'DONATY_ENABLE_GPS_SIMULATOR',
);
const _developmentBuild =
    _donatyEnvironment == 'development' ||
    (_donatyEnvironment == '' && kDebugMode);

const gpsSimulatorEnabled =
    _developmentBuild && (kDebugMode || _enableGpsSimulatorForRelease);
