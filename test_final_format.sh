#!/bin/bash

# Test our final format with IDE2 parameter
TOKEN_ID="root@pam!deploy-root"
TOKEN_SECRET="04fdca05-e428-4474-99a4-f1d9bada3c0e"
PROXMOX_HOST="192.168.1.99"

echo "Testing final format with IDE2 parameter..."

# Clean up test VM first
curl -k -s -X DELETE \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu/212" >/dev/null 2>&1

echo "Creating VM with: net0=model%3Dvirtio%2Cbridge%3Dvmbr0 + ide2=local:iso/debian-13-netinst.iso%2Cmedia%3Dcdrom"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=212&name=final-test&memory=2048&cores=2&scsi0=local-lvm:20&net0=model%3Dvirtio%2Cbridge%3Dvmbr0&ide2=local:iso/debian-13-netinst.iso%2Cmedia%3Dcdrom" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\nDone."
