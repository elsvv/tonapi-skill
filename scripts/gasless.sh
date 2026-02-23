#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: gasless.sh --action ACTION [OPTIONS]

Actions:
  config       GET /v2/gasless/config
               Get gasless configuration (relay address, supported jettons).

  estimate     POST /v2/gasless/estimate/{master_id}
               Estimate gasless transaction cost for a given jetton master.
               Requires: --master ADDR
               Requires: --body JSON  OR  (--wallet ADDR --pubkey HEX --boc BASE64)

  send         POST /v2/gasless/send
               Submit a signed gasless transaction.
               Requires: --pubkey HEX --boc BASE64

Options:
  --action ACTION        Action to perform (required)
  --master ADDR          Jetton master address (for estimate)
  --wallet ADDR          Wallet address (for estimate without --body)
  --pubkey HEX           Hex-encoded wallet public key (for estimate and send)
  --boc BASE64           Hex-encoded message BOC for estimate, or base64 cell for send
  --body JSON            Raw JSON body (alternative to individual params for estimate)
  --testnet              Use testnet endpoint
  --help                 Show this help message

Examples:
  gasless.sh --action config
  gasless.sh --action estimate --master EQD... --wallet 0:abc... --pubkey deadbeef... --boc aabbcc...
  gasless.sh --action estimate --master EQD... --body '{"wallet_address":"0:...","wallet_public_key":"hex","messages":[{"boc":"hex"}]}'
  gasless.sh --action send --pubkey deadbeef... --boc "te6cc..."
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

ACTION=""
MASTER=""
WALLET=""
PUBKEY=""
BOC=""
BODY=""

while [ $# -gt 0 ]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --master)
            MASTER="$2"
            shift 2
            ;;
        --wallet)
            WALLET="$2"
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
    config)
        tonapi_get "/v2/gasless/config" | format_json
        ;;

    estimate)
        if [ -z "$MASTER" ]; then
            echo "Error: --master is required for action 'estimate'." >&2
            exit 1
        fi
        if [ -n "$BODY" ]; then
            REQUEST_BODY="$BODY"
        else
            if [ -z "$WALLET" ]; then
                echo "Error: --wallet is required for action 'estimate' when --body is not provided." >&2
                exit 1
            fi
            if [ -z "$PUBKEY" ]; then
                echo "Error: --pubkey is required for action 'estimate' when --body is not provided." >&2
                exit 1
            fi
            if [ -z "$BOC" ]; then
                echo "Error: --boc is required for action 'estimate' when --body is not provided." >&2
                exit 1
            fi
            REQUEST_BODY=$(printf '{"wallet_address":"%s","wallet_public_key":"%s","messages":[{"boc":"%s"}]}' \
                "$WALLET" "$PUBKEY" "$BOC")
        fi
        tonapi_post "/v2/gasless/estimate/${MASTER}" "$REQUEST_BODY" | format_json
        ;;

    send)
        if [ -z "$PUBKEY" ]; then
            echo "Error: --pubkey is required for action 'send'." >&2
            exit 1
        fi
        if [ -z "$BOC" ]; then
            echo "Error: --boc is required for action 'send'." >&2
            exit 1
        fi
        REQUEST_BODY=$(printf '{"wallet_public_key":"%s","boc":"%s"}' "$PUBKEY" "$BOC")
        tonapi_post "/v2/gasless/send" "$REQUEST_BODY" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'." >&2
        echo "Run with --help for usage." >&2
        usage 1
        ;;
esac
