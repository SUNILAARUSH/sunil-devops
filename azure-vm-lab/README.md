# Azure Low-Cost Linux VM Lab

A small Azure Linux VM lab for your personal subscription, managed with Azure CLI and Bicep. This project is stored in the azure-vm-lab folder of the existing SUNILAARUSH/sunil-devops repository.

## Defaults

| Setting | Default |
|---|---|
| Region | malaysiawest (Kuala Lumpur) |
| Resource group | rg-vm-lab |
| VM name | vm-lab-01 |
| OS | Ubuntu Server 22.04 LTS, Gen2 |
| VM size | Standard_B1ls2 |
| OS disk | Standard HDD, Standard_LRS, 30 GiB image disk |
| Authentication | SSH public key only |
| Inbound access | SSH from your current public IPv4 address (/32) only |

### VM size

Microsoft's B-series size table lists Standard_B1ls2 at 1 vCPU and 0.5 GiB RAM. This is an extremely small Linux option and is suitable only for a very light test workload. Standard_B1ls is Linux-only; B1ls2 is the SKU name shown in the size table.

For a more usable small lab, use Standard_B1s (1 vCPU, 1 GiB RAM). Edit main.parameters.json and change vmSize from Standard_B1ls2 to Standard_B1s. Availability and quota vary by region and subscription, so deployment validation is still required.

## Costs to understand

Compute is only one part of the bill. The managed OS disk and Standard public IPv4 address can continue to incur charges after VM compute is deallocated. Bandwidth, backup, monitoring and add-ons may also add charges. Use the Azure Pricing Calculator and your subscription's Cost Analysis before deploying.

Use the deallocate script whenever you are not using the VM. Azure stops billing for the VM compute after deallocation, but associated disks and networking resources may still be billed. Delete the resource group when you no longer need the VM or its data.

## Prerequisites

- macOS Terminal (zsh), not a PowerShell prompt.
- Azure CLI installed and authenticated using az login.
- Your intended personal subscription selected with az account set.
- Bicep support installed with az bicep install.
- curl and ssh-keygen available (normally included with macOS).

Check the subscription and regional size availability:

```bash
az account show -o table
az vm list-skus --location malaysiawest --size Standard_B --all --query "[?name=='Standard_B1ls2' || name=='Standard_B1s'].{Name:name,Restrictions:restrictions}" -o table
az vm list-usage --location malaysiawest -o table
```

If the selected SKU is unavailable in Malaysia West, compare Singapore:

```bash
az vm list-skus --location southeastasia --size Standard_B --all -o table
az vm list-usage --location southeastasia -o table
```

## Deploy safely

Clone the existing repository, open the project folder, and install Bicep support:

```bash
git clone https://github.com/SUNILAARUSH/sunil-devops.git
cd sunil-devops/azure-vm-lab
az bicep install
```

Run the interactive deployment helper:

```bash
bash scripts/deploy.sh
```

The helper shows the active subscription, creates a local Ed25519 SSH key pair if needed, discovers your current public IPv4 address, sets an NSG rule to allow SSH only from that address, creates or confirms the resource group, validates the Bicep template and displays a what-if. It only deploys after you type DEPLOY.

To use Singapore instead of Malaysia West:

```bash
AZURE_LOCATION=southeastasia bash scripts/deploy.sh
```

To change the VM size, edit vmSize in main.parameters.json before running the helper.

## Manage the VM

Run these commands from this folder:

```bash
# Check VM state, public IP, region and size
bash scripts/status.sh

# Start the VM (compute billing resumes)
bash scripts/start.sh

# Deallocate the VM when you are not using it
bash scripts/deallocate.sh
```

Connect after deployment:

```bash
ssh -i ~/.ssh/azure-vm-lab azureuser@PUBLIC_IP
```

If your public IPv4 address changes, update the NSG rule before connecting from the new network. Do not allow SSH from 0.0.0.0/0.

## Delete the lab

The cleanup helper permanently deletes the entire resource group, including VM, OS disk, public IP, VNet, NSG and NIC. This also deletes data stored on the VM disk. Run only when you no longer need the VM or its data:

```bash
bash scripts/delete-resource-group.sh
```

It requires typing the exact resource-group confirmation string.

## Security

- Never commit private SSH keys, passwords, access tokens, client secrets or other credentials.
- The Bicep template accepts an SSH public key and disables password-based SSH.
- The deployment helper restricts inbound SSH to your detected public IPv4 address.
- No GitHub Actions workflow deploys Azure resources.
- Review the what-if output and current Azure pricing before approving deployment.
- Cost Management budgets provide alerts; they do not automatically cap spending.

## References

- Azure B-series VM sizes: https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/general-purpose/bv1-series
- Azure VM power states and billing: https://learn.microsoft.com/en-us/azure/virtual-machines/states-billing
- Azure Pricing Calculator: https://azure.microsoft.com/pricing/calculator/
- Azure regions: https://learn.microsoft.com/en-us/azure/reliability/regions-list
