#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: blockchain.sh --action ACTION [options] [--testnet]

Actions:
  masterchain-head          GET /v2/blockchain/masterchain-head
  block                     GET /v2/blockchain/blocks/{block_id}
  block-transactions        GET /v2/blockchain/blocks/{block_id}/transactions
  shards                    GET /v2/blockchain/masterchain/{seqno}/shards
  blocks                    GET /v2/blockchain/masterchain/{seqno}/blocks
  transactions              GET /v2/blockchain/masterchain/{seqno}/transactions
  config                    GET /v2/blockchain/config
  config-by-block           GET /v2/blockchain/masterchain/{seqno}/config
  transaction               GET /v2/blockchain/transactions/{transaction_id}
  msg-transaction           GET /v2/blockchain/messages/{msg_id}/transaction
  account-raw               GET /v2/blockchain/accounts/{account_id}
  account-transactions      GET /v2/blockchain/accounts/{account_id}/transactions
  inspect                   GET /v2/blockchain/accounts/{account_id}/inspect
  run-method                GET /v2/blockchain/accounts/{account_id}/methods/{method_name}
  send                      POST /v2/blockchain/message
  validators                GET /v2/blockchain/validators
  reduced-blocks            GET /v2/blockchain/reduced/blocks?from=X&to=Y

Options:
  --action ACTION           Action to perform (required)
  --block-id ID             Block ID
  --seqno N                 Masterchain sequence number
  --tx-hash HASH            Transaction hash
  --msg-hash HASH           Message hash
  --account ADDR            Account address
  --method NAME             Method name (for run-method)
  --args ARG1,ARG2,...      Comma-separated args (for run-method)
  --boc BASE64              Base64-encoded BOC (for send)
  --batch BOC1,BOC2,...     Comma-separated BOCs for batch send (max 5)
  --limit N                 Result limit (max 1000 for account-transactions)
  --before-lt N             Before logical time
  --after-lt N              After logical time
  --sort-order asc|desc     Sort order
  --from N                  From seqno (for reduced-blocks)
  --to N                    To seqno (for reduced-blocks)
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
SEQNO=""
TX_HASH=""
MSG_HASH=""
ACCOUNT=""
METHOD=""
ARGS=""
BOC=""
BATCH=""
LIMIT=""
BEFORE_LT=""
AFTER_LT=""
SORT_ORDER=""
FROM_SEQNO=""
TO_SEQNO=""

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
        --seqno)
            SEQNO="$2"
            shift 2
            ;;
        --tx-hash)
            TX_HASH="$2"
            shift 2
            ;;
        --msg-hash)
            MSG_HASH="$2"
            shift 2
            ;;
        --account)
            ACCOUNT="$2"
            shift 2
            ;;
        --method)
            METHOD="$2"
            shift 2
            ;;
        --args)
            ARGS="$2"
            shift 2
            ;;
        --boc)
            BOC="$2"
            shift 2
            ;;
        --batch)
            BATCH="$2"
            shift 2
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
        --sort-order)
            SORT_ORDER="$2"
            shift 2
            ;;
        --from)
            FROM_SEQNO="$2"
            shift 2
            ;;
        --to)
            TO_SEQNO="$2"
            shift 2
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
    masterchain-head)
        tonapi_get "/v2/blockchain/masterchain-head" | format_json
        ;;

    block)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'block'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/blocks/${BLOCK_ID}" | format_json
        ;;

    block-transactions)
        if [[ -z "$BLOCK_ID" ]]; then
            echo "Error: --block-id is required for action 'block-transactions'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/blocks/${BLOCK_ID}/transactions" | format_json
        ;;

    shards)
        if [[ -z "$SEQNO" ]]; then
            echo "Error: --seqno is required for action 'shards'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/masterchain/${SEQNO}/shards" | format_json
        ;;

    blocks)
        if [[ -z "$SEQNO" ]]; then
            echo "Error: --seqno is required for action 'blocks'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/masterchain/${SEQNO}/blocks" | format_json
        ;;

    transactions)
        if [[ -z "$SEQNO" ]]; then
            echo "Error: --seqno is required for action 'transactions'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/masterchain/${SEQNO}/transactions" | format_json
        ;;

    config)
        tonapi_get "/v2/blockchain/config" | format_json
        ;;

    config-by-block)
        if [[ -z "$SEQNO" ]]; then
            echo "Error: --seqno is required for action 'config-by-block'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/masterchain/${SEQNO}/config" | format_json
        ;;

    transaction)
        if [[ -z "$TX_HASH" ]]; then
            echo "Error: --tx-hash is required for action 'transaction'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/transactions/${TX_HASH}" | format_json
        ;;

    msg-transaction)
        if [[ -z "$MSG_HASH" ]]; then
            echo "Error: --msg-hash is required for action 'msg-transaction'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/messages/${MSG_HASH}/transaction" | format_json
        ;;

    account-raw)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'account-raw'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/accounts/${ACCOUNT}" | format_json
        ;;

    account-transactions)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'account-transactions'." >&2
            exit 1
        fi
        params=()
        [[ -n "$AFTER_LT" ]]   && params+=("after_lt=${AFTER_LT}")
        [[ -n "$BEFORE_LT" ]]  && params+=("before_lt=${BEFORE_LT}")
        [[ -n "$LIMIT" ]]      && params+=("limit=${LIMIT}")
        [[ -n "$SORT_ORDER" ]] && params+=("sort_order=${SORT_ORDER}")
        if [[ ${#params[@]} -gt 0 ]]; then
            query=$(build_query "${params[@]}")
        else
            query=""
        fi
        tonapi_get "/v2/blockchain/accounts/${ACCOUNT}/transactions" "$query" | format_json
        ;;

    inspect)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'inspect'." >&2
            exit 1
        fi
        tonapi_get "/v2/blockchain/accounts/${ACCOUNT}/inspect" | format_json
        ;;

    run-method)
        if [[ -z "$ACCOUNT" ]]; then
            echo "Error: --account is required for action 'run-method'." >&2
            exit 1
        fi
        if [[ -z "$METHOD" ]]; then
            echo "Error: --method is required for action 'run-method'." >&2
            exit 1
        fi
        query=""
        if [[ -n "$ARGS" ]]; then
            IFS=',' read -ra arg_list <<< "$ARGS"
            first=true
            for arg in "${arg_list[@]}"; do
                if [[ "$first" == true ]]; then
                    query="?args=${arg}"
                    first=false
                else
                    query+="&args=${arg}"
                fi
            done
        fi
        tonapi_get "/v2/blockchain/accounts/${ACCOUNT}/methods/${METHOD}" "$query" | format_json
        ;;

    send)
        if [[ -n "$BATCH" ]]; then
            IFS=',' read -ra boc_list <<< "$BATCH"
            if [[ ${#boc_list[@]} -gt 5 ]]; then
                echo "Error: --batch supports a maximum of 5 BOCs." >&2
                exit 1
            fi
            json_bocs=""
            for boc_item in "${boc_list[@]}"; do
                if [[ -n "$json_bocs" ]]; then
                    json_bocs+=","
                fi
                json_bocs+="\"${boc_item}\""
            done
            body="{\"batch\":[${json_bocs}]}"
        elif [[ -n "$BOC" ]]; then
            body="{\"boc\":\"${BOC}\"}"
        else
            echo "Error: --boc or --batch is required for action 'send'." >&2
            exit 1
        fi
        tonapi_post "/v2/blockchain/message" "$body" | format_json
        ;;

    validators)
        tonapi_get "/v2/blockchain/validators" | format_json
        ;;

    reduced-blocks)
        if [[ -z "$FROM_SEQNO" ]] || [[ -z "$TO_SEQNO" ]]; then
            echo "Error: --from and --to are required for action 'reduced-blocks'." >&2
            exit 1
        fi
        query=$(build_query "from=${FROM_SEQNO}" "to=${TO_SEQNO}")
        tonapi_get "/v2/blockchain/reduced/blocks" "$query" | format_json
        ;;

    *)
        echo "Error: Unknown action: $ACTION" >&2
        echo "Run with --help for usage." >&2
        exit 1
        ;;
esac
