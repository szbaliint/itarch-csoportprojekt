# IT-architektúra csoportprojekt

## Összefoglalás
Két Debian 12 virtuális gép kommunikál egymással Azure-ban, két régióban, külön virtuális hálózatban.
A hálózatokat globális VNet peering köti össze, így a gépek privát IP-címen érik el egymást.

- **vm-a-server** (Sweden Central, 10.10.1.4, publikus IP: 135.116.23.76): a kiszolgáló. Három Docker-konténer fut rajta: Nginx, Flask API és PostgreSQL.
- **vm-b-client** (Denmark East, 10.20.1.4, nincs publikus IP-je): a kliens. Belépni VM A-n keresztül lehet rá.

## Kommunikációs forgatókönyvek
| # | Szolgáltatás | Irány | Port | Konténer |
|---|---|---|---|---|
| 1 | HTTP API (Nginx, Flask) | VM B → VM A | 80 | igen |
| 2 | PostgreSQL, csak olvasó felhasználóval | VM B → VM A | 5432 | igen |
| 3 | SSH és fájlátvitel (rsync) | VM A → VM B | 22 | nem |

## Technológiák
Azure (VM, VNet peering, NSG), Azure CLI, Debian 12, Docker Compose, Nginx, Python és Flask, PostgreSQL 16, ufw, iptables, OpenSSH, rsync.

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
tests/demo-vm-a.sh, demo-vm-b.sh  a videóban bemutatott parancsok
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

## Biztonság
- A forgalmat az NSG és a gépeken futó tűzfal is szűri.
- SSH-n csak kulccsal, VM A-ra csak a saját IP-címünkről lehet belépni.
- A konténerek portjai a privát IP-re vannak kötve.
- A jelszavak csak a gépeken vannak, a repóban nem szerepelnek.

## Költség és takarítás
Kis méretű gépeket, Standard HDD-t és egyetlen publikus IP-t használunk, éjfélre automatikus leállítás van beállítva.
Az értékelés után minden erőforrás törölhető:
```bash
az group delete -n rg-itarch-projekt-GPYOKM --yes
```
