#!/bin/bash

# Test standard format as per web search results
TOKEN_ID="root@pam!deploy-root"
TOKEN_SECRET="04fdca05-e428-4474-99a4-f1d9bada3c0e"
PROXMOX_HOST="192.168.1.99"

echo "Testing standard format from web search results..."

# Clean up test VM first
curl -k -s -X DELETE \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu/211" >/dev/null 2>&1

echo "Creating VM with standard format: net0=virtio,bridge=vmbr0 + ide2=ISO"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=211" \
  -d "name=standard-test" \
  -d "memory=2048" \
  -d "cores=2" \
  -d "net0=virtio,bridge=vmbr0" \
  -d "ide2=local:iso/debian-13-netinst.iso,media=cdrom" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\nDone."
