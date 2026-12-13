@description('Azure region for all resources.')
param location string = resourceGroup().location

@description('Linux administrator username.')
param adminUsername string = 'azureuser'

@secure()
@description('SSH public key contents. Never supply a private key.')
param adminPublicKey string

@description('Your public IPv4 address in CIDR notation, for example 198.51.100.24/32.')
param sshSourceAddress string

@minLength(1)
@maxLength(5)
@description('One to five VM definitions. Each item must contain name and vmSize.')
param vmConfigs array = [
  { name: 'vm-lab-01', vmSize: 'Standard_B1s' }
  { name: 'vm-lab-02', vmSize: 'Standard_B1s' }
  { name: 'vm-lab-03', vmSize: 'Standard_B1s' }
  { name: 'vm-lab-04', vmSize: 'Standard_B1s' }
  { name: 'vm-lab-05', vmSize: 'Standard_B1s' }
]

var vnetName = 'vm-lab-vnet'
var nsgName = 'vm-lab-nsg'
var subnetName = 'snet-vm-lab'
var commonTags = {
  Project: 'Personal-VM-Lab'
  Environment: 'Dev'
  Owner: 'Sunil'
  ManagedBy: 'Bicep'
  Purpose: 'Learning'
  CostCenter: 'Personal'
}

resource nsg 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: nsgName
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-SSH-from-my-IP'
        properties: {
          priority: 1000
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: sshSourceAddress
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '22'
        }
      }
    ]
  }
  tags: commonTags
}

resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.20.0.0/16'
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: '10.20.1.0/24'
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
    ]
  }
  tags: commonTags
}

resource publicIps 'Microsoft.Network/publicIPAddresses@2023-11-01' = [for vmConfig in vmConfigs: {
  name: '${vmConfig.name}-pip'
  location: location
  sku: {
    name: 'Standard'
    tier: 'Regional'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
  }
  tags: commonTags
}]

resource nics 'Microsoft.Network/networkInterfaces@2023-11-01' = [for (vmConfig, i) in vmConfigs: {
  name: '${vmConfig.name}-nic'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: vnet.properties.subnets[0].id
          }
          publicIPAddress: {
            id: publicIps[i].id
          }
        }
      }
    ]
  }
  tags: commonTags
}]

@batchSize(5)
resource vms 'Microsoft.Compute/virtualMachines@2024-03-01' = [for (vmConfig, i) in vmConfigs: {
  name: vmConfig.name
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmConfig.vmSize
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: '0001-com-ubuntu-server-jammy'
        sku: '22_04-lts-gen2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Standard_LRS'
        }
        deleteOption: 'Delete'
      }
    }
    osProfile: {
      computerName: vmConfig.name
      adminUsername: adminUsername
      linuxConfiguration: {
        disablePasswordAuthentication: true
        ssh: {
          publicKeys: [
            {
              path: '/home/${adminUsername}/.ssh/authorized_keys'
              keyData: adminPublicKey
            }
          ]
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nics[i].id
          properties: {
            primary: true
            deleteOption: 'Delete'
          }
        }
      ]
    }
  }
  tags: commonTags
}]

output vmDetails array = [for (vmConfig, i) in vmConfigs: {
  name: vmConfig.name
  vmSize: vmConfig.vmSize
  publicIpAddress: publicIps[i].properties.ipAddress
  sshCommand: 'ssh -i ~/.ssh/azure-vm-lab ${adminUsername}@${publicIps[i].properties.ipAddress}'
}]
