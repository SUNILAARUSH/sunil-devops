#!/usr/bin/env bash
set -euo pipefail
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
az vm list --show-details --resource-group "$RESOURCE_GROUP" \
  --query "[].{name:name,powerState:powerState,publicIps:publicIps,location:location,vmSize:hardwareProfile.vmSize}" -o table
