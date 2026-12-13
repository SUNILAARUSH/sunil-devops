targetScope = 'resourceGroup'

@description('Globally unique Key Vault name. Use 3-24 alphanumeric characters and hyphens.')
@minLength(3)
@maxLength(24)
param keyVaultName string

param tags object = {
  Project: 'Azure-Resource-Labs'
  Environment: 'Dev'
  ManagedBy: 'Bicep'
  Owner: 'Sunil'
}

resource vault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: keyVaultName
  location: resourceGroup().location
  properties: {
    tenantId: tenant().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true
    publicNetworkAccess: 'Enabled'
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Allow'
    }
  }
  tags: tags
}

output keyVaultId string = vault.id
output keyVaultName string = vault.name
output keyVaultUri string = vault.properties.vaultUri
