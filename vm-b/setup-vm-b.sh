#!/usr/bin/env bash
# VM B (vm-b-client) előkészítése: kliens eszközök + host-tűzfal.
# Futtatás a VM B-n:  sudo ./setup-vm-b.sh
set -euo pipefail
VNET_A_SUBNET="10.10.1.0/24"

apt-get update -qq
apt-get install -y -qq curl jq postgresql-client rsync netcat-openbsd ufw >/dev/null

echo "== Host-tűzfal (ufw): SSH csak VNet A alhálózatából =="
ufw --force reset >/dev/null
ufw default deny incoming
ufw default allow outgoing
ufw allow from "$VNET_A_SUBNET" to any port 22 proto tcp comment 'SSH csak VM A-rol'
ufw --force enable
ufw status verbose

echo "== Önleállítás éjfélkor (felügyelt identitás + Azure REST API, deallocate) =="
cat > /usr/local/bin/self-deallocate.sh <<'EOF'
#!/bin/sh
# A VM saját rendszer által hozzárendelt felügyelt identitásával felszabadítja (deallocate) önmagát.
# Az identitás szerepköre (Virtual Machine Contributor) csak erre az egy VM-re van korlátozva.
MD=$(curl -s -H Metadata:true "http://169.254.169.254/metadata/instance/compute?api-version=2021-02-01")
SUB=$(echo "$MD" | jq -r .subscriptionId); RG=$(echo "$MD" | jq -r .resourceGroupName); VM=$(echo "$MD" | jq -r .name)
TOKEN=$(curl -s -H Metadata:true "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://management.azure.com/" | jq -r .access_token)
logger -t self-deallocate "deallocate $VM"
curl -s -X POST -H "Authorization: Bearer $TOKEN" -H "Content-Length: 0" \
  "https://management.azure.com/subscriptions/$SUB/resourceGroups/$RG/providers/Microsoft.Compute/virtualMachines/$VM/deallocate?api-version=2024-07-01"
EOF
chmod 755 /usr/local/bin/self-deallocate.sh
timedatectl set-timezone Europe/Budapest
echo "0 0 * * * root /usr/local/bin/self-deallocate.sh" > /etc/cron.d/self-deallocate
chmod 644 /etc/cron.d/self-deallocate
