#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: $(basename "$0") [--testnet] --action ACTION [OPTIONS]

Actions:
  status                   Get service status
                           Returns: rest_online, indexing_latency, last_known_masterchain_seqno

  parse-address            Parse an address and display in all formats
                           Required: --address ADDR

  tonconnect-payload       Get a payload for TonConnect

  tonconnect-stateinit     Get account info by state init
                           Required: --state-init BASE64

Options:
  --action ACTION          Action to perform (required)
  --address ADDR           TON account address (for parse-address)
  --state-init BASE64      Base64-encoded state init (for tonconnect-stateinit)
  --testnet                Use testnet API
  --help                   Show this help message

Examples:
  $(basename "$0") --action status
  $(basename "$0") --action parse-address --address "EQDtFpEwcFAEcRe5mLVh2N6C0x-_hJEM7W61_JLnSF74p4q2"
  $(basename "$0") --action tonconnect-payload
  $(basename "$0") --action tonconnect-stateinit --state-init "te6ccgEBAQEAAgAAAA=="
  $(basename "$0") --testnet --action status
EOF
    exit "${1:-0}"
}

if [[ $# -eq 0 ]]; then
    usage 1
fi

ACTION=""
ADDRESS=""
STATE_INIT=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --address)
            ADDRESS="$2"
            shift 2
            ;;
        --state-init)
            STATE_INIT="$2"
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
    status)
        tonapi_get "/v2/status" | format_json
        ;;

    parse-address)
        if [[ -z "$ADDRESS" ]]; then
            echo "Error: --address is required for action 'parse-address'" >&2
            exit 1
        fi
        ENCODED_ADDRESS=$(urlencode "$ADDRESS")
        tonapi_get "/v2/address/${ENCODED_ADDRESS}/parse" | format_json
        ;;

    tonconnect-payload)
        tonapi_get "/v2/tonconnect/payload" | format_json
        ;;

    tonconnect-stateinit)
        if [[ -z "$STATE_INIT" ]]; then
            echo "Error: --state-init is required for action 'tonconnect-stateinit'" >&2
            exit 1
        fi
        BODY="{\"state_init\": \"${STATE_INIT}\"}"
        tonapi_post "/v2/tonconnect/stateinit" "$BODY" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
