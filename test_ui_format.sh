#!/bin/bash

# Test the format from Proxmox UI
TOKEN_ID="root@pam!deploy-root"
TOKEN_SECRET="04fdca05-e428-4474-99a4-f1d9bada3c0e"
PROXMOX_HOST="192.168.1.99"

echo "Testing Proxmox UI format..."

# Clean up test VM first
curl -k -s -X DELETE \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu/213" >/dev/null 2>&1

echo "Creating VM with UI format parameters..."
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=213&name=ui-format-test&memory=2048&cores=2&sockets=1&numa=0&cpu=x86-64-v2-AES&ostype=l26&scsihw=virtio-scsi-single&agent=1&scsi0=local-lvm:32%2Ciothread%3Don&net0=virtio%2Cbridge%3Dvmbr0%2Cfirewall%3D1&ide2=local:iso/debian-13.0.0-amd64-netinst.iso%2Cmedia%3Dcdrom" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\nDone."
