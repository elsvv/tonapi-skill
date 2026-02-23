#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: traces.sh --action ACTION [options] [--testnet]

Actions:
  get                       GET /v2/traces/{trace_id}
                            Get trace by trace ID or any transaction hash
  emulate                   POST /v2/traces/emulate
                            Emulate message to get execution trace

Options:
  --action ACTION           Action to perform (required)
  --trace-id ID             Trace ID or transaction hash (for get)
  --boc BASE64              Base64-encoded BOC (for emulate)
  --params JSON             Optional JSON array of account params for emulate
                            e.g. '[{"address":"0:...","balance":1000000000}]'
  --ignore-signature        Set ignore_signature_check=true (for emulate)
  --testnet                 Use testnet endpoint
  --help                    Show this help
EOF
    exit "${1:-0}"
}

if [[ $# -eq 0 ]]; then
    usage 1
fi

ACTION=""
TRACE_ID=""
BOC=""
PARAMS=""
IGNORE_SIGNATURE=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --trace-id)
            TRACE_ID="$2"
            shift 2
            ;;
        --boc)
            BOC="$2"
            shift 2
            ;;
        --params)
            PARAMS="$2"
            shift 2
            ;;
        --ignore-signature)
            IGNORE_SIGNATURE=true
            shift
            ;;
        --help)
            usage 0
            ;;
        *)
            echo "Error: Unknown option: $1" >&2
            echo "Run with --help for usage." >&2
            exit 1
            ;;
    esac
done

if [[ -z "$ACTION" ]]; then
    echo "Error: --action is required." >&2
    echo "Run with --help for usage." >&2
    exit 1
fi

case "$ACTION" in
    get)
        if [[ -z "$TRACE_ID" ]]; then
            echo "Error: --trace-id is required for action 'get'." >&2
            exit 1
        fi
        tonapi_get "/v2/traces/${TRACE_ID}" | format_json
        ;;

    emulate)
        if [[ -z "$BOC" ]]; then
            echo "Error: --boc is required for action 'emulate'." >&2
            exit 1
        fi
        if [[ -n "$PARAMS" ]]; then
            BODY="{\"boc\":\"${BOC}\",\"params\":${PARAMS}}"
        else
            BODY="{\"boc\":\"${BOC}\"}"
        fi
        QS=""
        if [[ "$IGNORE_SIGNATURE" == true ]]; then
            QS="?ignore_signature_check=true"
        fi
        tonapi_post "/v2/traces/emulate${QS}" "$BODY" | format_json
        ;;

    *)
        echo "Error: Unknown action: $ACTION" >&2
        echo "Run with --help for usage." >&2
        exit 1
        ;;
esac
