#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: dns.sh [--testnet] --action ACTION [OPTIONS]

Actions:
  info             Get full domain info
                   Required: --domain NAME

  resolve          Resolve a DNS domain
                   Required: --domain NAME

  bids             Get bids for a domain
                   Required: --domain NAME

  auctions         Get all DNS auctions
                   Optional: --query TEXT  (filter by domain name)

Options:
  --action ACTION  Action to perform (required)
  --domain NAME    Domain name (e.g. wallet.ton)
  --query TEXT     Domain filter for auctions
  --testnet        Use testnet API
  --help           Show this help message
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

ACTION=""
DOMAIN=""
QUERY=""

while [ $# -gt 0 ]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --domain)
            DOMAIN="$2"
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

case "$ACTION" in
    info)
        if [ -z "$DOMAIN" ]; then
            echo "Error: --domain is required for action 'info'" >&2
            exit 1
        fi
        tonapi_get "/v2/dns/${DOMAIN}" | format_json
        ;;

    resolve)
        if [ -z "$DOMAIN" ]; then
            echo "Error: --domain is required for action 'resolve'" >&2
            exit 1
        fi
        tonapi_get "/v2/dns/${DOMAIN}/resolve" | format_json
        ;;

    bids)
        if [ -z "$DOMAIN" ]; then
            echo "Error: --domain is required for action 'bids'" >&2
            exit 1
        fi
        tonapi_get "/v2/dns/${DOMAIN}/bids" | format_json
        ;;

    auctions)
        QS=""
        if [ -n "$QUERY" ]; then
            ENCODED_QUERY=$(urlencode "$QUERY")
            QS="?tld=${ENCODED_QUERY}"
        fi
        tonapi_get "/v2/dns/auctions${QS}" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
