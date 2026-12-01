# IT-architektúra csoportprojekt – két régiós Azure-infrastruktúra konténerizált szolgáltatásokkal

## Összefoglalás
Két Debian 12 virtuális gép két különböző Azure-régióban (Sweden Central és Denmark East), külön VNetben,
**globális VNet peeringgel** összekötve. A VM-ek közötti forgalom kizárólag privát IP-címeken halad.

- **vm-a-server** (10.10.1.4, publikus IP: 135.116.23.76) – Docker Compose-zal három konténert futtat:
  Nginx reverse proxy, Flask REST API és PostgreSQL adatbázis.
- **vm-b-client** (10.20.1.4, **nincs publikus IP**) – kliens: a peeringen keresztül hívja az API-t és az adatbázist,
  és fogadja VM A SSH/rsync kapcsolatát. Internetről közvetlenül nem érhető el, csak VM A-n keresztül (ProxyJump).

## Három kommunikációs forgatókönyv
| # | Szolgáltatás | Irány | Port | Konténer? |
|---|---|---|---|---|
| 1 | HTTP REST API (Nginx → Flask → PostgreSQL) | VM B → VM A | 80/TCP | igen |
| 2 | PostgreSQL adatbázis-elérés, csak olvasó `reader` szereppel | VM B → VM A | 5432/TCP | igen |
| 3 | SSH + fájlátvitel (rsync SSH-n), kulcsos hitelesítés | VM A → VM B; admin → VM A → VM B (ProxyJump) | 22/TCP | nem |

## Technológiák
Azure (VM, VNet, globális VNet peering, NSG, Standard publikus IP, auto-shutdown), Azure CLI, Debian 12,
Docker Engine + Docker Compose, Nginx 1.27, Python 3.12 / Flask / gunicorn / psycopg 3, PostgreSQL 16,
ufw + iptables DOCKER-USER lánc, OpenSSH, rsync, curl, jq, netcat.

## Könyvtárszerkezet
```
infra/deploy.sh                Azure-erőforrások létrehozása (az CLI)
vm-a/docker-compose.yml        konténerek (web, api, db), hálózatok, portok
vm-a/api/                      Flask API (Dockerfile, app.py, requirements.txt)
vm-a/nginx/                    Nginx reverse proxy konfiguráció + statikus oldal
vm-a/db/init/01-schema.sh      tábla és csak olvasó "reader" szerep létrehozása
vm-a/setup-vm-a.sh             Docker telepítése, ufw, DOCKER-USER szabályok, konténerek indítása
vm-b/setup-vm-b.sh             kliens eszközök, ufw
tests/run-tests-from-vm-b.sh   pozitív és negatív tesztek VM B-ről
tests/transfer-to-vm-b.sh      SSH + rsync VM A -> VM B
tests/external-negative-tests.sh  internet felőli negatív tesztek
docs/                          architektúraábra, teszt-naplók
```

## Reprodukálás
1. **Infrastruktúra** (helyi gépen, `az login` után, Azure for Students előfizetéssel):
   ```bash
   ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_itarch
   ADMIN_IP=$(curl -s https://api.ipify.org) SSH_PUBKEY=~/.ssh/id_ed25519_itarch.pub ./infra/deploy.sh
   ```
2. **SSH-konfiguráció** a helyi gépen (`~/.ssh/config`):
   ```
   Host vm-a
     HostName 135.116.23.76
     User azureuser
     IdentityFile ~/.ssh/id_ed25519_itarch
   Host vm-b
     HostName 10.20.1.4
     User azureuser
     IdentityFile ~/.ssh/id_ed25519_itarch
     ProxyJump vm-a
   ```
3. **VM A**: `scp -r vm-a tests vm-a:` majd `ssh vm-a 'sudo ~/vm-a/setup-vm-a.sh'`
4. **VM B**: `scp -r vm-b tests vm-b:` majd `ssh vm-b 'sudo ~/vm-b/setup-vm-b.sh'`
5. **Kulcs VM A → VM B** (a 3. forgatókönyvhöz):
   ```bash
   ssh vm-a 'ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519_vm_a_to_b'
   ssh vm-a 'cat ~/.ssh/id_ed25519_vm_a_to_b.pub' | ssh vm-b 'cat >> ~/.ssh/authorized_keys'
   ```
6. **Reader-jelszó VM B-re** (`~/.pgpass`, chmod 600) – a VM A `.env` fájljából, a jelszót nem írjuk ki a képernyőre:
   ```bash
   ssh vm-a 'grep ^READER_PASSWORD ~/vm-a/.env | cut -d= -f2' \
     | ssh vm-b 'umask 077; read pw; echo "10.10.1.4:5432:itarch:reader:$pw" > ~/.pgpass'
   ```

## Tesztelés
```bash
ssh vm-a '~/tests/transfer-to-vm-b.sh'                     # 3. forgatókönyv: SSH + rsync
ssh vm-b '~/tests/run-tests-from-vm-b.sh'                   # 1–3. forgatókönyv + negatív tesztek
./tests/external-negative-tests.sh 135.116.23.76              # internet felől: 80/5432/8000 zárva
```
Kézi ellenőrzés VM B-n:
```bash
curl -s http://10.10.1.4/api/info | jq .
curl -s -X POST -H 'Content-Type: application/json' -d '{"text":"teszt"}' http://10.10.1.4/api/notes | jq .
psql -h 10.10.1.4 -U reader -d itarch -c 'SELECT * FROM notes;'
```

## Biztonság röviden
Kétszintű szűrés (NSG + host-tűzfal), SSH csak kulccsal és csak az admin IP-ről, VM B-nek nincs publikus IP-je,
konténerportok csak a privát IP-re kötve, az adatbázis belső Docker-hálózaton, legkisebb jogosultságú DB-szerep,
titkok csak a VM-eken (`.env`, `.pgpass`, chmod 600).

## Költség és takarítás
Két B-sorozatú VM (Standard_B2ts_v2 + Standard_B2ats_v2), 2×30 GB Standard HDD, egy Standard publikus IP, peering-forgalom (GB-alapú).
Napi automatikus leállítás éjfélkor (VM A: DevTest Labs ütemezés; VM B: felügyelt identitás + cron, mert Denmark Eastben a DevTest Labs ütemezés nem érhető el). Bemutató és ellenőrzés után:
```bash
az group delete -n rg-itarch-projekt-GPYOKM --yes
```
