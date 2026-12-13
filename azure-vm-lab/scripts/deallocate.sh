#!/usr/bin/env bash
set -euo pipefail
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
VM_NAME="${VM_NAME:-}"
TARGETS=()
if [[ -n "$VM_NAME" ]]; then
  TARGETS=("$VM_NAME")
else
  while IFS= read -r VM; do
    [[ -n "$VM" ]] && TARGETS+=("$VM")
  done < <(az vm list --resource-group "$RESOURCE_GROUP" --query "[].name" -o tsv)
fi
[[ "${#TARGETS[@]}" -gt 0 ]] || { echo "No VMs found in $RESOURCE_GROUP."; exit 0; }
echo "This will deallocate: ${TARGETS[*]}"
echo "Compute billing stops after deallocation. Disks and public IPs may still cost money."
read -r -p "Type DEALLOCATE to continue: " CONFIRM
[[ "$CONFIRM" == "DEALLOCATE" ]] || { echo "Cancelled."; exit 0; }
for VM in "${TARGETS[@]}"; do
  echo "Deallocating $VM..."
  az vm deallocate --resource-group "$RESOURCE_GROUP" --name "$VM"
done
