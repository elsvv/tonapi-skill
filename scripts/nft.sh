#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: nft.sh --action ACTION [OPTIONS]

Actions:
  get                Get NFT item by address (requires --address)
  bulk               Get multiple NFT items (requires --addresses)
  collections        List NFT collections (optional: --limit, --offset)
  collections-bulk   Get multiple NFT collections (requires --addresses)
  collection         Get a specific NFT collection (requires --address)
  collection-items   Get items from a collection (requires --address, optional: --limit, --offset)
  history            Get NFT transfer history (requires --address, optional: --before-lt, --limit)

Options:
  --action ACTION       Action to perform (required)
  --address ADDR        NFT item or collection address
  --addresses ADDR1,... Comma-separated list of addresses (for bulk actions)
  --limit N             Number of results to return (default: 100)
  --offset N            Offset for pagination (default: 0)
  --before-lt N         Return events before this logical time
  --testnet             Use testnet instead of mainnet
  --help                Show this help message

Examples:
  nft.sh --action get --address EQAbc123...
  nft.sh --action bulk --addresses EQAbc123...,EQDef456...
  nft.sh --action collections --limit 20 --offset 0
  nft.sh --action collections-bulk --addresses EQAbc123...,EQDef456...
  nft.sh --action collection --address EQAbc123...
  nft.sh --action collection-items --address EQAbc123... --limit 50
  nft.sh --action history --address EQAbc123... --limit 20 --before-lt 1234567890
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

ACTION=""
ADDRESS=""
ADDRESSES=""
LIMIT=100
OFFSET=0
BEFORE_LT=""

while [ $# -gt 0 ]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --address)
            ADDRESS="$2"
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
        --before-lt)
            BEFORE_LT="$2"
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

if [ -z "$ACTION" ]; then
    echo "Error: --action is required" >&2
    usage 1
fi

case "$ACTION" in
    get)
        if [ -z "$ADDRESS" ]; then
            echo "Error: --address is required for action 'get'" >&2
            exit 1
        fi
        tonapi_get "/v2/nfts/${ADDRESS}" | format_json
        ;;

    bulk)
        if [ -z "$ADDRESSES" ]; then
            echo "Error: --addresses is required for action 'bulk'" >&2
            exit 1
        fi
        # Convert comma-separated addresses to JSON array
        JSON_ARRAY=$(echo "$ADDRESSES" | tr ',' '\n' | awk '{printf "%s\"%s\"", (NR>1?",":""), $0}' | awk '{print "["$0"]"}')
        BODY="{\"account_ids\": ${JSON_ARRAY}}"
        tonapi_post "/v2/nfts/_bulk" "$BODY" | format_json
        ;;

    collections)
        PARAMS="limit=${LIMIT}&offset=${OFFSET}"
        tonapi_get "/v2/nfts/collections?${PARAMS}" | format_json
        ;;

    collections-bulk)
        if [ -z "$ADDRESSES" ]; then
            echo "Error: --addresses is required for action 'collections-bulk'" >&2
            exit 1
        fi
        # Convert comma-separated addresses to JSON array
        JSON_ARRAY=$(echo "$ADDRESSES" | tr ',' '\n' | awk '{printf "%s\"%s\"", (NR>1?",":""), $0}' | awk '{print "["$0"]"}')
        BODY="{\"account_ids\": ${JSON_ARRAY}}"
        tonapi_post "/v2/nfts/collections/_bulk" "$BODY" | format_json
        ;;

    collection)
        if [ -z "$ADDRESS" ]; then
            echo "Error: --address is required for action 'collection'" >&2
            exit 1
        fi
        tonapi_get "/v2/nfts/collections/${ADDRESS}" | format_json
        ;;

    collection-items)
        if [ -z "$ADDRESS" ]; then
            echo "Error: --address is required for action 'collection-items'" >&2
            exit 1
        fi
        PARAMS="limit=${LIMIT}&offset=${OFFSET}"
        tonapi_get "/v2/nfts/collections/${ADDRESS}/items?${PARAMS}" | format_json
        ;;

    history)
        if [ -z "$ADDRESS" ]; then
            echo "Error: --address is required for action 'history'" >&2
            exit 1
        fi
        PARAMS="limit=${LIMIT}"
        if [ -n "$BEFORE_LT" ]; then
            PARAMS="${PARAMS}&before_lt=${BEFORE_LT}"
        fi
        tonapi_get "/v2/nfts/${ADDRESS}/history?${PARAMS}" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
