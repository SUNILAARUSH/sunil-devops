targetScope = 'tenant'

extension microsoftGraphV1

@description('Immutable client-provided unique name for this application object.')
@minLength(3)
@maxLength(64)
param appUniqueName string

@description('Display name shown in Microsoft Entra admin center.')
@minLength(1)
@maxLength(120)
param appDisplayName string

@description('Purpose and ownership of the application.')
param appDescription string = 'Created by the Azure Resource Labs Bicep deployment.'

resource app 'Microsoft.Graph/applications@v1.0' = {
  uniqueName: appUniqueName
  displayName: appDisplayName
  description: appDescription
  signInAudience: 'AzureADMyOrg'
}

resource servicePrincipal 'Microsoft.Graph/servicePrincipals@v1.0' = {
  appId: app.appId
}

output applicationObjectId string = app.id
output applicationClientId string = app.appId
output servicePrincipalObjectId string = servicePrincipal.id
