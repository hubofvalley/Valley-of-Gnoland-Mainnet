# Valley of Gnoland Node Doctor

Node Doctor is a read-only health and configuration-drift inspector for a Gno.land `gnoland-1` mainnet node. It does not edit configuration, restart services, change firewall rules, replace binaries, or touch keys.

## Run

```bash
bash resources/valleyofGnoland.sh doctor
bash resources/valleyofGnoland.sh doctor --json
bash resources/valleyofGnoland.sh doctor --strict
```

## Checks

The doctor checks:

- v1.7.0 Linux amd64 `gno`, `gnoland`, and `gnokey` executable hashes;
- the pinned v1.7.0 source tag commit `e4c2e7d9fe0f6f7aeeda54885ca1fe5cea991319`;
- the official launch genesis SHA-256 `ea22691003130eae3ba975b7d16460706b5d75ce6c04ae82c0c4faeab7de91f0`;
- the effective `p2p.persistent_peers` value, repeated peer IDs, and service startup flags;
- local RPC network identity, `catching_up`, height, and live peer count;
- the official comparison RPC identity and observed height; and
- basic time and disk safety signals.

Expected executable hashes:

```text
gno      7d7771d899f8d6a266cf3c1fb2a9a997f2ad5791f3082dc0ee54711d9e5b5a79
gnoland  5e5525d53eabe65e6016d0669f5c7569a029c3ff6099105e0e5b7b7e0e461b51
gnokey   8cfe6bc58cbd010c8077e48a6eb18d0045e8f56289fe2b38eb699957a9bb9a0e
```

Peer configuration is read without changing `config.toml`. The peer check only
accepts the active, single-line quoted `persistent_peers` string inside the
`[p2p]` section. Commented examples, settings in unrelated sections, missing
values, and unsupported forms must not produce a false PASS. Nonmatching or
unrecognized settings produce WARN; this check is not a full TOML validator.

Height comparison is observational; it does not invent a healthy-gap threshold or infer validator admission.

## Validator signer readiness (manual review)

A successful Node Doctor report is not a signer-security or signing-latency
assessment. Check the effective signer mode against the upstream
[TMKMS guide for the repository pin (v1.7.0)](https://github.com/gnolang/gno/blob/v1.7.0/gno.land/cmd/gnoland/TMKMS.md)
and the [guide for mainnet v1.8.1](https://github.com/gnolang/gno/blob/v1.8.1/gno.land/cmd/gnoland/TMKMS.md).

- Distinguish the local-file signer, the `remote_signer` (gnokms) path, and
  the `tmkms_listener` path under `consensus.priv_validator`. The two remote
  modes are mutually exclusive. Upstream classifies gnokms as alpha-tier and
  unsuitable for material stake; a remote connection alone does not provide
  adequate key isolation or signer-side double-sign protection.
- On v1.8.1, the TMKMS listener's complete handshake and each complete response
  must meet its configured `timeout_read_write` deadline (default 5s).
  This is not a target signing latency or a guarantee of validator health.
- For slow or missed signing, record the actual node and signer versions,
  identify the signer mode, and compare existing signer-side timing/error
  observations with block timing. If timing is unavailable, leave the cause
  unverified. The upstream [gnokms performance investigation](https://github.com/gnolang/gno/pull/6587)
  concerns the gnokey-backed gnokms implementation, not every remote signer;
  its proposed fix is not required for this guidance.

Do not run synthetic signing probes against a live validator, expose key
material or double-sign state, change deadlines, or switch signer modes merely
to diagnose latency. Follow the reviewed upstream deployment guidance.

## Exit codes

- `0`: no FAIL results; normal WARN results are allowed.
- `1`: a FAIL result, or any WARN under `--strict`.
- `2`: invalid command-line or runtime-ref input.
