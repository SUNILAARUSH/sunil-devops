# Azure Five-VM Linux Lab

Deploy up to five Ubuntu Linux VMs in one deployment using Bicep. The five VMs share one VNet, subnet and NSG. Each VM receives its own NIC, Standard public IPv4 address and OS disk.

## Default deployment

| Setting | Value |
|---|---|
| Resource group | `rg-vm-lab` |
| Region | `malaysiawest` |
| VM count | 5 |
| VM names | `vm-lab-01` to `vm-lab-05` |
| VM size | `Standard_B1s` (1 vCPU, 1 GiB RAM each) |
| OS | Ubuntu Server 22.04 LTS, Gen2 |
| OS disk | Standard_LRS |
| Authentication | SSH public key only |
| SSH inbound | Your public IPv4 /32 only |
| Network | One shared VNet, subnet and NSG |

The Bicep VM resource loop uses `@batchSize(5)`, so the five VM resources are deployed in a batch. Azure quota and regional capacity still apply. A SKU appearing in `az vm list-skus` does not guarantee capacity at deployment time. If the deployment fails with `SkuNotAvailable` or quota errors, choose another supported region or SKU and rerun What-If.

## Cost and security

This design creates five compute instances, five managed OS disks, five Standard public IPv4 addresses and five NICs. The VNet and NSG are shared. Costs continue for disks and public IPs when VMs are deallocated. Review the Azure Pricing Calculator and Cost Analysis before deploying.

SSH is restricted to the single IPv4 address supplied at deployment. Do not use `0.0.0.0/0`. The same SSH public key is installed on all five VMs. Keep the private key on your Mac and never commit it to Git.

## Prerequisites

- macOS Terminal (zsh)
- Azure CLI authenticated with `az login`
- Correct subscription selected with `az account set --subscription <subscription-id>`
- Bicep available through `az bicep install`
- Git and SSH tools

Check your subscription and region:

```bash
az account show -o table
az vm list-skus --location malaysiawest --size Standard_B --all \
  --query "[?name=='Standard_B1s'].{Name:name,Restrictions:restrictions}" -o table
az vm list-usage --location malaysiawest -o table
```

## Deploy locally

From the repository root:

```bash
cd azure-vm-lab
az bicep install
bash scripts/deploy.sh
```

The script creates or reuses the local Ed25519 key at `~/.ssh/azure-vm-lab`, detects your public IPv4, validates the template, displays What-If, and deploys only after you type the exact word `DEPLOY`.

To use another region:

```bash
AZURE_LOCATION=southeastasia bash scripts/deploy.sh
```

To use a known source IP:

```bash
SSH_SOURCE_ADDRESS=203.0.113.10/32 bash scripts/deploy.sh
```

Replace the example address with your actual public IPv4 address.

## Manage all VMs

Run these commands from `azure-vm-lab`:

```bash
bash scripts/status.sh
bash scripts/start.sh
bash scripts/deallocate.sh
```

By default, start and deallocate operate on every VM in the resource group. To target only one VM, set `VM_NAME`:

```bash
VM_NAME=vm-lab-03 bash scripts/deallocate.sh
VM_NAME=vm-lab-03 bash scripts/start.sh
```

Connect to a VM using the public IP shown by the status script:

```bash
ssh -i ~/.ssh/azure-vm-lab azureuser@PUBLIC_IP
```

## Azure DevOps pipeline

The repository root contains `azure-pipelines.yml`. It is manual-only. The default run validates the Bicep template and displays What-If. To deploy, set the pipeline parameter `deploy` to `true`. Configure an Azure DevOps environment named `vm-lab-approval` with an approval check before allowing deployment.

Before running the pipeline:

1. Create an Azure Resource Manager service connection named `sc-personal-azure`. Prefer workload identity federation, scoped to the resource group or subscription needed for this lab.
2. Give the service connection's identity the required deployment permissions.
3. Create pipeline variables `sshPublicKey` and `sshSourceAddress`. Use the contents of your local `~/.ssh/azure-vm-lab.pub` for the public key and your current public IPv4 with `/32` for the source address. Never upload the private key.
4. Create the Azure DevOps environment `vm-lab-approval` and add an approval check.
5. Create a pipeline using the repository root file `azure-pipelines.yml`.

The pipeline creates the resource group if it does not exist. It does not run automatically on commits.

## Delete everything

The following command permanently deletes the resource group and all VMs, disks, public IPs and networking resources inside it:

```bash
bash scripts/delete-resource-group.sh
```

It requires typing the exact resource-group confirmation string.

## References

- [Azure B-series VM sizes](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/bv1-series)
- [Azure VM power states and billing](https://learn.microsoft.com/en-us/azure/virtual-machines/states-billing)
- [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/)
- [Azure regions](https://learn.microsoft.com/en-us/azure/reliability/regions-list)
