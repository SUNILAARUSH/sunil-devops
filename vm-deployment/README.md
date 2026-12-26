# Parameterized Azure VM deployment

This folder contains a Bicep template and a manual Azure DevOps pipeline. A run asks for the VM name, existing resource group, region, existing VNet and subnet, VM size, OS image, admin username, optional public IP, and OS disk size.

## Architecture and assumptions

- Deploys one Azure VM and one NIC into an **existing resource group and existing VNet/subnet**.
- The VNet must be in the same resource group supplied to the pipeline. The subnet can be in a different resource group only after changing the template's subnet resource lookup to use the actual VNet resource group.
- Public IP creation is off by default. No inbound NSG rules are added.
- Windows Server 2022 and Ubuntu 22.04 are supported.
- Uses Standard SSD managed OS disk.
- A password is supplied from the secret pipeline variable `vmAdminPassword`, not from a YAML parameter.
- Uses a manually queued pipeline. No automatic VM deployment on every commit.

## One-time Azure DevOps setup

1. Import this GitHub repository into Azure DevOps or configure a GitHub-backed YAML pipeline.
2. Create an Azure Resource Manager service connection named **sc-azure-dev**. Prefer workload identity federation. Scope it to the target subscription and grant the service principal sufficient permissions on the target resource group, including VM, NIC, public IP (when enabled), and deployment operations. Network subnet read permissions are also required.
3. In the pipeline, add a secret variable named **vmAdminPassword**. Use a strong password that meets the selected OS requirements. Do not commit passwords to Git.
4. Create the YAML pipeline and point it to `vm-deployment/azure-pipelines.yml`.
5. Queue the pipeline manually and provide the runtime values.

## Pipeline inputs

| Input | Example |
|---|---|
| VM name | vm-dev-001 |
| Resource group | rg-dev |
| Region | northeurope |
| VNet | vnet-dev |
| Subnet | snet-default |
| Size | Standard_B2s |
| OS | WindowsServer2022 |
| Admin username | azureadmin |
| Public IP | false |
| OS disk | 128 GB |

## Important

- The region must be compatible with the existing VNet/subnet location. Azure does not allow a NIC to attach to a VNet in another region.
- Confirm the requested VM size is available in the selected region and subscription quota.
- The OS admin password is required for both supported operating systems in this starter template. For production Linux, prefer SSH public-key authentication and disable password authentication.
- A public IP alone does not open inbound access. Configure approved NSG rules separately and restrict source ranges.
- Validate stage checks resource group and subnet existence and runs ARM validation before deployment.
- The pipeline uses a deployment environment named `azure-vm-deployment`; configure approvals/checks on that environment if required.
