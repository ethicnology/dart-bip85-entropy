import 'dart:typed_data';

import 'package:bip85_entropy/bip85_entropy.dart';
import 'package:convert/convert.dart';
import 'package:nostr/nostr.dart';

/// Derives a Nostr private key using BIP85 (application 9000').
///
/// Path: `m/83696968'/9000'/{identity}'/{accountIndex}'`.
///
/// Returns the 32-byte private key encoded as an `nsec` Bech32 string per NIP19.
///
/// Per the spec, `identity = 0` is reserved for future protocol use and
/// `accountIndex = 0` is reserved across all identities for key management;
/// usable keys start at `identity >= 1` and `accountIndex >= 1`. This function
/// will still derive zero-indexed children — enforcing the convention is the
/// caller's responsibility.
String deriveNostr({
  required String xprvBase58,
  required int identity,
  required int accountIndex,
}) {
  try {
    final entropy = Bip85Entropy.derive(
      xprvBase58: xprvBase58,
      application: NostrApplication(),
      path: "$identity'/$accountIndex'",
    );
    final keyBytes = entropy.sublist(0, 32);
    return nsecEncode(keyBytes);
  } catch (e) {
    throw Bip85Exception('Failed to derive Nostr key: $e');
  }
}

/// Encodes a 32-byte Nostr private key as a Bech32 `nsec` string per NIP19.
///
/// Throws [Bip85Exception] if [keyBytes] is not exactly 32 bytes long.
String nsecEncode(Uint8List keyBytes) {
  if (keyBytes.length != 32) {
    throw Bip85Exception(
      'Nostr private key must be exactly 32 bytes (got ${keyBytes.length}).',
    );
  }
  return Bech32Entity.encode(
    prefix: Nip19Prefix.nsec,
    data: hex.encode(keyBytes),
  );
}
