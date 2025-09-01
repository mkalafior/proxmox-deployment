#!/bin/bash

# Verify current QEMU setup
TOKEN_ID="root@pam!deploy-root"
TOKEN_SECRET="04fdca05-e428-4474-99a4-f1d9bada3c0e"
PROXMOX_HOST="192.168.1.99"

echo "=== Verifying Current QEMU Setup ==="

echo "1. Listing existing QEMU VMs..."
curl -k -s -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu" | jq '.data[] | {vmid, name, status}'

echo -e "\n2. Testing VM creation with current template format..."
echo "Creating test VM with net0=model%3Dvirtio%2Cbridge%3Dvmbr0..."

curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=210&name=format-test&memory=1024&cores=1&scsi0=local-lvm:10&net0=model%3Dvirtio%2Cbridge%3Dvmbr0" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n3. Checking if VM 210 was created..."
sleep 2
curl -k -s -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu/210/config" | jq .

echo -e "\nDone."
