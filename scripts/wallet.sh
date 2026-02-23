#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: wallet.sh --action ACTION [OPTIONS]

Actions:
  get          GET /v2/wallet/{account_id}
               Get wallet info for a given account address.
               Requires: --account ADDR

  seqno        GET /v2/wallet/{account_id}/seqno
               Get the seqno for a given account address.
               Requires: --account ADDR

  by-pubkey    GET /v2/pubkeys/{public_key}/wallets
               Get wallets associated with a public key.
               Requires: --pubkey HEX_PUBLIC_KEY

  emulate      POST /v2/wallet/emulate
               Emulate a wallet message and return MessageConsequences.
               Requires: --boc BASE64

  auth-proof   POST /v2/wallet/auth/proof
               Verify a TonConnect proof.
               Requires: --body JSON

Options:
  --action ACTION        Action to perform (required)
  --account ADDR         Account address
  --pubkey HEX_KEY       Hex-encoded public key
  --boc BASE64           Base64-encoded BOC cell (for emulate)
  --body JSON            Raw JSON body (for auth-proof)
  --testnet              Use testnet endpoint
  --help                 Show this help message

Examples:
  wallet.sh --action get --account EQD...
  wallet.sh --action seqno --account EQD...
  wallet.sh --action by-pubkey --pubkey abcdef1234...
  wallet.sh --action emulate --boc "te6cc..."
  wallet.sh --action auth-proof --body '{"address":"EQD...","proof":{...}}'
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

ACTION=""
ACCOUNT=""
PUBKEY=""
BOC=""
BODY=""

while [ $# -gt 0 ]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --account)
            ACCOUNT="$2"
            shift 2
            ;;
        --pubkey)
            PUBKEY="$2"
            shift 2
            ;;
        --boc)
            BOC="$2"
            shift 2
            ;;
        --body)
            BODY="$2"
            shift 2
            ;;
        --help)
            usage 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            echo "Run with --help for usage." >&2
            usage 1
            ;;
    esac
done

if [ -z "$ACTION" ]; then
    echo "Error: --action is required." >&2
    echo "Run with --help for usage." >&2
    usage 1
fi

case "$ACTION" in
    get)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'get'." >&2
            exit 1
        fi
        tonapi_get "/v2/wallet/${ACCOUNT}" | format_json
        ;;

    seqno)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'seqno'." >&2
            exit 1
        fi
        tonapi_get "/v2/wallet/${ACCOUNT}/seqno" | format_json
        ;;

    by-pubkey)
        if [ -z "$PUBKEY" ]; then
            echo "Error: --pubkey is required for action 'by-pubkey'." >&2
            exit 1
        fi
        tonapi_get "/v2/pubkeys/${PUBKEY}/wallets" | format_json
        ;;

    emulate)
        if [ -z "$BOC" ]; then
            echo "Error: --boc is required for action 'emulate'." >&2
            exit 1
        fi
        REQUEST_BODY=$(printf '{"boc":"%s"}' "$BOC")
        tonapi_post "/v2/wallet/emulate" "$REQUEST_BODY" | format_json
        ;;

    auth-proof)
        if [ -z "$BODY" ]; then
            echo "Error: --body is required for action 'auth-proof'." >&2
            exit 1
        fi
        tonapi_post "/v2/wallet/auth/proof" "$BODY" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'." >&2
        echo "Run with --help for usage." >&2
        usage 1
        ;;
esac
