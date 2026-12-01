#!/usr/bin/env bash
# Azure-infrastruktúra létrehozása Azure CLI-vel (idempotens módon újrafuttatható).
# Előfeltétel: az login, és az "Azure for Students" előfizetés kiválasztva.
# Használat:  ADMIN_IP=<a saját publikus IP-d> SSH_PUBKEY=~/.ssh/id_ed25519_itarch.pub ./deploy.sh
set -euo pipefail

RG=rg-itarch-projekt-GPYOKM
LOC_A=swedencentral
LOC_B=denmarkeast
VM_SIZE_A=${VM_SIZE_A:-Standard_B2ts_v2}   # Sweden Central: B2ats_v2-re nem volt kapacitás
VM_SIZE_B=${VM_SIZE_B:-Standard_B2ats_v2}
IMAGE=Debian:debian-12:12-gen2:latest
ADMIN_USER=azureuser
: "${ADMIN_IP:?ADMIN_IP (a rendszergazda publikus IP-je) kötelező}"
: "${SSH_PUBKEY:?SSH_PUBKEY (publikus kulcs fájl) kötelező}"

az group create -n $RG -l $LOC_A -o none

# ---------- Hálózatok ----------
az network vnet create -g $RG -n vnet-a -l $LOC_A --address-prefixes 10.10.0.0/16 \
  --subnet-name snet-a --subnet-prefixes 10.10.1.0/24 -o none
az network vnet create -g $RG -n vnet-b -l $LOC_B --address-prefixes 10.20.0.0/16 \
  --subnet-name snet-b --subnet-prefixes 10.20.1.0/24 -o none
# VM B-nek nincs publikus IP-je; a csomagtelepítéshez az alapértelmezett kimenő elérést engedélyezzük
az network vnet subnet update -g $RG --vnet-name vnet-b -n snet-b --default-outbound-access true -o none

# ---------- Globális VNet peering (Sweden Central <-> Spain Central) ----------
az network vnet peering create -g $RG -n peer-a-to-b --vnet-name vnet-a --remote-vnet vnet-b \
  --allow-vnet-access true -o none
az network vnet peering create -g $RG -n peer-b-to-a --vnet-name vnet-b --remote-vnet vnet-a \
  --allow-vnet-access true -o none

# ---------- NSG – VM A ----------
az network nsg create -g $RG -n nsg-vm-a -l $LOC_A -o none
az network nsg rule create -g $RG --nsg-name nsg-vm-a -n Allow-SSH-Admin --priority 100 \
  --direction Inbound --access Allow --protocol Tcp --source-address-prefixes "$ADMIN_IP/32" \
  --destination-port-ranges 22 -o none
az network nsg rule create -g $RG --nsg-name nsg-vm-a -n Allow-HTTP-from-VNetB --priority 110 \
  --direction Inbound --access Allow --protocol Tcp --source-address-prefixes 10.20.1.0/24 \
  --destination-address-prefixes 10.10.1.0/24 --destination-port-ranges 80 -o none
az network nsg rule create -g $RG --nsg-name nsg-vm-a -n Allow-Postgres-from-VNetB --priority 120 \
  --direction Inbound --access Allow --protocol Tcp --source-address-prefixes 10.20.1.0/24 \
  --destination-address-prefixes 10.10.1.0/24 --destination-port-ranges 5432 -o none
az network nsg rule create -g $RG --nsg-name nsg-vm-a -n Deny-Other-VNet-Inbound --priority 4000 \
  --direction Inbound --access Deny --protocol '*' --source-address-prefixes VirtualNetwork \
  --destination-port-ranges '*' -o none

# ---------- NSG – VM B ----------
az network nsg create -g $RG -n nsg-vm-b -l $LOC_B -o none
az network nsg rule create -g $RG --nsg-name nsg-vm-b -n Allow-SSH-from-VNetA --priority 100 \
  --direction Inbound --access Allow --protocol Tcp --source-address-prefixes 10.10.1.0/24 \
  --destination-port-ranges 22 -o none
az network nsg rule create -g $RG --nsg-name nsg-vm-b -n Deny-Other-VNet-Inbound --priority 4000 \
  --direction Inbound --access Deny --protocol '*' --source-address-prefixes VirtualNetwork \
  --destination-port-ranges '*' -o none

az network vnet subnet update -g $RG --vnet-name vnet-a -n snet-a --network-security-group nsg-vm-a -o none
az network vnet subnet update -g $RG --vnet-name vnet-b -n snet-b --network-security-group nsg-vm-b -o none

# ---------- VM A: szerver, publikus IP-vel ----------
az network public-ip create -g $RG -n pip-vm-a -l $LOC_A --sku Standard --allocation-method Static -o none
az network nic create -g $RG -n nic-vm-a -l $LOC_A --vnet-name vnet-a --subnet snet-a \
  --private-ip-address 10.10.1.4 --public-ip-address pip-vm-a -o none
az vm create -g $RG -n vm-a-server -l $LOC_A --image $IMAGE --size $VM_SIZE_A \
  --nics nic-vm-a --admin-username $ADMIN_USER --ssh-key-values "$SSH_PUBKEY" \
  --authentication-type ssh --storage-sku Standard_LRS --os-disk-size-gb 30 -o none

# ---------- VM B: kliens, publikus IP nélkül ----------
az network nic create -g $RG -n nic-vm-b -l $LOC_B --vnet-name vnet-b --subnet snet-b \
  --private-ip-address 10.20.1.4 -o none
az vm create -g $RG -n vm-b-client -l $LOC_B --image $IMAGE --size $VM_SIZE_B \
  --nics nic-vm-b --admin-username $ADMIN_USER --ssh-key-values "$SSH_PUBKEY" \
  --authentication-type ssh --storage-sku Standard_LRS --os-disk-size-gb 30 -o none

# ---------- Automatikus leállítás (éjfél, magyar idő) ----------
# VM A: beépített DevTest Labs auto-shutdown
az vm auto-shutdown -g $RG -n vm-a-server --time 2300 -o none
az resource update -g $RG --resource-type Microsoft.DevTestLab/schedules \
  -n shutdown-computevm-vm-a-server --set "properties.timeZoneId=Central Europe Standard Time" \
  "properties.dailyRecurrence.time=\"0000\"" -o none
# VM B: Denmark East-ben a DevTestLab ütemezés nem érhető el, ezért a VM saját felügyelt
# identitással (jogosultság CSAK a saját VM-jére) cron-ból szabadítja fel magát (vm-b/setup-vm-b.sh)
VMB_ID=$(az vm show -g $RG -n vm-b-client --query id -o tsv)
MSYS_NO_PATHCONV=1 az vm identity assign -g $RG -n vm-b-client \
  --role "Virtual Machine Contributor" --scope "$VMB_ID" -o none

az vm list -g $RG -d --query "[].{name:name,size:hardwareProfile.vmSize,loc:location,private:privateIps,public:publicIps}" -o table
