#!/bin/bash

# Test different net0 formats
TOKEN_ID="root@pam!deploy-root"
TOKEN_SECRET="04fdca05-e428-4474-99a4-f1d9bada3c0e"
PROXMOX_HOST="192.168.1.99"

echo "Testing different net0 formats..."

# Clean up any existing test VMs first
for vmid in 203 204 205 206; do
    curl -k -s -X DELETE \
      -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
      "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu/${vmid}" >/dev/null 2>&1
done

echo "Test 1: net0=virtio (vmid=203)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=203&name=test-net1&memory=1024&cores=1&scsi0=local-lvm:10&net0=virtio" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n\nTest 2: net0=model=virtio (vmid=204)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=204&name=test-net2&memory=1024&cores=1&scsi0=local-lvm:10&net0=model=virtio" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n\nTest 3: net0=model=virtio,bridge=vmbr0 (vmid=205)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=205&name=test-net3&memory=1024&cores=1&scsi0=local-lvm:10&net0=model=virtio,bridge=vmbr0" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n\nTest 4: URL encoded net0 (vmid=206)"
curl -k -s -X POST \
  -H "Authorization: PVEAPIToken=${TOKEN_ID}=${TOKEN_SECRET}" \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "vmid=206&name=test-net4&memory=1024&cores=1&scsi0=local-lvm:10&net0=model%3Dvirtio%2Cbridge%3Dvmbr0" \
  "https://${PROXMOX_HOST}:8006/api2/json/nodes/pve/qemu"

echo -e "\n\nDone."
