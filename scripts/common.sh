#!/bin/bash
# Common functions for TonAPI

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/../config/.env"
CACHE_DIR="$SCRIPT_DIR/../cache"

# Base URLs
TONAPI_MAINNET="https://tonapi.io"
TONAPI_TESTNET="https://testnet.tonapi.io"
TONAPI_WEBHOOKS_MAINNET="https://rt.tonapi.io"
TONAPI_WEBHOOKS_TESTNET="https://rt-testnet.tonapi.io"

# Set after load_config
TONAPI_BASE=""
TONAPI_WEBHOOKS_BASE=""

# Load config and set base URLs
load_config() {
    if [[ -f "$CONFIG_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$CONFIG_FILE"
    fi

    if [[ -z "$TONAPI_TOKEN" ]]; then
        echo "Error: TONAPI_TOKEN not found."
        echo "Set in config/.env or environment. See config/README.md for instructions."
        exit 1
    fi

    # Network selection: env var or default to mainnet
    local network="${TONAPI_NETWORK:-mainnet}"
    if [[ "$network" == "testnet" ]]; then
        TONAPI_BASE="$TONAPI_TESTNET"
        TONAPI_WEBHOOKS_BASE="$TONAPI_WEBHOOKS_TESTNET"
    else
        TONAPI_BASE="$TONAPI_MAINNET"
        TONAPI_WEBHOOKS_BASE="$TONAPI_WEBHOOKS_MAINNET"
    fi
}

# Parse --testnet flag from script args; call AFTER load_config
# Usage: parse_network_flag "$@"
parse_network_flag() {
    for arg in "$@"; do
        if [[ "$arg" == "--testnet" ]]; then
            TONAPI_BASE="$TONAPI_TESTNET"
            TONAPI_WEBHOOKS_BASE="$TONAPI_WEBHOOKS_TESTNET"
            return
        fi
    done
}

# Strip --testnet from args list so scripts don't see it
# Usage: eval "set -- $(strip_testnet_flag "$@")"
strip_testnet_flag() {
    local result=""
    for arg in "$@"; do
        if [[ "$arg" != "--testnet" ]]; then
            # Shell-quote each argument to preserve spaces
            result+=" $(printf '%q' "$arg")"
        fi
    done
    echo "$result"
}

# GET request to TonAPI
# Usage: tonapi_get "/v2/accounts/..." "?limit=10"
tonapi_get() {
    local endpoint="$1"
    local query="${2:-}"

    curl -s -X GET "${TONAPI_BASE}${endpoint}${query}" \
        -H "Authorization: Bearer $TONAPI_TOKEN" \
        -H "Accept: application/json"
}

# POST request to TonAPI
# Usage: tonapi_post "/v2/accounts/_bulk" '{"account_ids":["addr1"]}'
tonapi_post() {
    local endpoint="$1"
    local body="${2:-}"

    if [[ -n "$body" ]]; then
        curl -s -X POST "${TONAPI_BASE}${endpoint}" \
            -H "Authorization: Bearer $TONAPI_TOKEN" \
            -H "Content-Type: application/json" \
            -H "Accept: application/json" \
            -d "$body"
    else
        curl -s -X POST "${TONAPI_BASE}${endpoint}" \
            -H "Authorization: Bearer $TONAPI_TOKEN" \
            -H "Accept: application/json"
    fi
}

# DELETE request to TonAPI
tonapi_delete() {
    local endpoint="$1"

    curl -s -X DELETE "${TONAPI_BASE}${endpoint}" \
        -H "Authorization: Bearer $TONAPI_TOKEN" \
        -H "Accept: application/json"
}

# GET request to Webhooks API (rt.tonapi.io)
tonapi_webhooks_get() {
    local endpoint="$1"
    local query="${2:-}"

    curl -s -X GET "${TONAPI_WEBHOOKS_BASE}${endpoint}${query}" \
        -H "Authorization: Bearer $TONAPI_TOKEN" \
        -H "Accept: application/json"
}

# POST request to Webhooks API
tonapi_webhooks_post() {
    local endpoint="$1"
    local body="${2:-}"

    if [[ -n "$body" ]]; then
        curl -s -X POST "${TONAPI_WEBHOOKS_BASE}${endpoint}" \
            -H "Authorization: Bearer $TONAPI_TOKEN" \
            -H "Content-Type: application/json" \
            -H "Accept: application/json" \
            -d "$body"
    else
        curl -s -X POST "${TONAPI_WEBHOOKS_BASE}${endpoint}" \
            -H "Authorization: Bearer $TONAPI_TOKEN" \
            -H "Accept: application/json"
    fi
}

# DELETE request to Webhooks API
tonapi_webhooks_delete() {
    local endpoint="$1"

    curl -s -X DELETE "${TONAPI_WEBHOOKS_BASE}${endpoint}" \
        -H "Authorization: Bearer $TONAPI_TOKEN" \
        -H "Accept: application/json"
}

# SSE streaming request (unbuffered)
# Usage: tonapi_sse "/v2/sse/accounts/transactions" "?accounts=ALL"
tonapi_sse() {
    local endpoint="$1"
    local query="${2:-}"

    local separator="&"
    [[ -z "$query" || "$query" != *"?"* ]] && separator="?"
    curl -s -N "${TONAPI_BASE}${endpoint}${query}${separator}token=${TONAPI_TOKEN}"
}

# Format JSON output (pretty print if jq available)
format_json() {
    if command -v jq &>/dev/null; then
        jq '.'
    else
        cat
    fi
}

# Extract JSON value using grep/sed (no jq dependency)
json_value() {
    local json="$1"
    local key="$2"
    echo "$json" | grep -o "\"$key\":[^,}]*" | head -1 | sed 's/.*://' | tr -d '"[:space:]'
}

# Format number with thousands separator
format_number() {
    local num="$1"
    printf "%'d" "$num" 2>/dev/null || echo "$num"
}

# URL-encode a string
urlencode() {
    local str="$1"
    python3 -c "import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1], safe=''))" "$str"
}

# Build query string from key=value params
# Usage: build_query "limit=10" "offset=0"
build_query() {
    if [[ $# -eq 0 ]]; then
        echo ""
        return
    fi
    local query="?"
    local first=true
    for param in "$@"; do
        if [[ "$first" == true ]]; then
            query+="$param"
            first=false
        else
            query+="&$param"
        fi
    done
    echo "$query"
}

# Convert nanoTON to TON (9 decimal places)
nano_to_ton() {
    local nano="$1"
    if command -v python3 &>/dev/null; then
        python3 -c "import sys; print(f'{int(sys.argv[1]) / 1e9:.9f}')" "$nano"
    else
        echo "${nano} nanoTON"
    fi
}
