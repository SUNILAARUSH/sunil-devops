#!/usr/bin/env bash
set -euo pipefail
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
VM_NAME="${VM_NAME:-vm-lab-01}"
az vm show --show-details --resource-group "$RESOURCE_GROUP" --name "$VM_NAME" \
  --query '{name:name,powerState:powerState,publicIps:publicIps,location:location,vmSize:hardwareProfile.vmSize}' -o table
