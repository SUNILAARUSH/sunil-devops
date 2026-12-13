# Azure Resource Labs

Four independent Azure infrastructure examples managed with Bicep and Azure DevOps Pipelines.

## Projects

| Project | Scope | Pipeline | Notes |
|---|---|---|---|
| Resource Group | Subscription | resource-group/azure-pipelines.yml | Creates or updates a resource group |
| Storage Account | Resource group | storage-account/azure-pipelines.yml | Secure StorageV2 baseline |
| Key Vault | Resource group | key-vault/azure-pipelines.yml | RBAC, soft delete and purge protection |
| App Registration | Microsoft Entra tenant | app-registration/azure-pipelines.yml | Microsoft Graph Bicep creates an app and service principal |

Each project has its own Bicep template and JSON parameter file. Pipelines are manual by default. Set the deploy parameter to true only after reviewing validation or preview output. The Azure resource pipelines use What-If where supported. Microsoft Graph Bicep does not support What-If, so the app-registration pipeline compiles the template and requires an explicit deployment run.

## Before running

1. Create an Azure Resource Manager service connection named sc-personal-azure for the Azure resource pipelines.
2. Create an Azure DevOps environment named infra-approval. Configure an approval check if you want human approval before deployment.
3. Run the Resource Group pipeline first. The Storage Account and Key Vault pipelines require that resource group to exist.
4. Replace the sample Storage Account and Key Vault names in their parameter files with globally unique names.
5. Do not commit credentials, client secrets, certificates or access keys.

## App Registration prerequisites

The app-registration pipeline uses Microsoft Graph Bicep at tenant scope. Configure a separate service connection named sc-entra-app-registration and grant its service principal the Microsoft Graph Application.ReadWrite.All application permission with admin consent. Also grant the minimum tenant-scope Azure deployment permissions required by your tenant policy.

This is a privileged identity operation. Have an Entra administrator review and approve the permissions before enabling deployment. The template intentionally creates no client secret and requests no API permissions for the new application. Add credentials or API permissions only as a separate, reviewed change. Microsoft Graph Bicep does not support application passwords.

## Local validation

Install Azure CLI and Bicep, then run:

    az bicep build --file azure-resource-labs/resource-group/main.bicep
    az bicep build --file azure-resource-labs/storage-account/main.bicep
    az bicep build --file azure-resource-labs/key-vault/main.bicep
    az bicep build --file azure-resource-labs/app-registration/main.bicep

The App Registration template uses the Microsoft Graph Bicep extension configured in its adjacent bicepconfig.json.

## Cleanup

Deleting a resource group deletes the resources inside it, including the sample Storage Account and Key Vault. Deleting an Entra application is a separate Microsoft Graph operation and is not performed by deleting an Azure resource group. Review dependencies and retention requirements before cleanup.
