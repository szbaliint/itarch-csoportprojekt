#!/usr/bin/env bash
# 3. forgatókönyv: SSH + fájlátvitel VM A -> VM B (rsync SSH-n, kulcsos hitelesítéssel, privát IP-n)
# Futtatás VM A-n:  ./transfer-to-vm-b.sh
set -euo pipefail
B=10.20.1.4
KEY=~/.ssh/id_ed25519_vm_a_to_b

echo "== SSH VM A -> VM B (kulcsos, jelszó nélkül) =="
ssh -i $KEY -o BatchMode=yes azureuser@$B 'echo "Bejelentkezve: $(hostname) $(hostname -I)"; uptime'

echo "== Jelentés készítése és átvitele rsync-kel =="
mkdir -p ~/outgoing
{
  echo "Jelentés VM A-ról ($(hostname), $(hostname -I | awk "{print \$1}")) – $(date -Is)"
  echo "Futó konténerek:"
  docker ps --format '  {{.Names}}  {{.Image}}  {{.Status}}  {{.Ports}}'
  echo "Bejegyzések száma az adatbázisban:"
  docker exec itarch-db psql -U app -d itarch -tAc 'SELECT count(*) FROM notes'
} > ~/outgoing/report-from-vm-a.txt
rsync -avz -e "ssh -i $KEY -o BatchMode=yes" ~/outgoing/report-from-vm-a.txt azureuser@$B:incoming/
sha256sum ~/outgoing/report-from-vm-a.txt
ssh -i $KEY -o BatchMode=yes azureuser@$B 'sha256sum ~/incoming/report-from-vm-a.txt'
