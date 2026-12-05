#!/bin/bash
set -euo pipefail

if [ "$#" -ne 2 ]; then
    echo 'Usage: bash resources/check_ledger_drift.sh VERSIONS.json upgrades.json' >&2
    echo 'Compare the Mainnet Linux amd64 pin to the last ledger entry supplied by the operator.' >&2
    echo 'Read-only, offline. Obtain upgrades.json from the official chain/mainnet deployment directory.' >&2
    echo 'Checks selected fields only; an incomplete last row is UNKNOWN, never a fallback to an older row.' >&2
    echo 'Use an independently trusted, current ledger. MATCH is not a deployment or replay approval.' >&2
    echo 'Exit: 0 MATCH, 1 DRIFT, 2 UNKNOWN (invalid, incomplete or unavailable evidence).' >&2
    exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
    echo 'UNKNOWN: jq is required' >&2
    exit 2
fi

if ! report=$(jq -n --slurpfile p "$1" --slurpfile l "$2" '
    def need($ok; $why): if $ok then . else error($why) end;
    def hex($n): type == "string" and test("^[0-9a-f]{" + ($n|tostring) + "}$");
    def ver: type == "string" and test("^v[0-9]+\\.[0-9]+\\.[0-9]+$");
    need(($p|length)==1 and ($l|length)==1; "expected one JSON document per input") |
    $p[0] as $pin | $l[0] as $ledger |
    need($pin.chain_id == "gnoland-1" and $ledger.chain_id == "gnoland-1" and $ledger.schema_version == 1; "unsupported chain or ledger schema") |
    need(($pin.genesis.sha256|hex(64)) and $pin.genesis.sha256 == $ledger.genesis_sha256; "genesis identity mismatch or missing") |
    need(($pin.versioned_release_tag|ver) and ($pin.versioned_release_commit|hex(40)) and $pin.versioned_binary_assets.platform == "linux_amd64" and ($pin.versioned_binary_assets.gnoland.sha256|hex(64)); "incomplete or unsupported Mainnet pin") |
    need(($ledger.upgrades|type)=="array" and ($ledger.upgrades|length)>0; "missing ledger entries") |
    $ledger.upgrades[-1] as $row |
    need(($row.version|ver) and ($row.commit|hex(40)) and ($row.image.digest|type)=="string" and ($row.image.digest|test("^sha256:[0-9a-f]{64}$")); "last ledger entry is incomplete or unsupported") |
    need((if $row.kind == "rolling" then ($row|has("halt_height") and has("halt_time") and has("halt_min_version") and has("proposal")) and $row.halt_height == null and $row.halt_time == null and $row.halt_min_version == null and $row.proposal == null elif $row.kind == "upgrade" then ($row.halt_height|type)=="number" and ($row.halt_height>0) and ($row.halt_time|type)=="string" and ($row.halt_time|length)>0 and ($row.proposal|type)=="number" else false end); "last ledger entry has missing or unsupported activation evidence") |
    ("https://github.com/gnolang/gno/releases/download/" + $row.version + "/gnoland_linux_amd64?checksum=sha256:") as $prefix |
    $row.binaries["linux/amd64"] as $url |
    need(($url|type)=="string" and ($url|startswith($prefix)) and ($url|ltrimstr($prefix)|hex(64)); "missing or unexpected Linux amd64 artifact reference") |
    ($url|ltrimstr($prefix)) as $digest |
    {chain_id:$ledger.chain_id, ledger_kind:$row.kind,
     pinned:{version:$pin.versioned_release_tag,commit:$pin.versioned_release_commit,sha256:$pin.versioned_binary_assets.gnoland.sha256},
     ledger:{version:$row.version,commit:$row.commit,sha256:$digest}} |
    . + {status:(if .pinned == .ledger then "MATCH" else "DRIFT" end)}
'); then
    echo 'UNKNOWN: could not compare the supplied manifest and ledger' >&2
    exit 2
fi

printf '%s\n' "$report"
if [ "$(jq -r .status <<< "$report")" = MATCH ]; then
    exit 0
fi
exit 1
