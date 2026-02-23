#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: liteserver.sh --action ACTION [options] [--testnet]

Actions:
  masterchain-info          GET /v2/liteserver/get_masterchain_info
  masterchain-info-ext      GET /v2/liteserver/get_masterchain_info_ext
  time                      GET /v2/liteserver/get_time
  block                     GET /v2/liteserver/get_block/{block_id}
  state                     GET /v2/liteserver/get_state/{block_id}
  block-header              GET /v2/liteserver/get_block_header/{block_id}
  account-state             GET /v2/liteserver/get_account_state/{account_id}
  shard-info                GET /v2/liteserver/get_shard_info/{block_id}
  all-shards-info           GET /v2/liteserver/get_all_shards_info/{block_id}
  transactions              GET /v2/liteserver/get_transactions/{account_id} (params: count, lt, hash)
  list-block-transactions   GET /v2/liteserver/list_block_transactions/{block_id} (params: count, offset, account_id, lt)
  block-proof               GET /v2/liteserver/get_block_proof (params: known_block, target_block)
  config                    GET /v2/liteserver/get_config_all/{block_id}
  shard-block-proof         GET /v2/liteserver/get_shard_block_proof/{block_id}
  out-msg-queue             GET /v2/liteserver/get_out_msg_queue_sizes
  send-message              POST /v2/liteserver/send_message

Options:
  --action ACTION           Action to perform (required)
  --block-id ID             Block ID in format (workchain,shard,seqno)
  --account ADDR            Account address
  --count N                 Number of results
  --lt N                    Logical time
  --hash HASH               Transaction hash
  --offset N                Offset for list-block-transactions
  --known-block ID          Known block ID (for block-proof)
  --target-block ID         Target block ID (for block-proof)
  --boc BASE64              Base64-encoded BOC (for send-message)
  --testnet                 Use testnet endpoint
  --help                    Show this help
EOF
    exit "${1:-0}"
}

if [[ $# -eq 0 ]]; then
    usage 1
fi

ACTION=""
BLOCK_ID=""
ACCOUNT=""
COUNT=""
LT=""
HASH=""
OFFSET=""
KNOWN_BLOCK=""
TARGET_BLOCK=""
BOC=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --block-id)
            BLOCK_ID="$2"
            shift 2
            ;;
        --account)
            ACCOUNT="$2"
            shift 2
            ;;
        --count)
            COUNT="$2"
            shift 2
            ;;
        --lt)
            LT="$2"
            shift 2
            ;;
        --hash)
            HASH="$2"
            shift 2
            ;;
        --offset)
            OFFSET="$2"
            shift 2
            ;;
        --known-block)
            KNOWN_BLOCK="$2"
            shift 2
            ;;
        --target-block)
            TARGET_BLOCK="$2"
            shift 2
            ;;
        --boc)
            BOC="$2"
            shift 2
            ;;
        --help)
            usage 0
            ;;
        *)
            echo "Error: Unknown option: $1" >&2
            echo "Run with --help for usage." >&2
            usage 1
            ;;
    esac
done

if [[ -z "$ACTION" ]]; then
    echo "Error: --action is required." >&2
    echo "Run with --help for usage." >&2
    usage 1
fi

case "$ACTION" in
    masterchain-info)
        tonapi_get "/v2/liteserver/get_masterchain_info" | format_json
        ;;

    masterchain-info-ext)
        tonapi_get "/v2/liteserver/get_masterchain_info_ext" | format_json
        ;;

    time)
        tonapi_get "/v2/liteserver/get_time" | format_json
        ;;

    block)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'block'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_block/${BLOCK_ID}" | format_json
        ;;

    state)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'state'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_state/${BLOCK_ID}" | format_json
        ;;

    block-header)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'block-header'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_block_header/${BLOCK_ID}" | format_json
        ;;

    account-state)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'account-state'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_account_state/${ACCOUNT}" | format_json
        ;;

    shard-info)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'shard-info'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_shard_info/${BLOCK_ID}" | format_json
        ;;

    all-shards-info)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'all-shards-info'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_all_shards_info/${BLOCK_ID}" | format_json
        ;;

    transactions)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'transactions'." >&2
            exit 1
        fi
        params=()
        [[ -n "$COUNT" ]] && params+=("count=${COUNT}")
        [[ -n "$LT" ]]    && params+=("lt=${LT}")
        [[ -n "$HASH" ]]  && params+=("hash=${HASH}")
        if [[ ${#params[@]} -gt 0 ]]; then
            query=$(build_query "${params[@]}")
        else
            query=""
        fi
        tonapi_get "/v2/liteserver/get_transactions/${ACCOUNT}" "$query" | format_json
        ;;

    list-block-transactions)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'list-block-transactions'." >&2
            exit 1
        fi
        params=()
        [[ -n "$COUNT" ]]   && params+=("count=${COUNT}")
        [[ -n "$OFFSET" ]]  && params+=("offset=${OFFSET}")
        [[ -n "$ACCOUNT" ]] && params+=("account_id=${ACCOUNT}")
        [[ -n "$LT" ]]      && params+=("lt=${LT}")
        if [[ ${#params[@]} -gt 0 ]]; then
            query=$(build_query "${params[@]}")
        else
            query=""
        fi
        tonapi_get "/v2/liteserver/list_block_transactions/${BLOCK_ID}" "$query" | format_json
        ;;

    block-proof)
        if [[ -z "$KNOWN_BLOCK" ]]; then
            echo "Error: --known-block is required for action 'block-proof'." >&2
            exit 1
        fi
        params=("known_block=${KNOWN_BLOCK}")
        [[ -n "$TARGET_BLOCK" ]] && params+=("target_block=${TARGET_BLOCK}")
        query=$(build_query "${params[@]}")
        tonapi_get "/v2/liteserver/get_block_proof" "$query" | format_json
        ;;

    config)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'config'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_config_all/${BLOCK_ID}" | format_json
        ;;

    shard-block-proof)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'shard-block-proof'." >&2
            exit 1
        fi
        tonapi_get "/v2/liteserver/get_shard_block_proof/${BLOCK_ID}" | format_json
        ;;

    out-msg-queue)
        tonapi_get "/v2/liteserver/get_out_msg_queue_sizes" | format_json
        ;;

    send-message)
        if [[ -z "$BOC" ]]; then
            echo "Error: --boc is required for action 'send-message'." >&2
            exit 1
        fi
        body="{\"body\":\"${BOC}\"}"
        tonapi_post "/v2/liteserver/send_message" "$body" | format_json
        ;;

    *)
        echo "Error: Unknown action: $ACTION" >&2
        echo "Run with --help for usage." >&2
        usage 1
        ;;
esac
