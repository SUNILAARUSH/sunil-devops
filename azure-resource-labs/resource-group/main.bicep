targetScope = 'subscription'

@description('Name of the resource group to create.')
@minLength(1)
@maxLength(90)
param resourceGroupName string

@description('Azure region for the resource group metadata.')
param location string = 'malaysiawest'

@description('Tags applied to the resource group.')
param tags object = {
  Project: 'Azure-Resource-Labs'
  Environment: 'Dev'
  ManagedBy: 'Bicep'
  Owner: 'Sunil'
}

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

output resourceGroupId string = rg.id
output resourceGroupName string = rg.name
output resourceGroupLocation string = rg.location
