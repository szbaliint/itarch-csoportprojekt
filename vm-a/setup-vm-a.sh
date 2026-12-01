#!/usr/bin/env bash
# VM A (vm-a-server) előkészítése: Docker Engine + Compose, host-tűzfal, konténerek indítása.
# Futtatás a VM A-n, a projekt vm-a könyvtárából:  sudo ./setup-vm-a.sh
set -euo pipefail
cd "$(dirname "$0")"

PRIVATE_IP=$(ip -4 -o addr show eth0 | awk '{print $4}' | cut -d/ -f1)
VNET_B_SUBNET="10.20.1.0/24"

echo "== Docker Engine telepítése (hivatalos Docker apt-tároló) =="
apt-get update -qq
apt-get install -y -qq ca-certificates curl gnupg ufw postgresql-client rsync jq >/dev/null
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  > /etc/apt/sources.list.d/docker.list
apt-get update -qq
apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-compose-plugin >/dev/null
usermod -aG docker "${SUDO_USER:-azureuser}"

echo "== Host-tűzfal (ufw): alapból minden bejövő tiltva, csak SSH =="
ufw --force reset >/dev/null
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH (forras szukitese az NSG-ben)'
ufw --force enable

echo "== DOCKER-USER lánc: a Docker által publikált portok csak VNet B-ből =="
# A Docker a publikált portoknál megkerüli az ufw-t, ezért külön szabályok kellenek.
cat > /etc/systemd/system/docker-user-fw.service <<EOF
[Unit]
Description=DOCKER-USER firewall rules (itarch project)
After=docker.service
Requires=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'iptables -F DOCKER-USER; \
  iptables -A DOCKER-USER -m conntrack --ctstate RELATED,ESTABLISHED -j RETURN; \
  iptables -A DOCKER-USER -i eth0 -s ${VNET_B_SUBNET} -p tcp -m multiport --dports 80,5432 -j RETURN; \
  iptables -A DOCKER-USER -i eth0 -j DROP; \
  iptables -A DOCKER-USER -j RETURN'

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now docker-user-fw.service

echo "== Titkok generálása (.env, csak a VM-en, chmod 600) =="
if [ ! -f .env ]; then
  umask 077
  {
    echo "PRIVATE_IP=${PRIVATE_IP}"
    echo "POSTGRES_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')"
    echo "READER_PASSWORD=$(openssl rand -base64 24 | tr -d '/+=')"
  } > .env
fi
chown "${SUDO_USER:-azureuser}": .env
chmod +x db/init/*.sh

echo "== Konténerek indítása =="
docker compose up -d --build
docker compose ps
