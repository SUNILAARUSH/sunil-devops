#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PARAMS="$ROOT/main.parameters.json"
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-vm-lab}"
LOCATION="${AZURE_LOCATION:-malaysiawest}"
KEY_PATH="${SSH_KEY_PATH:-$HOME/.ssh/azure-vm-lab}"

command -v az >/dev/null 2>&1 || { echo "Azure CLI (az) is required."; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "curl is required."; exit 1; }

echo "Active Azure subscription:"
az account show --query '{name:name,id:id,tenantId:tenantId}' -o table

if [[ ! -f "$KEY_PATH" || ! -f "$KEY_PATH.pub" ]]; then
  echo "Creating an SSH key pair at $KEY_PATH. The private key stays on this Mac."
  mkdir -p "$(dirname "$KEY_PATH")"
  ssh-keygen -t ed25519 -f "$KEY_PATH" -C "azure-vm-lab" -N ""
fi

if [[ -n "${SSH_SOURCE_ADDRESS:-}" ]]; then
  SSH_CIDR="$SSH_SOURCE_ADDRESS"
else
  PUBLIC_IP="$(curl -4fsS --connect-timeout 8 --max-time 15 https://api.ipify.org || true)"
  [[ -n "$PUBLIC_IP" ]] || { echo "Could not detect your public IPv4. Set SSH_SOURCE_ADDRESS=x.x.x.x/32."; exit 1; }
  SSH_CIDR="$PUBLIC_IP/32"
fi

python3 -c 'import ipaddress,sys; n=ipaddress.ip_network(sys.argv[1], strict=True); assert n.version == 4 and n.prefixlen == 32' "$SSH_CIDR" || {
  echo "SSH_SOURCE_ADDRESS must be a valid IPv4 address with /32."; exit 1;
}
PUBLIC_KEY="$(cat "$KEY_PATH.pub")"

echo
echo "Region: $LOCATION"
echo "Resource group: $RESOURCE_GROUP"
echo "VM batch: five VMs"
echo "SSH allowed from: $SSH_CIDR"
echo "VM size: Standard_B1s (1 vCPU, 1 GiB RAM each)"
echo "Checking regional SKU listing. A listing does not guarantee capacity or quota."
az vm list-skus --location "$LOCATION" --size Standard_B --all \
  --query "[?name=='Standard_B1s'].{Name:name,Restrictions:restrictions}" -o table

echo "Creating or confirming the resource group..."
az group create --name "$RESOURCE_GROUP" --location "$LOCATION" --output none

echo "Validating Bicep deployment..."
az deployment group validate \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$ROOT/main.bicep" \
  --parameters "@$PARAMS" location="$LOCATION" \
  adminPublicKey="$PUBLIC_KEY" sshSourceAddress="$SSH_CIDR"

echo "Showing deployment what-if..."
az deployment group what-if \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$ROOT/main.bicep" \
  --parameters "@$PARAMS" location="$LOCATION" \
  adminPublicKey="$PUBLIC_KEY" sshSourceAddress="$SSH_CIDR"

echo
echo "WARNING: This creates five VMs, five managed OS disks, five Standard public IPv4 addresses, NICs and shared networking."
read -r -p "Type DEPLOY to create these Azure resources: " CONFIRM
if [[ "$CONFIRM" != "DEPLOY" ]]; then
  echo "Cancelled. No VMs were deployed. The resource group may remain empty."
  exit 0
fi

az deployment group create \
  --name vm-lab-five-deploy \
  --resource-group "$RESOURCE_GROUP" \
  --template-file "$ROOT/main.bicep" \
  --parameters "@$PARAMS" location="$LOCATION" \
  adminPublicKey="$PUBLIC_KEY" sshSourceAddress="$SSH_CIDR"

echo
echo "Deployment finished. VM details:"
az deployment group show --resource-group "$RESOURCE_GROUP" \
  --name vm-lab-five-deploy --query 'properties.outputs.vmDetails.value' -o table
