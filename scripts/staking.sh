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
  pools              Get all staking pools
  pool               Get staking pool info by address
  pool-history       Get staking pool history by address
  nominator-pools    Get pools where a nominator account participates

Options:
  --action ACTION          Action to perform (required)
  --account ADDR           Pool or nominator account address
  --available-for ADDR     Filter pools available for this address
  --include-unverified     Include unverified pools in results (flag)
  --help                   Show this help message

Examples:
  $(basename "$0") --action pools
  $(basename "$0") --action pools --available-for EQDtFpEwcFAEcRe5mLVh2N6C0x-_hJEM7W61_JLnSF74p4q2
  $(basename "$0") --action pools --include-unverified
  $(basename "$0") --action pool --account EQDtFpEwcFAEcRe5mLVh2N6C0x-_hJEM7W61_JLnSF74p4q2
  $(basename "$0") --action pool-history --account EQDtFpEwcFAEcRe5mLVh2N6C0x-_hJEM7W61_JLnSF74p4q2
  $(basename "$0") --action nominator-pools --account EQDtFpEwcFAEcRe5mLVh2N6C0x-_hJEM7W61_JLnSF74p4q2
EOF
    exit "${1:-0}"
}

if [[ $# -eq 0 ]]; then
    usage 1
fi

ACTION=""
ACCOUNT=""
AVAILABLE_FOR=""
INCLUDE_UNVERIFIED=false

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
        --available-for)
            AVAILABLE_FOR="$2"
            shift 2
            ;;
        --include-unverified)
            INCLUDE_UNVERIFIED=true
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

if [[ -z "$ACTION" ]]; then
    echo "Error: --action is required" >&2
    usage 1
fi

case "$ACTION" in
    pools)
        PARAMS=()
        if [[ -n "$AVAILABLE_FOR" ]]; then
            PARAMS+=("available_for=${AVAILABLE_FOR}")
        fi
        if [[ "$INCLUDE_UNVERIFIED" == true ]]; then
            PARAMS+=("include_unverified=true")
        fi
        if [[ ${#PARAMS[@]} -gt 0 ]]; then
            QUERY=$(build_query "${PARAMS[@]}")
        else
            QUERY=""
        fi
        tonapi_get "/v2/staking/pools" "$QUERY" | format_json
        ;;

    pool)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'pool'" >&2
            exit 1
        fi
        tonapi_get "/v2/staking/pool/${ACCOUNT}" | format_json
        ;;

    pool-history)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'pool-history'" >&2
            exit 1
        fi
        tonapi_get "/v2/staking/pool/${ACCOUNT}/history" | format_json
        ;;

    nominator-pools)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'nominator-pools'" >&2
            exit 1
        fi
        tonapi_get "/v2/staking/nominator/${ACCOUNT}/pools" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
