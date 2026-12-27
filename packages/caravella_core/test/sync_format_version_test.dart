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
    test('this app reads up to version 5 and writes more only when needed', () {
      expect(DeltaBuilder.schemaVersion, 5);
      Map<String, dynamic> group({
        Object? sharedWith,
        Object? split,
        Object? payers,
        double amount = 1,
      }) => {
        'expenses': [
          {
            'id': 'e',
            'amount': amount,
            'sharedWith': ?sharedWith,
            'split': ?split,
            'payers': ?payers,
          },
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
      expect(DeltaBuilder.schemaFor([group(amount: -1)]), 4);
      expect(
        DeltaBuilder.schemaFor([
          group(amount: -1),
          group(split: {'mode': 'shares'}),
        ]),
        5,
        reason: 'unequal parts (#878)',
      );
      expect(
        DeltaBuilder.schemaFor([
          group(payers: {'anna': 1, 'luca': 1}),
        ]),
        5,
        reason: 'several payers (#879)',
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
        () => DeltaBuilder.parseDelta(delta(schema: 6)),
        throwsA(
          isA<NewerFormatException>().having((e) => e.version, 'version', 6),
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
