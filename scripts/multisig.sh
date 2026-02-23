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
  get      Get multisig account info
  order    Get multisig order

Options:
  --action ACTION    Action to perform (required)
  --account ADDR     Multisig or order account address
  --help             Show this help message

Examples:
  $(basename "$0") --action get --account EQDtFpEwcFAEcRe5mLVh2N6C0x-_hJEM7W61_JLnSF74p4q2
  $(basename "$0") --action order --account EQDtFpEwcFAEcRe5mLVh2N6C0x-_hJEM7W61_JLnSF74p4q2
EOF
    exit "${1:-0}"
}

if [[ $# -eq 0 ]]; then
    usage 1
fi

ACTION=""
ACCOUNT=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --account)
            ACCOUNT="$2"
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
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'get'" >&2
            exit 1
        fi
        tonapi_get "/v2/multisig/${ACCOUNT}" | format_json
        ;;

    order)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'order'" >&2
            exit 1
        fi
        tonapi_get "/v2/multisig/order/${ACCOUNT}" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
