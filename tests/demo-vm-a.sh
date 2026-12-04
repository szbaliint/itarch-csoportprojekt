#!/usr/bin/env bash
# ./demo-vm-a.sh 1|2 - Enterre futtatja a következő parancsot
cd ~
run() { read -rp "\$ $1"; bash -c "$1"; echo; }

case "${1:-1}" in
1)
  run "hostname -I"
  run "docker ps"
  ;;
2)
  run "docker ps > outgoing/report-from-vm-a.txt"
  run "rsync -av -e 'ssh -i .ssh/id_ed25519_vm_a_to_b' outgoing/report-from-vm-a.txt azureuser@10.20.1.4:incoming/"
  run "sha256sum outgoing/report-from-vm-a.txt"
  run "ssh -i .ssh/id_ed25519_vm_a_to_b azureuser@10.20.1.4 'hostname; sha256sum incoming/report-from-vm-a.txt'"
  ;;
esac
