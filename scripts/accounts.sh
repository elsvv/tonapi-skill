#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: accounts.sh [--testnet] --action ACTION [OPTIONS]

Actions:
  get              Get account info
                   Required: --account ADDR

  bulk             Get multiple accounts info
                   Required: --accounts ADDR1,ADDR2,...

  search           Search accounts by domain name
                   Required: --query TEXT

  dns              Get account domains (DNS backresolve)
                   Required: --account ADDR

  events           Get account events
                   Required: --account ADDR
                   Optional: --before-lt N, --limit N, --start-date TIMESTAMP, --end-date TIMESTAMP

  jettons          Get all jetton balances for account
                   Required: --account ADDR

  jetton           Get specific jetton balance for account
                   Required: --account ADDR, --jetton ADDR

  nfts             Get all NFTs for account
                   Required: --account ADDR
                   Optional: --collection ADDR, --limit N, --offset N

  traces           Get account traces
                   Required: --account ADDR
                   Optional: --limit N

  subscriptions    Get account subscriptions
                   Required: --account ADDR

  publickey        Get account public key
                   Required: --account ADDR

  diff             Get account balance change
                   Required: --account ADDR, --start-date TIMESTAMP, --end-date TIMESTAMP

  jettons-history  Get jetton transfer history for account
                   Required: --account ADDR
                   Optional: --limit N, --before-lt N, --start-date TIMESTAMP, --end-date TIMESTAMP

  nfts-history     Get NFT transfer history for account
                   Required: --account ADDR
                   Optional: --limit N, --before-lt N, --start-date TIMESTAMP, --end-date TIMESTAMP

  multisigs        Get multisigs for account
                   Required: --account ADDR

  reindex          Update cache for account
                   Required: --account ADDR

Options:
  --action ACTION          Action to perform (required)
  --account ADDR           Account address
  --accounts ADDR1,ADDR2   Comma-separated list of account addresses (for bulk)
  --jetton ADDR            Jetton master contract address
  --limit N                Maximum number of results
  --offset N               Number of results to skip
  --before-lt N            Return events before this logical time
  --start-date TIMESTAMP   Start date as Unix timestamp
  --end-date TIMESTAMP     End date as Unix timestamp
  --collection ADDR        NFT collection address filter
  --query TEXT             Search query text
  --testnet                Use testnet API
  --help                   Show this help message
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

ACTION=""
ACCOUNT=""
ACCOUNTS=""
JETTON=""
LIMIT=""
OFFSET=""
BEFORE_LT=""
START_DATE=""
END_DATE=""
COLLECTION=""
QUERY=""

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
        --accounts)
            ACCOUNTS="$2"
            shift 2
            ;;
        --jetton)
            JETTON="$2"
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
        --start-date)
            START_DATE="$2"
            shift 2
            ;;
        --end-date)
            END_DATE="$2"
            shift 2
            ;;
        --collection)
            COLLECTION="$2"
            shift 2
            ;;
        --query)
            QUERY="$2"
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

build_query_string() {
    local qs=""
    local sep="?"

    if [ -n "$LIMIT" ]; then
        qs="${qs}${sep}limit=${LIMIT}"
        sep="&"
    fi
    if [ -n "$OFFSET" ]; then
        qs="${qs}${sep}offset=${OFFSET}"
        sep="&"
    fi
    if [ -n "$BEFORE_LT" ]; then
        qs="${qs}${sep}before_lt=${BEFORE_LT}"
        sep="&"
    fi
    if [ -n "$START_DATE" ]; then
        qs="${qs}${sep}start_date=${START_DATE}"
        sep="&"
    fi
    if [ -n "$END_DATE" ]; then
        qs="${qs}${sep}end_date=${END_DATE}"
        sep="&"
    fi
    if [ -n "$COLLECTION" ]; then
        qs="${qs}${sep}collection=${COLLECTION}"
        sep="&"
    fi

    echo "$qs"
}

case "$ACTION" in
    get)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'get'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}" | format_json
        ;;

    bulk)
        if [ -z "$ACCOUNTS" ]; then
            echo "Error: --accounts is required for action 'bulk'" >&2
            exit 1
        fi
        IFS=',' read -ra ADDR_ARRAY <<< "$ACCOUNTS"
        ACCOUNT_IDS_JSON=$(printf '"%s",' "${ADDR_ARRAY[@]}" | sed 's/,$//')
        BODY="{\"account_ids\":[${ACCOUNT_IDS_JSON}]}"
        tonapi_post "/v2/accounts/_bulk" "$BODY" | format_json
        ;;

    search)
        if [ -z "$QUERY" ]; then
            echo "Error: --query is required for action 'search'" >&2
            exit 1
        fi
        ENCODED_QUERY=$(urlencode "$QUERY" 2>/dev/null || printf '%s' "$QUERY" | sed 's/ /%20/g')
        tonapi_get "/v2/accounts/search?name=${ENCODED_QUERY}" | format_json
        ;;

    dns)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'dns'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/dns/backresolve" | format_json
        ;;

    events)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'events'" >&2
            exit 1
        fi
        QS=$(build_query_string)
        tonapi_get "/v2/accounts/${ACCOUNT}/events${QS}" | format_json
        ;;

    jettons)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'jettons'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/jettons" | format_json
        ;;

    jetton)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'jetton'" >&2
            exit 1
        fi
        if [ -z "$JETTON" ]; then
            echo "Error: --jetton is required for action 'jetton'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/jettons/${JETTON}" | format_json
        ;;

    nfts)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'nfts'" >&2
            exit 1
        fi
        QS=""
        SEP="?"
        if [ -n "$COLLECTION" ]; then
            QS="${QS}${SEP}collection=${COLLECTION}"
            SEP="&"
        fi
        if [ -n "$LIMIT" ]; then
            QS="${QS}${SEP}limit=${LIMIT}"
            SEP="&"
        fi
        if [ -n "$OFFSET" ]; then
            QS="${QS}${SEP}offset=${OFFSET}"
            SEP="&"
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/nfts${QS}" | format_json
        ;;

    traces)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'traces'" >&2
            exit 1
        fi
        QS=""
        if [ -n "$LIMIT" ]; then
            QS="?limit=${LIMIT}"
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/traces${QS}" | format_json
        ;;

    subscriptions)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'subscriptions'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/subscriptions" | format_json
        ;;

    publickey)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'publickey'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/publickey" | format_json
        ;;

    diff)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'diff'" >&2
            exit 1
        fi
        if [ -z "$START_DATE" ]; then
            echo "Error: --start-date is required for action 'diff'" >&2
            exit 1
        fi
        if [ -z "$END_DATE" ]; then
            echo "Error: --end-date is required for action 'diff'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/diff?start_date=${START_DATE}&end_date=${END_DATE}" | format_json
        ;;

    jettons-history)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'jettons-history'" >&2
            exit 1
        fi
        QS=$(build_query_string)
        tonapi_get "/v2/accounts/${ACCOUNT}/jettons/history${QS}" | format_json
        ;;

    nfts-history)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'nfts-history'" >&2
            exit 1
        fi
        QS=$(build_query_string)
        tonapi_get "/v2/accounts/${ACCOUNT}/nfts/history${QS}" | format_json
        ;;

    multisigs)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'multisigs'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/multisigs" | format_json
        ;;

    reindex)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'reindex'" >&2
            exit 1
        fi
        tonapi_post "/v2/accounts/${ACCOUNT}/reindex" "" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
