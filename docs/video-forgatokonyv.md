# Videó-forgatókönyv

Időkeret: 4–5 perc, a menet kb. 4:30. Az idézett szöveget mondd, nem kell szó szerint.

## Felvétel előtt
1. Fusson mindkét VM. Ha nincs minden nyitva: `powershell -ExecutionPolicy Bypass -File .\video-start.ps1`
2. Terminálban Ctrl és + a nagyobb betűhöz, értesítések kikapcsolva.
3. Teljes képernyőt rögzíts (OBS vagy Win + Shift + R). A Win + Alt + R csak egy ablakot vesz fel.
4. Egyszer menj végig rajta stopperrel.

A `demo-vm-*.sh` kiírja a következő parancsot, és Enterre futtatja. Előbb mondd el, mi következik, utána Enter.

## 1. Bevezetés (0:00–0:35)
Képernyő: architektúraábra

> „A projektünkben két Debian virtuális gép kommunikál egymással Azure-ban. VM A Svédországban fut, ő a kiszolgáló: rajta van a webes API és az adatbázis. VM B Dániában van, ő a kliens. A két gép külön virtuális hálózatban van, ezeket VNet peering köti össze, így privát IP-címeken érik el egymást, és a forgalmuk nem megy ki a nyílt internetre. VM B-nek publikus IP-címe sincs.”

## 2. Infrastruktúra az Azure Portalon (0:35–1:15)
Képernyő: erőforráscsoport

> „Ebben az erőforráscsoportban van minden: a két gép, a hálózatok és a hálózati biztonsági csoportok.”

Képernyő: vnet-a, Peerings

> „A peering állapota Connected, tehát a két hálózat között él a kapcsolat.”

Képernyő: nsg-vm-a, bejövő szabályok

> „Az NSG az Azure tűzfala. SSH-val csak a mi IP-címünkről lehet belépni. A 80-as portot, vagyis az API-t, és az 5432-est, vagyis az adatbázist csak VM B alhálózata éri el. Minden mást tiltunk.”

## 3. Konténerek (1:15–1:45)
VM A fül: `~/tests/demo-vm-a.sh 1`

Enter: `hostname -I`, Enter: `docker ps`

> „VM A-n három Docker-konténer fut. Az Nginx fogadja a kéréseket, és továbbítja az API-nak, amit Pythonban írtunk. Az adatokat PostgreSQL tárolja. A portoknál látszik, hogy az Nginx és az adatbázis csak a 10.10.1.4-es privát címen érhető el, az API pedig közvetlenül kívülről sehogy.”

## 4. Első forgatókönyv: HTTP API (1:45–2:25)
VM B fül: `~/tests/demo-vm-b.sh 1`

Enter: `hostname -I`, Enter: `curl .../api/info`

> „Az első forgatókönyvben VM B HTTP-n hívja a VM A-n futó API-t. A válaszban a kliens címe 10.20.1.4, ez VM B privát IP-je, tehát a kérés tényleg a peeringen ment át.”

Enter: `curl ... /api/notes`

> „Most létrehozunk egy új bejegyzést. Az API elmentette az adatbázisba, és visszaadta az azonosítóját.”

## 5. Második forgatókönyv: adatbázis (2:25–3:00)
Enter: `psql ... select`

> „A második forgatókönyvben VM B közvetlenül a PostgreSQL-hez csatlakozik. Az első sorban ott van az előbb létrehozott bejegyzés.”

Enter: `psql ... insert`

> „Ez a felhasználó csak olvasási jogot kapott, ezért az írást az adatbázis elutasítja: permission denied. Így ha valaki megszerezné a jelszavát, akkor sem tudná módosítani az adatokat.”

## 6. Harmadik forgatókönyv: fájlátvitel SSH-n (3:00–3:40)
VM A fül: `~/tests/demo-vm-a.sh 2`

Enter: `docker ps > ...`, Enter: `rsync ...`

> „A harmadik forgatókönyv fordított irányú: VM A csatlakozik VM B-hez SSH-n, kulcsos hitelesítéssel. A konténerek listáját fájlba mentjük, és rsync-kel átküldjük.”

Enter: `sha256sum ...`, Enter: `ssh ... sha256sum ...`

> „A két gépen kiszámolt ellenőrzőösszeg megegyezik, tehát a fájl hibátlanul megérkezett.”

## 7. Tiltott kapcsolatok (3:40–4:15)
VM B fül: `~/tests/demo-vm-b.sh 2`

Enter: `cat ...`, Enter: `nc ... 80`

> „Itt a fájl VM B-n. Nézzük meg azt is, mi nem érhető el. A 80-as port nyitva van, ezt használta az API-hívás.”

Enter: `nc ... 22`, Enter: `nc ... 8000` (mindkettő 3 másodpercig vár)

> „Az SSH viszont VM B felől tiltott, és az API belső portja sem érhető el közvetlenül, csak az Nginxen keresztül.”

Helyi gép fül: `curl.exe -m 5 http://135.116.23.76`

> „Az internet felől, VM A publikus címén sem válaszol a webszolgáltatás.”

## 8. Költségek, zárás (4:15–4:30)
Képernyő: vm-a-server, automatikus leállítás

> „A költségek miatt kis méretű gépeket és Standard HDD-t választottunk, és éjfélre automatikus leállítást állítottunk be. Köszönjük a figyelmet!”

## Ha gond van
- Elakadt parancs: Ctrl + C, majd indítsd újra a szkriptet. Többször is futtatható.
- Megszakadt SSH: a Helyi gép fülön `ssh -F ssh_config vm-a` vagy `ssh -F ssh_config vm-b`.
- Ha kifutsz az 5 percből, a 7. részt rövidítsd.

## Várható kérdések
- **Miért peering, miért nem VPN?** Olcsóbb és egyszerűbb, nem kell hozzá átjáró, és a forgalom a Microsoft hálózatán marad.
- **Miért konténerek?** A szolgáltatások elkülönülnek egymástól, és a környezet egy paranccsal újra felépíthető.
- **Hogyan lehet belépni VM B-re publikus IP nélkül?** VM A-n keresztül, SSH ProxyJumppal.
- **Hogyan áll le VM B?** Az ő régiójában nincs beépített automatikus leállítás, ezért cron feladat állítja le managed identityvel, amelynek csak erre az egy gépre van joga.

## Felvétel után
- Nézd vissza: 4–5 perc, van hang, olvasható a szöveg, nem látszik jelszó vagy kulcs.
- Állítsd le mindkét VM-et.
- Töltsd fel, és privát ablakban próbáld ki a linket.
