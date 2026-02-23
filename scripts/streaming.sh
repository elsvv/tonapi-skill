#!/bin/bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"
eval "set -- $(strip_testnet_flag "$@")"

usage() {
    cat <<EOF
Usage: streaming.sh [--testnet] --action ACTION [OPTIONS]

Stream real-time data from TonAPI SSE endpoints.

Actions:
  blocks        Stream new blocks (GET /v2/sse/blocks)
  transactions  Stream finalized transactions (GET /v2/sse/accounts/transactions)
  traces        Stream completed traces (GET /v2/sse/accounts/traces)
  mempool       Stream pending inbound messages (GET /v2/sse/mempool)

Options:
  --action ACTION         Required. One of: blocks, transactions, traces, mempool
  --accounts ADDR1,ADDR2  Comma-separated account addresses, or ALL (for transactions, traces, mempool)
  --operations OP1,OP2    Comma-separated operation filters for transactions action
                          Examples: JettonTransfer, 0x0524c7ae, StonfiSwap
  --workchain N           Workchain filter for blocks action (e.g. -1 for masterchain)
  --testnet               Use testnet network
  --help                  Show this help message

Examples:
  streaming.sh --action blocks
  streaming.sh --action blocks --workchain -1
  streaming.sh --action transactions --accounts ALL
  streaming.sh --action transactions --accounts EQAbc...,EQDef... --operations JettonTransfer,StonfiSwap
  streaming.sh --action traces --accounts ALL
  streaming.sh --action mempool
  streaming.sh --action mempool --accounts EQAbc...
EOF
    exit "${1:-0}"
}

if [ $# -eq 0 ]; then
    usage 1
fi

action=""
accounts=""
operations=""
workchain=""

while [ $# -gt 0 ]; do
    case "$1" in
        --help)
            usage 0
            ;;
        --action)
            action="$2"
            shift 2
            ;;
        --accounts)
            accounts="$2"
            shift 2
            ;;
        --operations)
            operations="$2"
            shift 2
            ;;
        --workchain)
            workchain="$2"
            shift 2
            ;;
        *)
            echo "Unknown argument: $1" >&2
            echo "Run with --help for usage." >&2
            usage 1
            ;;
    esac
done

if [ -z "$action" ]; then
    echo "Error: --action is required." >&2
    echo "Run with --help for usage." >&2
    usage 1
fi

case "$action" in
    blocks)
        QS=""
        [[ -n "$workchain" ]] && QS="?workchain=${workchain}"
        echo "Streaming blocks from: ${TONAPI_BASE}/v2/sse/blocks" >&2
        tonapi_sse "/v2/sse/blocks" "$QS"
        ;;
    transactions)
        if [[ -z "$accounts" ]]; then
            echo "Error: --accounts is required for transactions action (use ALL for all accounts)" >&2
            exit 1
        fi
        QS="?accounts=${accounts}"
        [[ -n "$operations" ]] && QS="${QS}&operations=${operations}"
        echo "Streaming transactions from: ${TONAPI_BASE}/v2/sse/accounts/transactions" >&2
        tonapi_sse "/v2/sse/accounts/transactions" "$QS"
        ;;
    traces)
        if [[ -z "$accounts" ]]; then
            echo "Error: --accounts is required for traces action (use ALL for all accounts)" >&2
            exit 1
        fi
        echo "Streaming traces from: ${TONAPI_BASE}/v2/sse/accounts/traces" >&2
        tonapi_sse "/v2/sse/accounts/traces" "?accounts=${accounts}"
        ;;
    mempool)
        QS=""
        [[ -n "$accounts" ]] && QS="?accounts=${accounts}"
        echo "Streaming mempool from: ${TONAPI_BASE}/v2/sse/mempool" >&2
        tonapi_sse "/v2/sse/mempool" "$QS"
        ;;
    *)
        echo "Error: Unknown action '${action}'" >&2
        usage 1
        ;;
esac
