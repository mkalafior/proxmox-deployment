#!/bin/bash
set -e

# Configuration
VM_ID=200
NODE="proxmox"
TOKEN="root@pam!deploy-root=04fdca05-e428-4474-99a4-f1d9bada3c0e"
HOST="192.168.1.99"

echo "🔍 Testing IP Discovery for VM $VM_ID"
echo "========================================"

# Get the API response
echo "📡 Making API call to guest agent..."
RESPONSE=$(curl -k -s -H "Authorization: PVEAPIToken=$TOKEN" \
  "https://$HOST:8006/api2/json/nodes/$NODE/qemu/$VM_ID/agent/network-get-interfaces")

echo "✅ API Response received"
echo ""

# Save response to file
echo "$RESPONSE" > /tmp/vm_interfaces_response.json
echo "💾 Response saved to: /tmp/vm_interfaces_response.json"
echo ""

# Pretty print the response
echo "🔍 COMPLETE API RESPONSE:"
echo "========================="
echo "$RESPONSE" | python3 -m json.tool
echo ""

# Test our extraction methods using jq
echo "🧪 TESTING IP EXTRACTION METHODS:"
echo "=================================="

# Method 1: eth0 interface
echo "Method 1 (eth0):"
ETH0_IP=$(echo "$RESPONSE" | jq -r '.data.result[] | select(.name == "eth0") | .["ip-addresses"][]? | select(.["ip-address-type"] == "ipv4") | .["ip-address"]' 2>/dev/null || echo "not found")
echo "  Result: $ETH0_IP"

# Method 2: ens18 interface  
echo "Method 2 (ens18):"
ENS18_IP=$(echo "$RESPONSE" | jq -r '.data.result[] | select(.name == "ens18") | .["ip-addresses"][]? | select(.["ip-address-type"] == "ipv4") | .["ip-address"]' 2>/dev/null || echo "not found")
echo "  Result: $ENS18_IP"

# Method 3: any non-loopback interface
echo "Method 3 (any non-lo):"
ANY_IP=$(echo "$RESPONSE" | jq -r '.data.result[] | select(.name != "lo") | .["ip-addresses"][]? | select(.["ip-address-type"] == "ipv4" and (.["ip-address"] | startswith("127.") | not)) | .["ip-address"]' 2>/dev/null | head -1 || echo "not found")
echo "  Result: $ANY_IP"

# Method 4: Direct array access (result[1])
echo "Method 4 (direct array access):"
DIRECT_IP=$(echo "$RESPONSE" | jq -r '.data.result[1]?["ip-addresses"][0]?["ip-address"] // "not found"' 2>/dev/null || echo "not found")
echo "  Result: $DIRECT_IP"

# Method 5: First IPv4 from any interface (excluding loopback)
echo "Method 5 (first IPv4 non-loopback):"
FIRST_IP=$(echo "$RESPONSE" | jq -r '[.data.result[] | select(.name != "lo") | .["ip-addresses"][]? | select(.["ip-address-type"] == "ipv4" and (.["ip-address"] | startswith("127.") | not)) | .["ip-address"]][0] // "not found"' 2>/dev/null || echo "not found")
echo "  Result: $FIRST_IP"

echo ""
echo "📊 SUMMARY:"
echo "==========="
echo "VM ID: $VM_ID"
echo "Node: $NODE"
echo "API Status: $(echo "$RESPONSE" | jq -r 'if has("data") then "200 OK" else "ERROR" end')"
echo "Total Interfaces: $(echo "$RESPONSE" | jq -r '.data.result | length' 2>/dev/null || echo "unknown")"
echo "Response: $RESPONSE"

# Determine which method worked
DISCOVERED_IP=""
METHOD_USED=""

if [ "$ENS18_IP" != "not found" ] && [ "$ENS18_IP" != "" ]; then
    DISCOVERED_IP="$ENS18_IP"
    METHOD_USED="Method 2 (ens18)"
elif [ "$ETH0_IP" != "not found" ] && [ "$ETH0_IP" != "" ]; then
    DISCOVERED_IP="$ETH0_IP"
    METHOD_USED="Method 1 (eth0)"
elif [ "$ANY_IP" != "not found" ] && [ "$ANY_IP" != "" ]; then
    DISCOVERED_IP="$ANY_IP"
    METHOD_USED="Method 3 (any non-lo)"
elif [ "$DIRECT_IP" != "not found" ] && [ "$DIRECT_IP" != "" ]; then
    DISCOVERED_IP="$DIRECT_IP"
    METHOD_USED="Method 4 (direct access)"
elif [ "$FIRST_IP" != "not found" ] && [ "$FIRST_IP" != "" ]; then
    DISCOVERED_IP="$FIRST_IP"
    METHOD_USED="Method 5 (first IPv4)"
fi

if [ "$DISCOVERED_IP" != "" ]; then
    echo "✅ SUCCESS: IP discovered: $DISCOVERED_IP"
    echo "🎯 Method used: $METHOD_USED"
else
    echo "❌ FAILED: No IP address discovered"
fi

echo ""
echo "🔧 Files created:"
echo "- /tmp/vm_interfaces_response.json (raw API response)"
echo ""
echo "💡 To test Ansible Jinja2 filters, check the response file and compare with our extraction methods."