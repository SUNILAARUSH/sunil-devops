#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PARAMS="$ROOT/main.parameters.json"
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
LOCATION="${AZURE_LOCATION:-malaysiawest}"
VM_NAME="${VM_NAME:-vm-lab-01}"
VM_SIZE="${VM_SIZE:-Standard_B1ls2}"
KEY_PATH="${SSH_KEY_PATH:-$HOME/.ssh/azure-vm-lab}"

command -v az >/dev/null 2>&1 || { echo "Azure CLI (az) is required."; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "curl is required."; exit 1; }

echo "Active Azure subscription:"
az account show --query '{name:name,id:id,tenantId:tenantId}' -o table

if [[ ! -f "$KEY_PATH" || ! -f "$KEY_PATH.pub" ]]; then
  echo "Creating an SSH key pair at $KEY_PATH (private key stays on this Mac)."
  mkdir -p "$(dirname "$KEY_PATH")"
  ssh-keygen -t ed25519 -f "$KEY_PATH" -C "azure-vm-lab" -N ""
fi

if [[ -n "${SSH_SOURCE_ADDRESS:-}" ]]; then
  SSH_CIDR="$SSH_SOURCE_ADDRESS"
else
  PUBLIC_IP="$(curl -4fsS --connect-timeout 8 --max-time 15 https://api.ipify.org || true)"
  if [[ -z "$PUBLIC_IP" ]]; then
    echo "Could not detect your public IP automatically."
    echo "Find your public IPv4 in a browser, then rerun:"
    echo "SSH_SOURCE_ADDRESS=YOUR.PUBLIC.IP/32 bash scripts/deploy.sh"
    exit 1
  fi
  SSH_CIDR="$PUBLIC_IP/32"
fi
PUBLIC_KEY="$(cat "$KEY_PATH.pub")"

echo
echo "Region: $LOCATION"
echo "Resource group: $RESOURCE_GROUP"
echo "VM: $VM_NAME"
echo "SSH will be allowed only from: $SSH_CIDR"
echo "VM size: $VM_SIZE"
echo

echo "Checking whether the requested VM size is available in the region..."
az vm list-skus --location "$LOCATION" --size Standard_B --all \
  --query "[?name=='$VM_SIZE'].{Name:name,Restrictions:restrictions}" -o table

AVAILABLE_SKUS="$(az vm list-skus --location "$LOCATION" --size Standard_B --all --query "[?name=='$VM_SIZE'].name" -o tsv)"
if [[ "$AVAILABLE_SKUS" != "$VM_SIZE" ]]; then
  echo "Requested SKU $VM_SIZE was not returned for $LOCATION."
  exit 1
fi

echo "Creating or confirming the resource group..."
az group create --name "$RESOURCE_GROUP" --location "$LOCATION" --output none

echo "Validating Bicep deployment..."
az deployment group validate \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$ROOT/main.bicep" \
  --parameters "@$PARAMS" \
  location="$LOCATION" vmName="$VM_NAME" vmSize="$VM_SIZE" \
  adminPublicKey="$PUBLIC_KEY" sshSourceAddress="$SSH_CIDR"

echo "Showing deployment what-if..."
az deployment group what-if \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$ROOT/main.bicep" \
  --parameters "@$PARAMS" \
  location="$LOCATION" vmName="$VM_NAME" vmSize="$VM_SIZE" \
  adminPublicKey="$PUBLIC_KEY" sshSourceAddress="$SSH_CIDR"

echo
echo "WARNING: Creating a VM, managed disk and Standard public IPv4 can incur charges."
read -r -p "Type DEPLOY to create these Azure resources: " CONFIRM
if [[ "$CONFIRM" != "DEPLOY" ]]; then
  echo "Cancelled. No VM resources were deployed. The resource group may remain empty."
  exit 0
fi

az deployment group create \
  --name vm-lab-deploy \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$ROOT/main.bicep" \
  --parameters "@$PARAMS" \
  location="$LOCATION" vmName="$VM_NAME" vmSize="$VM_SIZE" \
  adminPublicKey="$PUBLIC_KEY" sshSourceAddress="$SSH_CIDR"

echo
echo "Deployment finished. VM details:"
az vm show --show-details --resource-group "$RESOURCE_GROUP" --name "$VM_NAME" \
  --query '{name:name,powerState:powerState,publicIps:publicIps,location:location,vmSize:hardwareProfile.vmSize}' -o table
