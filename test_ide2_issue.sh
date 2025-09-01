#!/bin/bash

# Test IDE2 parameter issue
TOKEN_ID="root@pam!deploy-root"
TOKEN_SECRET="04fdca05-e428-4474-99a4-f1d9bada3c0e"
PROXMOX_HOST="192.168.1.99"

echo "Testing IDE2 parameter..."

# Clean up test VMs first
for vmid in 214 215; do
    curl -k -s -X DELETE \
      -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
      "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu/${vmid}" >/dev/null 2>&1
done

echo "Test 1: VM without IDE2"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=214&name=no-ide2&memory=1024&cores=1&scsi0=local-lvm:10" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\nTest 2: VM with IDE2 (URL encoded)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=215&name=with-ide2&memory=1024&cores=1&scsi0=local-lvm:10&ide2=local:iso/debian-13.0.0-amd64-netinst.iso%2Cmedia%3Dcdrom" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\nChecking VM 215 config..."
sleep 2
curl -k -s -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu/215/config" | jq '.data.ide2'

echo -e "\nDone."
