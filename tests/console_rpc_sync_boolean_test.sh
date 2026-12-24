#!/usr/bin/env bash
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CONSOLE="$ROOT/resources/valleyofGnoland.sh"

fail() { echo "MAINNET_CONSOLE_RPC_BOOLEAN_TEST_FAIL: $*" >&2; exit 1; }

# Extract only the pure parser. Do not run the interactive console, which
# would source the user's profile and offer node-management actions.
# shellcheck disable=SC1090
source <(sed -n '/^function parse_rpc_catching_up() {/,/^}/p' "$CONSOLE")
type -t parse_rpc_catching_up >/dev/null || fail "parser function missing"

check() {
    local label=$1 payload=$2 expected=$3 actual
    actual=$(printf '%s\n' "$payload" | parse_rpc_catching_up)
    [ "$actual" = "$expected" ] || fail "$label: got '$actual', wanted '$expected'"
}

check false '{"result":{"sync_info":{"catching_up":false}}}' false
check true '{"result":{"sync_info":{"catching_up":true}}}' true
check null '{"result":{"sync_info":{"catching_up":null}}}' ''
check missing '{"result":{"sync_info":{}}}' ''
check string-false '{"result":{"sync_info":{"catching_up":"false"}}}' ''
check number '{"result":{"sync_info":{"catching_up":0}}}' ''
check missing-result '{}' ''
check invalid-json 'not-json' ''

# Both console status surfaces must use the typed parser.
uses=$(grep -Fc '| parse_rpc_catching_up)' "$CONSOLE")
[ "$uses" -eq 2 ] || fail "expected two console call sites, got $uses"
if grep -Fq '.result.sync_info.catching_up // empty' "$CONSOLE"; then
    fail "false-dropping jq fallback remains"
fi

# Exercise both production status readers with a stubbed curl; no live RPC.
# shellcheck disable=SC1090
source <(sed -n '/^function filter_mainnet_rpc_status() {/,/^}/p; /^function get_local_status_json() {/,/^}/p; /^function get_network_height() {/,/^}/p' "$CONSOLE")
GNOLAND_CHAIN_ID_DEFAULT=gnoland-1
GNOLAND_PUBLIC_REMOTE=https://comparison.invalid
get_local_rpc_url() { printf '%s\n' 'http://local.invalid'; }
curl() { printf '%s\n' "$RPC_FIXTURE"; }

check_identity() {
    local label=$1 RPC_FIXTURE=$2 expected=$3 local_status height
    local_status=$(get_local_status_json)
    height=$(get_network_height)
    if [ "$expected" = accept ]; then
        [ -n "$local_status" ] || fail "$label: valid local response lost"
        [ "$height" = 123 ] || fail "$label: valid comparison height lost"
        [ "$(printf '%s\n' "$local_status" | parse_rpc_catching_up)" = false ] || fail "$label: valid false lost"
    else
        [ -z "$local_status" ] || fail "$label: unverified local response accepted"
        [ -z "$height" ] || fail "$label: unverified comparison height accepted"
    fi
}

check_identity mainnet '{"result":{"node_info":{"network":"gnoland-1"},"sync_info":{"latest_block_height":"123","catching_up":false}}}' accept
check_identity onyx '{"result":{"node_info":{"network":"onyx-1"},"sync_info":{"latest_block_height":"123","catching_up":false}}}' reject
check_identity missing-chain '{"result":{"node_info":{},"sync_info":{"latest_block_height":"123","catching_up":false}}}' reject
check_identity rpc-error '{"error":{"code":-32603},"result":{"node_info":{"network":"gnoland-1"},"sync_info":{"latest_block_height":"123","catching_up":false}}}' reject
check_identity invalid-json 'not-json' reject
check_identity empty '' reject

echo "MAINNET_CONSOLE_RPC_BOOLEAN_TEST_OK"
