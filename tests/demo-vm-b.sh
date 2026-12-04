#!/usr/bin/env bash
# Videós demó – VM B (az "ügyfél"). Kiírja a parancsot, Enterre lefuttatja, utána elmondja, mit látunk.
# Használat: ~/tests/demo-vm-b.sh 1   (1. és 2. forgatókönyv: API, adatbázis)
#            ~/tests/demo-vm-b.sh 2   (megérkezett fájl, tiltások, összesítés)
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
       "Ez VM B, az ügyfél. Belső címe: 10.20.1.4"
  step "1. FORGATÓKÖNYV: megszólítjuk a VM A-n futó programot" \
       "curl -s http://10.10.1.4/api/info | jq ." \
       "Válaszolt, és látja, ki kérdezte: client_ip = 10.20.1.4, vagyis VM B"
  step "Beküldünk egy új bejegyzést" \
       "curl -s -X POST -H 'Content-Type: application/json' -d '{\"text\":\"Szia, ezt VM B küldte!\"}' http://10.10.1.4/api/notes | jq ." \
       "A program elmentette, és sorszámot (id) adott neki"
  step "2. FORGATÓKÖNYV: közvetlenül az adatbázisból olvasunk" \
       "psql -h 10.10.1.4 -U reader -d itarch -c 'SELECT id, text, source_ip FROM notes ORDER BY id DESC LIMIT 4;'" \
       "Legfelül ott van, amit az előbb küldtünk be"
  step "Mi történik, ha ezzel a felhasználóval írni próbálunk?" \
       "psql -h 10.10.1.4 -U reader -d itarch -c \"INSERT INTO notes(text) VALUES ('tiltott');\"" \
       "permission denied = nem engedi. Ez a jó eredmény: a reader csak olvashat"
  ;;
2)
  step "Megérkezett a fájl VM A-ról?" \
       "ls -l ~/incoming/; cat ~/incoming/report-from-vm-a.txt" \
       "Itt van, és el is tudjuk olvasni"
  step "Be tudunk lépni VM B-ről VM A-ra? (nem szabadna)" \
       "nc -z -w3 10.10.1.4 22 && echo NYITVA || echo ZÁRVA" \
       "ZÁRVA = így a jó. VM B csak azt éri el, amire szüksége van"
  step "Minden ellenőrzés egyszerre, automatikusan" \
       "~/tests/run-tests-from-vm-b.sh | grep -E 'PASS|FAIL|ÖSSZES'" \
       "PASS = rendben. A sikertelenek száma 0 legyen"
  ;;
esac
printf '\n\033[1;35m[ennek a résznek vége]\033[0m\n'
