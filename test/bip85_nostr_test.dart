import 'dart:typed_data';

import 'package:bip85_entropy/bip85_entropy.dart';
import 'package:convert/convert.dart';
import 'package:test/test.dart';

import '_test_values.dart';

void main() {
  group('BIP85 Nostr (application 9000)', () {
    const application = NostrApplication();

    group('BIP85 spec test vectors', () {
      // Each row mirrors a vector from
      // https://github.com/bitcoin/bips/blob/master/bip-0085.mediawiki#nostr
      const vectors = [
        (
          identity: 1,
          accountIndex: 1,
          entropy: TestValues.nostr_1_1_entropy,
          nsec: TestValues.nostr_1_1_nsec,
        ),
        (
          identity: 1,
          accountIndex: 2,
          entropy: TestValues.nostr_1_2_entropy,
          nsec: TestValues.nostr_1_2_nsec,
        ),
        (
          identity: 2,
          accountIndex: 1,
          entropy: TestValues.nostr_2_1_entropy,
          nsec: TestValues.nostr_2_1_nsec,
        ),
      ];

      for (final v in vectors) {
        test('identity=${v.identity}, account=${v.accountIndex}', () {
          final nsec = Bip85Entropy.deriveNostr(
            xprvBase58: TestValues.masterKey,
            identity: v.identity,
            accountIndex: v.accountIndex,
          );
          expect(nsec, v.nsec);

          final keyBytes = Bip85Entropy.derive(
            xprvBase58: TestValues.masterKey,
            application: application,
            path: "${v.identity}'/${v.accountIndex}'",
          ).sublist(0, 32);
          expect(hex.encode(keyBytes), v.entropy);
        });
      }
    });

    group('Path routing', () {
      const identity = 1;
      const accountIndex = 1;

      test('Nsec from full path', () {
        final nsec = Bip85Entropy.deriveFromRawPath(
          xprvBase58: TestValues.masterKey,
          path:
              "${Bip85Entropy.pathPrefix}/${application.number}'/$identity'/$accountIndex'",
        );
        expect(nsec, TestValues.nostr_1_1_nsec);
      });

      test('Nsec from partial path', () {
        final nsec = Bip85Entropy.deriveFromRawPath(
          xprvBase58: TestValues.masterKey,
          path: "${application.number}'/$identity'/$accountIndex'",
        );
        expect(nsec, TestValues.nostr_1_1_nsec);
      });

      test('Nsec via deriveFromHardenedPath matches deriveFromRawPath', () {
        const path = "m/83696968'/9000'/1'/1'";
        final hardenedPath = Bip85HardenedPath(path);
        final fromRaw = Bip85Entropy.deriveFromRawPath(
          xprvBase58: TestValues.masterKey,
          path: path,
        );
        final fromHardened = Bip85Entropy.deriveFromHardenedPath(
          xprvBase58: TestValues.masterKey,
          path: hardenedPath,
        );
        expect(fromRaw, equals(fromHardened));
        expect(fromRaw, equals(TestValues.nostr_1_1_nsec));
      });
    });

    group('Application registry', () {
      test('Bip85Application.fromNumber(9000) returns NostrApplication', () {
        expect(Bip85Application.fromNumber(9000), isA<NostrApplication>());
      });

      test('Bip85Application.fromPath recognises Nostr paths', () {
        expect(
          Bip85Application.fromPath("${Bip85Entropy.pathPrefix}/9000'/1'/1'"),
          isA<NostrApplication>(),
        );
        expect(
          Bip85Application.fromPath("9000'/2'/1'"),
          isA<NostrApplication>(),
        );
      });

      test('9000 is reserved against CustomApplication.fromNumber', () {
        expect(
          () => CustomApplication.fromNumber(9000),
          throwsA(isA<Bip85ApplicationException>()),
        );
      });
    });

    group('nsec output format', () {
      test('Length is always 63 characters with "nsec1" prefix', () {
        final nsec = Bip85Entropy.deriveNostr(
          xprvBase58: TestValues.masterKey,
          identity: 1,
          accountIndex: 1,
        );
        expect(nsec.length, 63);
        expect(nsec.startsWith('nsec1'), isTrue);
        expect(nsec, equals(nsec.toLowerCase()));
      });
    });

    group('Bip85Entropy.nsecEncode', () {
      test('Encodes a known 32-byte key to its canonical nsec', () {
        final keyBytes = Uint8List.fromList(
          hex.decode(TestValues.nostr_1_1_entropy),
        );
        expect(Bip85Entropy.nsecEncode(keyBytes), TestValues.nostr_1_1_nsec);
      });

      test('Rejects wrong-length input', () {
        expect(
          () => Bip85Entropy.nsecEncode(Uint8List(31)),
          throwsA(isA<Bip85Exception>()),
        );
        expect(
          () => Bip85Entropy.nsecEncode(Uint8List(33)),
          throwsA(isA<Bip85Exception>()),
        );
        expect(
          () => Bip85Entropy.nsecEncode(Uint8List(0)),
          throwsA(isA<Bip85Exception>()),
        );
      });
    });

    group('Boundary / edge inputs', () {
      test('Reserved zero indices still derive without error', () {
        // The spec marks identity/account 0 as reserved but not invalid;
        // bipsea allows them. Mirror that contract.
        final keys = <String>{};
        for (final pair in const [
          [0, 0],
          [0, 1],
          [1, 0],
          [1, 1],
        ]) {
          final nsec = Bip85Entropy.deriveNostr(
            xprvBase58: TestValues.masterKey,
            identity: pair[0],
            accountIndex: pair[1],
          );
          expect(nsec.startsWith('nsec1'), isTrue);
          keys.add(nsec);
        }
        // Every distinct (identity, account) pair must produce a distinct key.
        expect(keys.length, 4);
      });

      test('Max hardened-range index (2147483647) is accepted', () {
        const maxHardened = 0x7FFFFFFF;
        final nsec = Bip85Entropy.deriveNostr(
          xprvBase58: TestValues.masterKey,
          identity: maxHardened,
          accountIndex: maxHardened,
        );
        expect(nsec.length, 63);
        expect(nsec.startsWith('nsec1'), isTrue);
      });
    });
  });
}
