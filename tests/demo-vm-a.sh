#!/usr/bin/env bash
# Videós demó – VM A (vm-a-server). Minden lépés: kiírja a parancsot, Enterre lefuttatja.
# Használat: ~/tests/demo-vm-a.sh 1   (konténerek, tűzfal)
#            ~/tests/demo-vm-a.sh 2   (3. forgatókönyv: SSH + rsync VM B felé)
cd ~ || exit 1
step() {
  printf '\n\033[1;33m# %s\033[0m\n' "$1"
  printf '\033[1;32mazureuser@%s:~$\033[0m %s' "$(hostname)" "$2"
  read -r _
  bash -c "$2"
}
case "${1:-1}" in
1)
  step "VM A: név, privát IP" "hostname; hostname -I"
  step "Docker Compose – három konténer (web, api, db), portok csak a privát IP-n" \
       "cd ~/vm-a && docker compose ps --format 'table {{.Name}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'"
  step "Docker-hálózatok – a backend belső (internal), nincs internetelérése" \
       "docker network ls --filter name=vm-a --format '{{.Name}}  internal={{.Internal}}'"
  step "Host-tűzfal: a Docker portjait a DOCKER-USER lánc szűri (80, 5432 csak VNet B-ből)" \
       "sudo iptables -S DOCKER-USER"
  ;;
2)
  step "3. forgatókönyv – SSH VM A -> VM B (dedikált kulcs, privát IP, peering)" \
       "ssh -i ~/.ssh/id_ed25519_vm_a_to_b azureuser@10.20.1.4 'hostname; hostname -I'"
  step "Jelentés átvitele rsync-kel SSH-n, integritás SHA-256-tal" \
       "~/tests/transfer-to-vm-b.sh"
  ;;
esac
printf '\n\033[1;36m[demó rész vége]\033[0m\n'
