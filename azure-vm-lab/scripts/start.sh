#!/usr/bin/env bash
set -euo pipefail
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
VM_NAME="${VM_NAME:-vm-lab-01}"
az vm start --resource-group "$RESOURCE_GROUP" --name "$VM_NAME"
