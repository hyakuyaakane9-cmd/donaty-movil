import 'package:flutter_test/flutter_test.dart';
import 'package:donaty_movil/core/constants/epn_campus_geofence.dart';

void main() {
  test('campus boundary includes the reference coordinate', () {
    expect(isInsideEpnCampus(-0.210145, -78.488712), isTrue);
    expect(epnCampusBoundary, hasLength(52));
  });

  test('campus boundary excludes a location outside the campus', () {
    expect(isInsideEpnCampus(-0.1807, -78.4678), isFalse);
    expect(isInsideEpnCampus(0, 0), isFalse);
  });

  test('points on the perimeter are considered inside', () {
    final vertex = epnCampusBoundary.first;
    expect(isInsideEpnCampus(vertex.latitude, vertex.longitude), isTrue);

    final next = epnCampusBoundary[1];
    expect(
      isInsideEpnCampus(
        (vertex.latitude + next.latitude) / 2,
        (vertex.longitude + next.longitude) / 2,
      ),
      isTrue,
    );
  });

  test('non-finite coordinates are outside', () {
    expect(isInsideEpnCampus(double.nan, -78.488712), isFalse);
    expect(isInsideEpnCampus(-0.210145, double.infinity), isFalse);
  });
}
