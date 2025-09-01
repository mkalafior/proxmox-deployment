#!/bin/bash

# Test QEMU VM creation API
TOKEN_ID="root@pam!deploy-root"
TOKEN_SECRET="04fdca05-e428-4474-99a4-f1d9bada3c0e"
PROXMOX_HOST="192.168.1.99"

echo "Testing basic QEMU VM creation..."

# Test 1: Minimal VM
echo "Test 1: Minimal VM (vmid=200)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=200&name=test-minimal&memory=1024&cores=1" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n\nTest 2: VM with storage (vmid=201)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=201&name=test-storage&memory=1024&cores=1&scsi0=local-lvm:10" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n\nTest 3: VM with network (vmid=202)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=202&name=test-network&memory=1024&cores=1&scsi0=local-lvm:10&net0=virtio,bridge=vmbr0" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n\nDone."
