#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: webhooks.sh [--testnet] --action ACTION [OPTIONS]

Actions:
  create                  Create a new webhook
                          Required: --endpoint URL

  list                    List all webhooks

  delete                  Delete a webhook
                          Required: --webhook-id ID

  subscribe-tx            Subscribe to account transactions
                          Required: --webhook-id ID, --accounts ADDR1,ADDR2,...

  unsubscribe-tx          Unsubscribe from account transactions
                          Required: --webhook-id ID, --accounts ADDR1,ADDR2,...

  subscriptions           List account-tx subscriptions for a webhook
                          Required: --webhook-id ID
                          Optional: --offset N, --limit N

  subscribe-contracts     Subscribe to new contract deployments
                          Required: --webhook-id ID

  unsubscribe-contracts   Unsubscribe from new contract deployments
                          Required: --webhook-id ID

  subscribe-opcode        Subscribe to messages with a specific opcode
                          Required: --webhook-id ID, --opcode HEX (e.g. 0x0524c7ae)

  unsubscribe-opcode      Unsubscribe from messages with a specific opcode
                          Required: --webhook-id ID, --opcode HEX (e.g. 0x0524c7ae)

Options:
  --action ACTION          Action to perform (required)
  --webhook-id ID          Webhook ID
  --endpoint URL           Webhook endpoint URL (for create)
  --accounts ADDR1,ADDR2   Comma-separated account addresses (for subscribe/unsubscribe-tx)
  --opcode HEX             Message opcode in hex (e.g. 0x0524c7ae)
  --limit N                Maximum number of results
  --offset N               Number of results to skip
  --testnet                Use testnet API (rt-testnet.tonapi.io)
  --help                   Show this help message
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

ACTION=""
WEBHOOK_ID=""
ENDPOINT=""
ACCOUNTS=""
OPCODE=""
LIMIT=""
OFFSET=""

while [ $# -gt 0 ]; do
    case "$1" in
        --action)
            ACTION="$2"
            shift 2
            ;;
        --webhook-id)
            WEBHOOK_ID="$2"
            shift 2
            ;;
        --endpoint)
            ENDPOINT="$2"
            shift 2
            ;;
        --accounts)
            ACCOUNTS="$2"
            shift 2
            ;;
        --opcode)
            OPCODE="$2"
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

# Build accounts JSON array: [{"account_id": "addr1"}, {"account_id": "addr2"}, ...]
build_accounts_json() {
    local accounts_csv="$1"
    IFS=',' read -ra ADDR_ARRAY <<< "$accounts_csv"
    local json='{"accounts":['
    local first=true
    for addr in "${ADDR_ARRAY[@]}"; do
        addr="${addr// /}"
        if [ -z "$addr" ]; then
            continue
        fi
        if [ "$first" = true ]; then
            json="${json}{\"account_id\":\"${addr}\"}"
            first=false
        else
            json="${json},{\"account_id\":\"${addr}\"}"
        fi
    done
    json="${json}]}"
    echo "$json"
}

case "$ACTION" in
    create)
        if [ -z "$ENDPOINT" ]; then
            echo "Error: --endpoint is required for action 'create'" >&2
            exit 1
        fi
        BODY="{\"endpoint\":\"${ENDPOINT}\"}"
        tonapi_webhooks_post "/webhooks" "$BODY" | format_json
        ;;

    list)
        tonapi_webhooks_get "/webhooks" | format_json
        ;;

    delete)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'delete'" >&2
            exit 1
        fi
        tonapi_webhooks_delete "/webhooks/${WEBHOOK_ID}" | format_json
        ;;

    subscribe-tx)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'subscribe-tx'" >&2
            exit 1
        fi
        if [ -z "$ACCOUNTS" ]; then
            echo "Error: --accounts is required for action 'subscribe-tx'" >&2
            exit 1
        fi
        BODY=$(build_accounts_json "$ACCOUNTS")
        tonapi_webhooks_post "/webhooks/${WEBHOOK_ID}/account-tx/subscribe" "$BODY" | format_json
        ;;

    unsubscribe-tx)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'unsubscribe-tx'" >&2
            exit 1
        fi
        if [ -z "$ACCOUNTS" ]; then
            echo "Error: --accounts is required for action 'unsubscribe-tx'" >&2
            exit 1
        fi
        BODY=$(build_accounts_json "$ACCOUNTS")
        tonapi_webhooks_post "/webhooks/${WEBHOOK_ID}/account-tx/unsubscribe" "$BODY" | format_json
        ;;

    subscriptions)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'subscriptions'" >&2
            exit 1
        fi
        QS=""
        SEP="?"
        if [ -n "$OFFSET" ]; then
            QS="${QS}${SEP}offset=${OFFSET}"
            SEP="&"
        fi
        if [ -n "$LIMIT" ]; then
            QS="${QS}${SEP}limit=${LIMIT}"
            SEP="&"
        fi
        tonapi_webhooks_get "/webhooks/${WEBHOOK_ID}/account-tx/subscriptions" "$QS" | format_json
        ;;

    subscribe-contracts)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'subscribe-contracts'" >&2
            exit 1
        fi
        tonapi_webhooks_post "/webhooks/${WEBHOOK_ID}/subscribe-new-contracts" | format_json
        ;;

    unsubscribe-contracts)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'unsubscribe-contracts'" >&2
            exit 1
        fi
        tonapi_webhooks_post "/webhooks/${WEBHOOK_ID}/unsubscribe-new-contracts" | format_json
        ;;

    subscribe-opcode)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'subscribe-opcode'" >&2
            exit 1
        fi
        if [ -z "$OPCODE" ]; then
            echo "Error: --opcode is required for action 'subscribe-opcode'" >&2
            exit 1
        fi
        # Normalize opcode: ensure it starts with 0x
        case "$OPCODE" in
            0x*|0X*) OPCODE_HEX="$OPCODE" ;;
            *) OPCODE_HEX="0x${OPCODE}" ;;
        esac
        tonapi_webhooks_post "/webhooks/${WEBHOOK_ID}/subscribe-msg-opcode/${OPCODE_HEX}" | format_json
        ;;

    unsubscribe-opcode)
        if [ -z "$WEBHOOK_ID" ]; then
            echo "Error: --webhook-id is required for action 'unsubscribe-opcode'" >&2
            exit 1
        fi
        if [ -z "$OPCODE" ]; then
            echo "Error: --opcode is required for action 'unsubscribe-opcode'" >&2
            exit 1
        fi
        # Normalize opcode: ensure it starts with 0x
        case "$OPCODE" in
            0x*|0X*) OPCODE_HEX="$OPCODE" ;;
            *) OPCODE_HEX="0x${OPCODE}" ;;
        esac
        tonapi_webhooks_post "/webhooks/${WEBHOOK_ID}/unsubscribe-msg-opcode/${OPCODE_HEX}" | format_json
        ;;

    *)
        echo "Error: Unknown action '${ACTION}'" >&2
        usage 1
        ;;
esac
