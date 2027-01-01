import 'package:flutter_test/flutter_test.dart';
import 'package:upsi_campus_navigation/features/nearby/location_service.dart';

void main() {
  final now = DateTime.now();
  const here = (latitude: 3.6841837, longitude: 101.5248944);
  const elsewhere = (latitude: 37.42, longitude: -122.08);
  test(
    'Reject cached, coarse and invalid fixes before choosing an origin',
    () async {
      final result = await LocationService.firstReliable(
        Stream.fromIterable([
          LocationFix(
            elsewhere,
            time: now.subtract(const Duration(minutes: 2)),
            accuracy: 5,
          ),
          LocationFix(elsewhere, time: now, accuracy: 200),
          LocationFix(elsewhere, time: now, accuracy: 0),
          LocationFix(here, time: now, accuracy: 5),
        ]),
      );
      expect(result.coordinates, here);
      expect(result.time, now);
      expect(result.accuracy, 5);
    },
  );
  test('An unusable GPS stream never supplies a fallback pin', () async {
    await expectLater(
      LocationService.firstReliable(
        Stream.value(LocationFix(elsewhere, time: now, accuracy: 150)),
      ),
      throwsA(LocationProblem.unavailable),
    );
  });
  test('Live tracking rejects missing, future or out of range readings', () {
    expect(
      LocationFix(here, time: now, accuracy: double.nan).usable(now),
      isFalse,
    );
    expect(
      LocationFix(
        here,
        time: now.add(const Duration(seconds: 30)),
        accuracy: 3,
      ).usable(now),
      isFalse,
    );
    expect(
      LocationFix(
        (latitude: 0.0, longitude: 0.0),
        time: now,
        accuracy: 3,
      ).usable(now),
      isFalse,
    );
    expect(LocationFix(here, time: now, accuracy: 21).usable(now), isFalse);
    expect(LocationFix(here, time: now, accuracy: 8).usable(now), isTrue);
  });
}
