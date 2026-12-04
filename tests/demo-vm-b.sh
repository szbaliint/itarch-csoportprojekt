#!/usr/bin/env bash
# Videós demó – VM B (vm-b-client). Minden lépés: kiírja a parancsot, Enterre lefuttatja.
# Használat: ~/tests/demo-vm-b.sh 1   (1–2. forgatókönyv: HTTP API, PostgreSQL)
#            ~/tests/demo-vm-b.sh 2   (3. forgatókönyv ellenőrzése + negatív tesztek + összesítő)
cd ~ || exit 1
step() {
  printf '\n\033[1;33m# %s\033[0m\n' "$1"
  printf '\033[1;32mazureuser@%s:~$\033[0m %s' "$(hostname)" "$2"
  read -r _
  bash -c "$2"
}
case "${1:-1}" in
1)
  step "VM B: privát IP, nincs publikus IP; útvonal VM A felé a peeringen" \
       "hostname -I; ip route get 10.10.1.4 | head -1"
  step "1. forgatókönyv – HTTP API (Nginx + Flask konténer) a peeringen át" \
       "curl -s http://10.10.1.4/api/info | jq ."
  step "Új bejegyzés létrehozása (POST) – az adatbázisba kerül" \
       "curl -s -X POST -H 'Content-Type: application/json' -d '{\"text\":\"Videós demó – VM B-ről\"}' http://10.10.1.4/api/notes | jq ."
  step "Bejegyzések listája (GET)" \
       "curl -s http://10.10.1.4/api/notes | jq -c '.[]'"
  step "2. forgatókönyv – PostgreSQL közvetlenül, csak olvasó 'reader' szereppel" \
       "psql -h 10.10.1.4 -U reader -d itarch -c 'SELECT id, text, source_ip FROM notes ORDER BY id;'"
  step "Írási kísérlet a reader szereppel – elvárt: permission denied" \
       "psql -h 10.10.1.4 -U reader -d itarch -c \"INSERT INTO notes(text) VALUES ('tiltott');\""
  ;;
2)
  step "3. forgatókönyv eredménye – a VM A-ról érkezett fájl és ellenőrzőösszege" \
       "ls -l ~/incoming/; sha256sum ~/incoming/report-from-vm-a.txt"
  step "SSH-napló: a belépések forrása VM A (10.10.1.4), kulccsal" \
       "sudo journalctl -u ssh --no-pager -o short-iso | grep 'Accepted publickey' | tail -3 | sed 's/SHA256:.*/SHA256:<.>/'"
  step "Negatív teszt: VM A SSH-ja VM B-ről tiltott (NSG 4000 Deny)" \
       "nc -z -w3 10.10.1.4 22 && echo NYITOTT || echo 'ZÁRVA – ahogy kell'"
  step "Negatív teszt: az API 8000-es portja közvetlenül nem érhető el" \
       "nc -z -w3 10.10.1.4 8000 && echo NYITOTT || echo 'ZÁRVA – ahogy kell'"
  step "Teljes automatikus tesztszkript – összesítés" \
       "~/tests/run-tests-from-vm-b.sh | tail -4"
  ;;
esac
printf '\n\033[1;36m[demó rész vége]\033[0m\n'
