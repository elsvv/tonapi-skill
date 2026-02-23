#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: events.sh [--testnet] --action ACTION [OPTIONS]

Actions:
  get              Get event by ID or transaction hash
                   Required: --event-id ID

  emulate          Emulate message to get events
                   Required: --boc BASE64
                   Optional: --ignore-signature

  account-events   Get events for a specific account
                   Required: --account ADDR
                   Optional: --before-lt N, --after-lt N, --limit N,
                             --start-date TIMESTAMP, --end-date TIMESTAMP,
                             --subject-only

  account-event    Get a specific event for an account
                   Required: --account ADDR, --event-id ID

  account-emulate  Emulate message for account events
                   Required: --account ADDR, --boc BASE64

Options:
  --action ACTION          Action to perform (required)
  --event-id ID            Event ID or transaction hash
  --account ADDR           Account address
  --boc BASE64             Base64-encoded BOC cell (for emulate actions)
  --ignore-signature       Set ignore_signature_check=true (for emulate)
  --limit N                Maximum number of results
  --before-lt N            Return events before this logical time
  --after-lt N             Return events after this logical time
  --start-date TIMESTAMP   Start date as Unix timestamp
  --end-date TIMESTAMP     End date as Unix timestamp
  --subject-only           Return only events where the account is the subject
  --testnet                Use testnet API
  --help                   Show this help message
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

ACTION=""
EVENT_ID=""
ACCOUNT=""
BOC=""
IGNORE_SIGNATURE=false
LIMIT=""
BEFORE_LT=""
AFTER_LT=""
START_DATE=""
END_DATE=""
SUBJECT_ONLY=false

while [ $# -gt 0 ]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --event-id)
            EVENT_ID="$2"
            shift 2
            ;;
        --account)
            ACCOUNT="$2"
            shift 2
            ;;
        --boc)
            BOC="$2"
            shift 2
            ;;
        --ignore-signature)
            IGNORE_SIGNATURE=true
            shift
            ;;
        --limit)
            LIMIT="$2"
            shift 2
            ;;
        --before-lt)
            BEFORE_LT="$2"
            shift 2
            ;;
        --after-lt)
            AFTER_LT="$2"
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
        --subject-only)
            SUBJECT_ONLY=true
            shift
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

    if [ -n "$BEFORE_LT" ]; then
        qs="${qs}${sep}before_lt=${BEFORE_LT}"
        sep="&"
    fi
    if [ -n "$AFTER_LT" ]; then
        qs="${qs}${sep}after_lt=${AFTER_LT}"
        sep="&"
    fi
    if [ -n "$LIMIT" ]; then
        qs="${qs}${sep}limit=${LIMIT}"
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
    if [ "$SUBJECT_ONLY" = true ]; then
        qs="${qs}${sep}subject_only=true"
        sep="&"
    fi

    echo "$qs"
}

case "$ACTION" in
    get)
        if [ -z "$EVENT_ID" ]; then
            echo "Error: --event-id is required for action 'get'" >&2
            exit 1
        fi
        tonapi_get "/v2/events/${EVENT_ID}" | format_json
        ;;

    emulate)
        if [ -z "$BOC" ]; then
            echo "Error: --boc is required for action 'emulate'" >&2
            exit 1
        fi
        QS=""
        if [ "$IGNORE_SIGNATURE" = true ]; then
            QS="?ignore_signature_check=true"
        fi
        BODY="{\"boc\":\"${BOC}\"}"
        tonapi_post "/v2/events/emulate${QS}" "$BODY" | format_json
        ;;

    account-events)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'account-events'" >&2
            exit 1
        fi
        QS=$(build_query_string)
        tonapi_get "/v2/accounts/${ACCOUNT}/events${QS}" | format_json
        ;;

    account-event)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'account-event'" >&2
            exit 1
        fi
        if [ -z "$EVENT_ID" ]; then
            echo "Error: --event-id is required for action 'account-event'" >&2
            exit 1
        fi
        tonapi_get "/v2/accounts/${ACCOUNT}/events/${EVENT_ID}" | format_json
        ;;

    account-emulate)
        if [ -z "$ACCOUNT" ]; then
            echo "Error: --account is required for action 'account-emulate'" >&2
            exit 1
        fi
        if [ -z "$BOC" ]; then
            echo "Error: --boc is required for action 'account-emulate'" >&2
            exit 1
        fi
        QS=""
        if [ "$IGNORE_SIGNATURE" = true ]; then
            QS="?ignore_signature_check=true"
        fi
        BODY="{\"boc\":\"${BOC}\"}"
        tonapi_post "/v2/accounts/${ACCOUNT}/events/emulate${QS}" "$BODY" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
