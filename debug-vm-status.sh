#!/bin/bash
set -e

# Configuration
VM_ID=200
NODE="pve"
TOKEN="root@pam!deploy-root=04fdca05-e428-4474-99a4-f1d9bada3c0e"
HOST="192.168.1.99"

echo "🔍 VM Status Debug for VM $VM_ID"
echo "================================="

echo "1️⃣ VM Current Status:"
curl -k -s -H "Authorization: PVEAPIToken=$TOKEN" \
  "https://$HOST:8006/api2/json/nodes/$NODE/qemu/$VM_ID/status/current" | python3 -m json.tool

echo ""
echo "2️⃣ Guest Agent Info:"
curl -k -s -H "Authorization: PVEAPIToken=$TOKEN" \
  "https://$HOST:8006/api2/json/nodes/$NODE/qemu/$VM_ID/agent/info" | python3 -m json.tool

echo ""
echo "3️⃣ Guest Agent Ping:"
curl -k -s -H "Authorization: PVEAPIToken=$TOKEN" \
  "https://$HOST:8006/api2/json/nodes/$NODE/qemu/$VM_ID/agent/ping" | python3 -m json.tool

echo ""
echo "4️⃣ Network Interfaces (the failing call):"
curl -k -s -H "Authorization: PVEAPIToken=$TOKEN" \
  "https://$HOST:8006/api2/json/nodes/$NODE/qemu/$VM_ID/agent/network-get-interfaces" | python3 -m json.tool
