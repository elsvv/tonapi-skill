#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: $(basename "$0") --action ACTION [OPTIONS]

Actions:
  list               List all indexed jetton masters
  get                Get jetton metadata by master address
  bulk               Get multiple jettons by addresses
  holders            Get holders of a jetton
  transfer-payload   Get custom payload for jetton transfer
  event-jettons      Get jetton transfers in an event

Options:
  --action ACTION        Action to perform (required)
  --jetton ADDR          Jetton master address
  --account ADDR         Account address
  --event-id ID          Event ID
  --addresses ADDR1,...  Comma-separated list of addresses (for bulk)
  --limit N              Limit results (default: 100)
  --offset N             Offset for pagination (default: 0)
  --help                 Show this help message

Examples:
  $(basename "$0") --action list --limit 10
  $(basename "$0") --action get --jetton EQBynBO23ywHy_CgarY9NK9FTz0yDsG82PtcbSTQgGoXwiuA
  $(basename "$0") --action bulk --addresses "addr1,addr2,addr3"
  $(basename "$0") --action holders --jetton EQBynBO23ywHy_CgarY9NK9FTz0yDsG82PtcbSTQgGoXwiuA --limit 50
  $(basename "$0") --action transfer-payload --jetton JETTON_ADDR --account ACCOUNT_ADDR
  $(basename "$0") --action event-jettons --event-id EVENT_ID
EOF
    exit "${1:-0}"
}

if [[ $# -eq 0 ]]; then
    usage 1
fi

ACTION=""
JETTON=""
ACCOUNT=""
EVENT_ID=""
ADDRESSES=""
LIMIT=100
OFFSET=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --jetton)
            JETTON="$2"
            shift 2
            ;;
        --account)
            ACCOUNT="$2"
            shift 2
            ;;
        --event-id)
            EVENT_ID="$2"
            shift 2
            ;;
        --addresses)
            ADDRESSES="$2"
            shift 2
            ;;
        --limit)
            LIMIT="$2"
            shift 2
            ;;
        --offset)
            OFFSET="$2"
            shift 2
            ;;
        --help)
            usage 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage 1
            ;;
    esac
done

if [[ -z "$ACTION" ]]; then
    echo "Error: --action is required" >&2
    usage 1
fi

case "$ACTION" in
    list)
        tonapi_get "/v2/jettons?limit=${LIMIT}&offset=${OFFSET}" | format_json
        ;;

    get)
        if [[ -z "$JETTON" ]]; then
            echo "Error: --jetton is required for action 'get'" >&2
            exit 1
        fi
        tonapi_get "/v2/jettons/${JETTON}" | format_json
        ;;

    bulk)
        if [[ -z "$ADDRESSES" ]]; then
            echo "Error: --addresses is required for action 'bulk'" >&2
            exit 1
        fi
        ACCOUNT_IDS_JSON=$(echo "$ADDRESSES" | tr ',' '\n' | awk '{printf "\"%s\",", $0}' | sed 's/,$//')
        BODY="{\"account_ids\": [${ACCOUNT_IDS_JSON}]}"
        tonapi_post "/v2/jettons/_bulk" "$BODY" | format_json
        ;;

    holders)
        if [[ -z "$JETTON" ]]; then
            echo "Error: --jetton is required for action 'holders'" >&2
            exit 1
        fi
        tonapi_get "/v2/jettons/${JETTON}/holders?limit=${LIMIT}&offset=${OFFSET}" | format_json
        ;;

    transfer-payload)
        if [[ -z "$JETTON" ]]; then
            echo "Error: --jetton is required for action 'transfer-payload'" >&2
            exit 1
        fi
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'transfer-payload'" >&2
            exit 1
        fi
        tonapi_get "/v2/jettons/${JETTON}/transfer/${ACCOUNT}/payload" | format_json
        ;;

    event-jettons)
        if [[ -z "$EVENT_ID" ]]; then
            echo "Error: --event-id is required for action 'event-jettons'" >&2
            exit 1
        fi
        tonapi_get "/v2/events/${EVENT_ID}/jettons" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
