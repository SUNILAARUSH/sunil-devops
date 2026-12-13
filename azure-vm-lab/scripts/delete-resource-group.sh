#!/usr/bin/env bash
set -euo pipefail
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
echo "DANGER: this permanently deletes resource group $RESOURCE_GROUP and all resources and data inside it."
read -r -p "Type DELETE-$RESOURCE_GROUP to continue: " CONFIRM
[[ "$CONFIRM" == "DELETE-$RESOURCE_GROUP" ]] || { echo "Cancelled."; exit 0; }
az group delete --name "$RESOURCE_GROUP" --yes --no-wait
echo "Deletion requested."
