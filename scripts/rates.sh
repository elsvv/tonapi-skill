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
  get        Get token prices by token addresses and currencies
  chart      Get price chart for a token
  markets    Get TON price from markets

Options:
  --action ACTION            Action to perform (required)
  --tokens TON,ADDR1,ADDR2   Comma-separated token addresses or "ton" (for get)
  --currencies usd,eur       Comma-separated currency codes (for get)
  --token ADDR               Single token address or "ton" (for chart)
  --currency usd             Single currency code (for chart)
  --start-date TIMESTAMP     Start unix timestamp (for chart)
  --end-date TIMESTAMP       End unix timestamp (for chart)
  --points N                 Number of data points in chart (for chart)
  --help                     Show this help message

Examples:
  $(basename "$0") --action get --tokens ton --currencies usd,eur
  $(basename "$0") --action get --tokens "ton,EQBynBO23ywHy_CgarY9NK9FTz0yDsG82PtcbSTQgGoXwiuA" --currencies usd
  $(basename "$0") --action chart --token ton --currency usd --start-date 1700000000 --end-date 1700086400
  $(basename "$0") --action chart --token ton --currency usd --points 50
  $(basename "$0") --action markets
EOF
    exit "${1:-0}"
}

if [[ $# -eq 0 ]]; then
    usage 1
fi

ACTION=""
TOKENS=""
CURRENCIES=""
TOKEN=""
CURRENCY=""
START_DATE=""
END_DATE=""
POINTS=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --tokens)
            TOKENS="$2"
            shift 2
            ;;
        --currencies)
            CURRENCIES="$2"
            shift 2
            ;;
        --token)
            TOKEN="$2"
            shift 2
            ;;
        --currency)
            CURRENCY="$2"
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
        --points)
            POINTS="$2"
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
    get)
        if [[ -z "$TOKENS" ]]; then
            echo "Error: --tokens is required for action 'get'" >&2
            exit 1
        fi
        if [[ -z "$CURRENCIES" ]]; then
            echo "Error: --currencies is required for action 'get'" >&2
            exit 1
        fi
        QUERY="?tokens=${TOKENS}&currencies=${CURRENCIES}"
        tonapi_get "/v2/rates" "$QUERY" | format_json
        ;;

    chart)
        if [[ -z "$TOKEN" ]]; then
            echo "Error: --token is required for action 'chart'" >&2
            exit 1
        fi
        if [[ -z "$CURRENCY" ]]; then
            echo "Error: --currency is required for action 'chart'" >&2
            exit 1
        fi
        QUERY="?token=${TOKEN}&currency=${CURRENCY}"
        if [[ -n "$START_DATE" ]]; then
            QUERY="${QUERY}&start_date=${START_DATE}"
        fi
        if [[ -n "$END_DATE" ]]; then
            QUERY="${QUERY}&end_date=${END_DATE}"
        fi
        if [[ -n "$POINTS" ]]; then
            QUERY="${QUERY}&points_count=${POINTS}"
        fi
        tonapi_get "/v2/rates/chart" "$QUERY" | format_json
        ;;

    markets)
        tonapi_get "/v2/rates/markets" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
