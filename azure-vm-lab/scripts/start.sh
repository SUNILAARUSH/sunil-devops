#!/usr/bin/env bash
set -euo pipefail
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
VM_NAME="${VM_NAME:-}"
if [[ -n "$VM_NAME" ]]; then
  az vm start --resource-group "$RESOURCE_GROUP" --name "$VM_NAME"
else
  VMS=()
  while IFS= read -r VM; do
    [[ -n "$VM" ]] && VMS+=("$VM")
  done < <(az vm list --resource-group "$RESOURCE_GROUP" --query "[].name" -o tsv)
  [[ "${#VMS[@]}" -gt 0 ]] || { echo "No VMs found in $RESOURCE_GROUP."; exit 0; }
  for VM in "${VMS[@]}"; do
    echo "Starting $VM..."
    az vm start --resource-group "$RESOURCE_GROUP" --name "$VM"
  done
fi
