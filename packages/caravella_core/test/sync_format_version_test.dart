import 'package:caravella_core/caravella_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// A newer app may add fields this one would drop: its sync data is refused
/// instead of stored with losses and sent back without them.
void main() {
  Map<String, dynamic> delta({Object? schema}) => {
    'schema': ?schema,
    'device_id': 'peer',
    'device_name': 'Pixel 9',
    'timestamp': 1,
    'groups': <Map<String, dynamic>>[],
    'deleted_groups': <Map<String, dynamic>>[],
  };

  group('device-to-device delta', () {
    test('this app reads up to version 4 and writes 3 only when needed', () {
      expect(DeltaBuilder.schemaVersion, 4);
      Map<String, dynamic> group({Object? sharedWith}) => {
        'expenses': [
          {'id': 'e', 'sharedWith': ?sharedWith},
        ],
      };
      expect(DeltaBuilder.schemaFor([group()]), 2);
      expect(
        DeltaBuilder.schemaFor([
          group(),
          group(sharedWith: ['luca']),
        ]),
        3,
        reason: 'an expense for only some people (#733)',
      );
    });

    test('a version 3 delta is read', () {
      expect(DeltaBuilder.parseDelta(delta(schema: 3)), isNotNull);
    });

    test('a version 4 delta (money in, #877) is read', () {
      expect(DeltaBuilder.parseDelta(delta(schema: 4)), isNotNull);
    });

    test('a delta without a version (2.4.0) is read as version 1', () {
      expect(DeltaBuilder.parseDelta(delta()), isNotNull);
    });

    test('a version 1 delta is read', () {
      expect(DeltaBuilder.parseDelta(delta(schema: 1)), isNotNull);
    });

    test('a version 2 delta is read', () {
      expect(DeltaBuilder.parseDelta(delta(schema: 2)), isNotNull);
    });

    test('a delta from a newer app is refused', () {
      expect(
        () => DeltaBuilder.parseDelta(delta(schema: 5)),
        throwsA(
          isA<NewerFormatException>().having((e) => e.version, 'version', 5),
        ),
      );
    });

    test('a version that is not a number is malformed', () {
      expect(
        () => DeltaBuilder.parseDelta(delta(schema: 'two')),
        throwsFormatException,
      );
    });
  });
}
