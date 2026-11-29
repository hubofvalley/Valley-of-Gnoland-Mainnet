# Snapshot safety

Snapshot application is disabled for `gnoland-1` mainnet.

No snapshot provider has been independently verified for the live network, so `resources/apply_snapshot.sh` fails closed before it downloads an archive, stops a service, or touches node data. Menu option `1c` remains visible to preserve the established Valley UX and numbering.

A provider may be added only after all of the following are independently checked:

1. the provider explicitly identifies the archive as `gnoland-1` state;
2. the archive layout is restricted to the intended node database and WAL paths;
3. chain and height metadata are available before activation;
4. a trustworthy checksum or equivalent verification metadata is published;
5. rollback behavior is regression-tested; and
6. the provider and all URLs are recorded in `VERSIONS.json` and reviewed.

The upstream [validator documentation update](https://github.com/gnolang/gno/pull/6544), merged on November 27, 2026, identifies `https://snapshots.gno.land/` as a source of pruned mainnet database snapshots with SHA-256 metadata. This is a candidate provider, not an approved Valley download source: the endpoint, chain and height metadata, archive layout, checksum provenance and restore behavior have not been independently verified here. Snapshot application remains disabled.

For a fresh node without a verified snapshot, follow the [official mainnet upgrade ledger](https://github.com/gnolang/gno/blob/chain/mainnet/misc/deployments/mainnet.gno.land/UPGRADES.md). As of November 29, 2026, historical P2P replay requires `v1.7.1` with its matching `GNOROOT` through block `1651500`, including restarts at earlier historical halts, then `v1.8.0` with its matching `GNOROOT`. Starting from genesis directly on `v1.8.0` cannot replay the earlier non-canonical transactions. The Valley runtime pins and install/update helpers are not aligned with this replay path; do not use them as a current fresh-node recovery procedure.

The official persistent peers remain:

```text
g15rcv5yqef3kvnmueqvkyw8y05sd40jz9p3n5su@seed-1.gno.land:26656,g1ck2yeyvvnpl92237gcea0z68jx07a4nnyvuaan@seed-2.gno.land:26656
```
