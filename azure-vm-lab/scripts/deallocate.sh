#!/usr/bin/env bash
set -euo pipefail
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
VM_NAME="${VM_NAME:-vm-lab-01}"
echo "Deallocating $VM_NAME in $RESOURCE_GROUP. Compute billing stops when deallocation completes; disks and public IP may still cost money."
read -r -p "Type DEALLOCATE to continue: " CONFIRM
[[ "$CONFIRM" == "DEALLOCATE" ]] || { echo "Cancelled."; exit 0; }
az vm deallocate --resource-group "$RESOURCE_GROUP" --name "$VM_NAME"
