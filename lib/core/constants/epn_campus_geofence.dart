import 'package:latlong2/latlong.dart';

const String epnCampusBoundarySource =
    'OpenStreetMap way 31135336, Escuela Politécnica Nacional (EPN), '
    'retrieved from the OSM/Nominatim polygon data; ODbL 1.0.';
const double maxAcceptedGpsAccuracyMeters = 50;

const List<LatLng> epnCampusBoundary = [
  LatLng(-0.2111387, -78.4923210),
  LatLng(-0.2117010, -78.4919108),
  LatLng(-0.2119905, -78.4922099),
  LatLng(-0.2120039, -78.4921953),
  LatLng(-0.2120190, -78.4921743),
  LatLng(-0.2121089, -78.4920582),
  LatLng(-0.2121426, -78.4920139),
  LatLng(-0.2121731, -78.4919739),
  LatLng(-0.2123251, -78.4917815),
  LatLng(-0.2124349, -78.4914995),
  LatLng(-0.2124992, -78.4911919),
  LatLng(-0.2125413, -78.4906325),
  LatLng(-0.2125717, -78.4902921),
  LatLng(-0.2125989, -78.4898993),
  LatLng(-0.2126378, -78.4893390),
  LatLng(-0.2126310, -78.4891676),
  LatLng(-0.2125891, -78.4890615),
  LatLng(-0.2124488, -78.4889062),
  LatLng(-0.2123189, -78.4887405),
  LatLng(-0.2122385, -78.4886463),
  LatLng(-0.2119456, -78.4884546),
  LatLng(-0.2112817, -78.4881060),
  LatLng(-0.2090622, -78.4862273),
  LatLng(-0.2087988, -78.4865454),
  LatLng(-0.2085993, -78.4867766),
  LatLng(-0.2084579, -78.4866434),
  LatLng(-0.2083026, -78.4867714),
  LatLng(-0.2084689, -78.4868900),
  LatLng(-0.2086431, -78.4870762),
  LatLng(-0.2087727, -78.4872416),
  LatLng(-0.2091034, -78.4876781),
  LatLng(-0.2093082, -78.4879485),
  LatLng(-0.2094159, -78.4878803),
  LatLng(-0.2094987, -78.4879044),
  LatLng(-0.2095818, -78.4879983),
  LatLng(-0.2094262, -78.4880895),
  LatLng(-0.2092948, -78.4882343),
  LatLng(-0.2091565, -78.4884005),
  LatLng(-0.2094981, -78.4889704),
  LatLng(-0.2088444, -78.4893852),
  LatLng(-0.2088218, -78.4894070),
  LatLng(-0.2087999, -78.4894281),
  LatLng(-0.2094145, -78.4903470),
  LatLng(-0.2097933, -78.4904039),
  LatLng(-0.2107646, -78.4905255),
  LatLng(-0.2108430, -78.4905641),
  LatLng(-0.2109187, -78.4906303),
  LatLng(-0.2110011, -78.4907330),
  LatLng(-0.2110256, -78.4908231),
  LatLng(-0.2110044, -78.4911187),
  LatLng(-0.2109477, -78.4920836),
  LatLng(-0.2110084, -78.4921696),
];

bool isInsideEpnCampus(double latitude, double longitude) {
  if (!latitude.isFinite || !longitude.isFinite) return false;
  final point = LatLng(latitude, longitude);
  var inside = false;

  for (var index = 0; index < epnCampusBoundary.length; index++) {
    final start = epnCampusBoundary[index];
    final end = epnCampusBoundary[(index + 1) % epnCampusBoundary.length];

    if (_isOnSegment(point, start, end)) return true;

    if ((start.latitude > latitude) != (end.latitude > latitude)) {
      final crossingLongitude =
          (end.longitude - start.longitude) *
              (latitude - start.latitude) /
              (end.latitude - start.latitude) +
          start.longitude;
      if (longitude < crossingLongitude) inside = !inside;
    }
  }

  return inside;
}

bool _isOnSegment(LatLng point, LatLng start, LatLng end) {
  const tolerance = 1e-10;
  final crossProduct =
      (point.latitude - start.latitude) * (end.longitude - start.longitude) -
      (point.longitude - start.longitude) * (end.latitude - start.latitude);
  if (crossProduct.abs() > tolerance) return false;

  return point.latitude >=
          (start.latitude < end.latitude ? start.latitude : end.latitude) -
              tolerance &&
      point.latitude <=
          (start.latitude > end.latitude ? start.latitude : end.latitude) +
              tolerance &&
      point.longitude >=
          (start.longitude < end.longitude ? start.longitude : end.longitude) -
              tolerance &&
      point.longitude <=
          (start.longitude > end.longitude ? start.longitude : end.longitude) +
              tolerance;
}
