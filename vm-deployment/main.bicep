@description('Virtual machine name')
@minLength(1)
@maxLength(64)
param vmName string

@description('Azure region for the VM and dependent resources')
param location string = resourceGroup().location

@description('Existing virtual network name in this resource group')
param vnetName string

@description('Existing subnet name in the virtual network')
param subnetName string

@description('VM size, for example Standard_B2s')
param vmSize string = 'Standard_B2s'

@description('Operating system image: WindowsServer2022 or Ubuntu2204')
@allowed([
  'WindowsServer2022'
  'Ubuntu2204'
])
param osImage string = 'WindowsServer2022'

@description('Local administrator username')
@minLength(3)
param adminUsername string

@description('Local administrator password. Supply as a secret pipeline variable.')
@secure()
param adminPassword string

@description('Create a public IP. Keep false for private-only workloads.')
param createPublicIp bool = false

@description('OS disk size in GB')
@minValue(64)
@maxValue(2048)
param osDiskSizeGB int = 128

var nicName = '${vmName}-nic'
var pipName = '${vmName}-pip'
var subnetId = resourceId(resourceGroup().name, 'Microsoft.Network/virtualNetworks/subnets', vnetName, subnetName)
var windowsImage = {
  publisher: 'MicrosoftWindowsServer'
  offer: 'WindowsServer'
  sku: '2022-datacenter-azure-edition'
  version: 'latest'
}
var linuxImage = {
  publisher: 'Canonical'
  offer: '0001-com-ubuntu-server-jammy'
  sku: '22_04-lts-gen2'
  version: 'latest'
}

resource publicIp 'Microsoft.Network/publicIPAddresses@2023-11-01' = if (createPublicIp) {
  name: pipName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2023-11-01' = {
  name: nicName
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: subnetId
          }
          publicIPAddress: createPublicIp ? {
            id: publicIp.id
          } : null
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-03-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      imageReference: osImage == 'WindowsServer2022' ? windowsImage : linuxImage
      osDisk: {
        createOption: 'FromImage'
        diskSizeGB: osDiskSizeGB
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
    osProfile: osImage == 'WindowsServer2022' ? {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        enableAutomaticUpdates: true
        patchSettings: {
          patchMode: 'AutomaticByOS'
        }
      }
    } : {
      computerName: vmName
      adminUsername: adminUsername
      linuxConfiguration: {
        disablePasswordAuthentication: false
        provisionVMAgent: true
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
        }
      ]
    }
  }
}

output vmName string = vm.name
output vmId string = vm.id
output privateIp string = nic.properties.ipConfigurations[0].properties.privateIPAddress
output publicIp string = createPublicIp ? publicIp.properties.ipAddress : 'Not created'
