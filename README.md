# Azure Infrastructure and DevOps Labs

Hands-on Azure infrastructure automation using Bicep, Azure CLI, GitHub Actions and Azure DevOps Pipelines.

## Projects

- Azure VM Lab: azure-vm-lab/README.md
- Azure Resource Labs: azure-resource-labs/README.md

The Azure Resource Labs contain independent Resource Group, Storage Account, Key Vault and Microsoft Entra App Registration deployments.

## Repository workflow

GitHub is the source repository. A GitHub Actions workflow can mirror commits from the main branch to Azure DevOps after the AZDO_REPO_URL and AZDO_PAT repository secrets are configured.

Azure DevOps pipelines are manually triggered and default to validation or preview only. Review the What-If output and explicitly enable deployment when ready.

Never commit passwords, client secrets, certificates, private keys or access tokens.
