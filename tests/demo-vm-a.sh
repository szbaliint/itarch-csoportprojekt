#!/usr/bin/env bash
# Videós demó – VM A (a "kiszolgáló"). Kiírja a parancsot, Enterre lefuttatja, utána elmondja, mit látunk.
# Használat: ~/tests/demo-vm-a.sh 1   (a három konténer)
#            ~/tests/demo-vm-a.sh 2   (3. forgatókönyv: fájlküldés VM B-nek)
cd ~ || exit 1
# step "cím" "parancs" "mit látunk"
step() {
  printf '\n\033[1;33m# %s\033[0m\n' "$1"
  printf '\033[1;32mazureuser@%s:~$\033[0m %s' "$(hostname)" "$2"
  read -r _
  bash -c "$2"
  printf '\033[1;36m=> %s\033[0m\n' "$3"
}
clear 2>/dev/null
case "${1:-1}" in
1)
  step "Melyik gépen vagyunk?" \
       "hostname; ip -4 -br addr show eth0" \
       "Ez VM A, a kiszolgáló. Belső címe: 10.10.1.4"
  step "Milyen konténerek futnak?" \
       "cd ~/vm-a && docker compose ps --format 'table {{.Name}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'" \
       "web = a bejárat, api = a program, db = az adatbázis. Mindhárom fut (Up)."
  ;;
2)
  step "3. FORGATÓKÖNYV: VM A belép VM B-re, és átküld egy fájlt" \
       "~/tests/transfer-to-vm-b.sh" \
       "A két hosszú kód (ujjlenyomat) egyforma: a fájl hibátlanul átért."
  ;;
esac
printf '\n\033[1;35m[ennek a résznek vége]\033[0m\n'
