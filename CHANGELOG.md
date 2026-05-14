## 1.1.0

- Add Nostr application (`9000'`) per BIP85 v2.1.0: `Bip85Entropy.deriveNostr({xprvBase58, identity, accountIndex})` returns a NIP19 `nsec` Bech32 string
- Expose `Bip85Entropy.nsecEncode(Uint8List)` for encoding a raw 32-byte key
- `NostrApplication` registered and routed through `deriveFromRawPath` / `deriveFromHardenedPath`
- NIP-19 bech32 encoding delegated to the [`nostr`](https://github.com/ethicnology/dart-nostr) package (`develop` branch via git source until 2.0.0 publishes)
- Tests cover all three BIP85 spec vectors, path-routing, hardened-path equivalence, registry, and boundary inputs


## 1.0.2

- Rename example to fix the `No example found` from pub.dev analyzer


## 1.0.1

- Add more doc to improve pub.dev score


## 1.0.0

- Initial version.
