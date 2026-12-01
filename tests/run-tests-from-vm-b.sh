#!/usr/bin/env bash
# Kommunikációs tesztek VM B-ről (vm-b-client, 10.20.1.4) a VM A felé (vm-a-server, 10.10.1.4).
# Futtatás VM B-n:  ./run-tests-from-vm-b.sh | tee test-vm-b-$(date +%Y%m%d-%H%M).log
# A PostgreSQL "reader" jelszava a ~/.pgpass fájlból jön (chmod 600), nem a szkriptből.
set -u
A=10.10.1.4
PASS=0; FAIL=0
ok()   { echo "  [PASS] $1"; PASS=$((PASS+1)); }
bad()  { echo "  [FAIL] $1"; FAIL=$((FAIL+1)); }
hdr()  { echo; echo "=== $1 ==="; }

echo "Teszt futtatása: $(date -Is)  gép: $(hostname)  IP: $(hostname -I)"

hdr "0. Hálózati alap: VM A privát IP-je elérhető a peeringen át"
ip route get $A | head -1
if nc -z -w3 $A 80; then ok "TCP 10.10.1.4:80 nyitott"; else bad "TCP 10.10.1.4:80 nem érhető el"; fi

hdr "1. HTTP REST API (Nginx + Flask konténer) – VM B -> VM A :80"
curl -sS -i --max-time 5 http://$A/api/health | sed -n '1p;$p'
code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 http://$A/api/health)
[ "$code" = 200 ] && ok "GET /api/health -> 200" || bad "GET /api/health -> $code"
curl -sS --max-time 5 http://$A/api/info | jq .
cip=$(curl -s --max-time 5 http://$A/api/info | jq -r .client_ip)
[ "$cip" = "10.20.1.4" ] && ok "Az API a kliens privát IP-jét látja ($cip) – a forgalom a peeringen megy" || bad "client_ip=$cip"
resp=$(curl -sS --max-time 5 -X POST -H 'Content-Type: application/json' \
  -d "{\"text\":\"Bejegyzés VM B-ről, $(date +%H:%M:%S)\"}" http://$A/api/notes)
echo "$resp" | jq .
echo "$resp" | jq -e '.id' >/dev/null && ok "POST /api/notes -> új rekord" || bad "POST /api/notes sikertelen"
curl -sS --max-time 5 http://$A/api/notes | jq -c '.[]' | tail -3

hdr "2. PostgreSQL adatbázis-elérés (konténer) – VM B -> VM A :5432, csak olvasó szerep"
psql "host=$A port=5432 dbname=itarch user=reader sslmode=prefer connect_timeout=5" -c \
  "SELECT current_user, inet_server_addr() AS db_server, count(*) AS notes FROM notes;" \
  && ok "psql SELECT a 'reader' szereppel" || bad "psql SELECT sikertelen"
if psql "host=$A port=5432 dbname=itarch user=reader connect_timeout=5" -c \
   "INSERT INTO notes(text) VALUES ('tiltott írás')" 2>&1 | grep -q "permission denied"; then
  ok "INSERT a 'reader' szereppel elutasítva (permission denied) – legkisebb jogosultság"
else bad "a 'reader' szerep írni tudott!"; fi

hdr "3. SSH + fájlátvitel – VM A -> VM B (rsync SSH-n át) eredményének ellenőrzése"
if [ -f ~/incoming/report-from-vm-a.txt ]; then
  ls -l ~/incoming/; head -5 ~/incoming/report-from-vm-a.txt; ok "VM A-ról rsync-kel átvitt fájl megérkezett"
else bad "~/incoming/report-from-vm-a.txt nem található (előbb futtasd VM A-n a transfer-to-vm-b.sh-t)"; fi
echo "SSH-belépések VM A-ról (sshd napló, journalctl):"
sudo journalctl -u ssh --no-pager -o short-iso | grep "Accepted publickey" | grep "from 10.10.1.4" | tail -3

hdr "4. Negatív tesztek – amit a hálózat NEM enged"
if nc -z -w3 $A 22; then bad "VM A SSH (22) elérhető VM B-ről – nem kellene"; else ok "VM A :22 VM B-ről tiltva (NSG Deny-Other-VNet-Inbound)"; fi
if nc -z -w3 $A 8000; then bad "az API konténer 8000-es portja közvetlenül elérhető"; else ok "API :8000 közvetlenül nem elérhető (csak Nginx-en át)"; fi

echo; echo "ÖSSZESÍTÉS: $PASS sikeres, $FAIL sikertelen"
[ $FAIL -eq 0 ]
