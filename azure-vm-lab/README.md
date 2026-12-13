# Azure Low-Cost Linux VM Lab

A small, cost-conscious Azure VM lab managed with Azure CLI and Bicep.

## Defaults

- Subscription: selected Azure CLI subscription
- Resource group: `rg-vm-lab`
- Region: `malaysiawest` (Kuala Lumpur), subject to subscription/VM-size availability
- Image: Ubuntu 22.04 LTS
- Size: `Standard_B1ls` (1 vCPU, 0.5 GiB RAM, Linux only)
- Authentication: SSH public key only
- Public inbound access: SSH restricted to your current public IP
- OS disk: Standard_LRS, 10 GiB where supported

**Important:** B1ls has only 0.5 GiB RAM and is suitable only for very light Linux workloads. For a more usable small lab, change `vmSize` to `Standard_B1s` (1 GiB) or `Standard_B1ms` (2 GiB). Check regional availability and quota before deployment.

The VM compute price is only part of the bill. Managed disk, public IPv4, bandwidth, backup, monitoring and other resources can add charges. Stopping the VM inside the OS does not stop compute billing. Deallocate it when not in use; disks and some networking resources can continue to cost money.

## Prerequisites

- Azure CLI logged in: `az login`
- Correct subscription selected: `az account set --subscription <subscription-id>`
- Bicep CLI: `az bicep install`
- SSH key pair: `ssh-keygen -t ed25519 -f ~/.ssh/azure-vm-lab -C azure-vm-lab`

Never commit private keys, credentials, access tokens, or local state files.

## 1. Check subscription and regional availability

```bash
az account show -o table
az vm list-skus --location malaysiawest --size Standard_B --all --output table
az vm list-usage --location malaysiawest -o table
```

If `malaysiawest` or the selected size is unavailable, choose a supported region and size from the returned results. You can also compare `southeastasia` (Singapore).

## 2. Preview the deployment

```bash
cd azure-vm-lab
az group create --name rg-vm-lab --location malaysiawest
az deployment group validate --resource-group rg-vm-lab --template-file main.bicep --parameters @main.parameters.json
az deployment group what-if --resource-group rg-vm-lab --template-file main.bicep --parameters @main.parameters.json
```

Review the output before creating resources.

## 3. Deploy only when ready

```bash
az deployment group create --name vm-lab-deploy --resource-group rg-vm-lab --template-file main.bicep --parameters @main.parameters.json
```

The template deploys a Linux VM, VNet, subnet, NSG, NIC, public IP, and managed OS disk. The NSG permits SSH only from the configured source IP.

## 4. Connect

```bash
az vm show -d -g rg-vm-lab -n vm-lab-01 -o table
ssh -i ~/.ssh/azure-vm-lab azureuser@<PUBLIC_IP>
```

## 5. Stop billing for VM compute when not using it

```bash
az vm deallocate -g rg-vm-lab -n vm-lab-01
```

Start again:

```bash
az vm start -g rg-vm-lab -n vm-lab-01
```

## 6. Remove all lab resources

This permanently deletes the resource group and everything in it. Use only when you are sure you no longer need the VM or its data.

```bash
az group delete --name rg-vm-lab --yes --no-wait
```

## Security and cost notes

- Do not use password-based SSH.
- Set `adminPublicKey` to the contents of your public key file, not the private key.
- Set `sshSourceAddress` to your public IPv4 in CIDR notation, for example `203.0.113.10/32`. Replace the example.
- Do not expose SSH to `0.0.0.0/0`.
- Use a budget alert in Azure Cost Management. Budget alerts notify; they do not automatically cap spending.
- Confirm the current price in the Azure Pricing Calculator before deployment.
- No resources are deployed by GitHub Actions. Deployment is a deliberate local CLI action.
