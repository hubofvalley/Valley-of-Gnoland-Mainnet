# Offline Mainnet ledger comparison

Use the read-only helper to compare the repository's Linux amd64 `gnoland` runtime pin against a separately obtained, trusted copy of the official [Mainnet upgrade ledger](https://github.com/gnolang/gno/blob/chain/mainnet/misc/deployments/mainnet.gno.land/upgrades.json). The upstream [ledger documentation](https://github.com/gnolang/gno/blob/chain/mainnet/misc/deployments/mainnet.gno.land/UPGRADES.md) and [schema](https://github.com/gnolang/gno/blob/chain/mainnet/misc/deployments/upgrades/upgrades.schema.json) describe the ordering and entry types.

From the repository root, with Bash and jq installed:

```sh
bash resources/check_ledger_drift.sh VERSIONS.json /path/to/upgrades.json
```

The helper compares the final ledger entry, after checking the selected schema, chain ID, genesis digest, release and Linux amd64 artifact fields. It reports JSON with both release identities and their digests when comparison is possible. An incomplete last entry is not silently replaced by an older entry.

| Exit code | Result | Meaning |
| --- | --- | --- |
| 0 | `MATCH` | The compared version, commit and gnoland artifact digest agree. |
| 1 | `DRIFT` | At least one of the compared fields differs. Review the official upgrade instructions. |
| 2 | `UNKNOWN` | The supplied evidence is unsupported, incomplete, malformed or unavailable. |

This is a manifest comparison, not a full ledger validator or an attestation check. It does not establish ledger authenticity or freshness, hash an installed executable, check GNOROOT, determine live network health, authorize deployment, or determine historical replay compatibility. It never fetches artifacts, executes Gnoland, or changes configuration. Use the official replay and upgrade instructions and existing release identity preflight separately.

Offline regression fixtures:

```sh
bash tests/ledger_drift_test.sh
```
