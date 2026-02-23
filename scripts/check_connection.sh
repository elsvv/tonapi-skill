#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
source "$SCRIPT_DIR/common.sh"
load_config
parse_network_flag "$@"

echo "Checking TonAPI connection..."
echo "Network: ${TONAPI_BASE}"
echo ""

response=$(tonapi_get "/v2/status")

rest_online=$(json_value "$response" "rest_online")
last_seqno=$(json_value "$response" "last_known_masterchain_seqno")

if [[ "$rest_online" == "true" ]]; then
    echo "Status: ONLINE"
    echo "Last masterchain seqno: $last_seqno"
    echo ""
    echo "Token is valid. TonAPI is accessible."
else
    echo "Status: OFFLINE or token invalid"
    echo "Response: $response"
    exit 1
fi
