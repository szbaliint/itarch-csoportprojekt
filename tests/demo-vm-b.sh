#!/usr/bin/env bash
# ./demo-vm-b.sh 1|2 - Enterre futtatja a következő parancsot
cd ~
export PSQL_PAGER=cat
run() { read -rp "\$ $1"; bash -c "$1"; echo; }

case "${1:-1}" in
1)
  run "hostname -I"
  run "curl -s http://10.10.1.4/api/info | jq"
  run "curl -s -H 'Content-Type: application/json' -d '{\"text\":\"hello VM B-ről\"}' http://10.10.1.4/api/notes | jq"
  run "psql -h 10.10.1.4 -U reader itarch -c 'select id, text, source_ip from notes order by id desc limit 5'"
  run "psql -h 10.10.1.4 -U reader itarch -c \"insert into notes (text) values ('teszt')\""
  ;;
2)
  run "cat incoming/report-from-vm-a.txt"
  run "nc -zv -w 3 10.10.1.4 80"
  run "nc -zv -w 3 10.10.1.4 22"
  run "nc -zv -w 3 10.10.1.4 8000"
  ;;
esac
