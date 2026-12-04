# Videóbemutató – forgatókönyv (kb. 4:30)

## Előkészítés (5 perc, felvétel előtt)
1. Portal → Virtuális gépek → **vm-a-server** és **vm-b-client** → Indítás (1–2 perc).
2. Projekt mappájában, PowerShellben: `powershell -ExecutionPolicy Bypass -File .\video-start.ps1`
   Ez megnyitja a 4 Portal-fület (erőforráscsoport, peering, NSG-szabályok, automatikus leállítás), az architektúraábrát,
   és egy Windows Terminal ablakot három füllel: **VM A**, **VM B** (már belépve) és **Helyi gép**.
3. Gyors főpróba (opcionális): VM B fülön `~/tests/run-tests-from-vm-b.sh | tail -1` → „9 sikeres, 0 sikertelen”.
4. A terminál betűméretét növeld meg (Ctrl + +), a felesleges ablakokat zárd be, az értesítéseket némítsd le (Win+N → Ne zavarjanak).
5. Felvétel indítása: **Win + Alt + R** (Xbox Game Bar) vagy OBS. A mikrofon legyen bekapcsolva.

A demószkriptek (`~/tests/demo-vm-a.sh`, `~/tests/demo-vm-b.sh`) minden lépésnél kiírják a magyarázó címet és a parancsot,
majd **Enterre** lefuttatják – így nem kell gépelni, és a parancsok élőben futnak.
**Képbe soha ne kerüljön** a `.env`, a `~/.pgpass` vagy privát kulcs tartalma – a szkriptek ezeket nem mutatják.

## Menet

| Idő | Ablak / parancs | Mit mondj |
|---|---|---|
| 0:00–0:25 | Architektúraábra | „Két Debian VM, két régióban: Sweden Central és Denmark East, külön VNetekben, globális VNet peeringgel. VM A-n három konténer fut, VM B a kliens, és nincs publikus IP-je.” |
| 0:25–1:05 | Portal-fülek: erőforráscsoport → vnet-a **Peerings** (Connected) → nsg-vm-a **bejövő szabályok** | „Itt az erőforráscsoport. A peering mindkét irányban Connected. Az NSG csak az admin IP-ről enged SSH-t, a 80-as és 5432-es portot csak VM B alhálózatáról, a többi VNet-forgalmat 4000-es prioritással tiltjuk.” |
| 1:05–1:40 | **VM A** fül: `~/tests/demo-vm-a.sh 1` (4× Enter) | „VM A-n Docker Compose-zal fut az Nginx, a Flask API és a PostgreSQL. A portok csak a privát IP-re vannak kötve, a backend hálózat belső, és mivel a Docker megkerüli az ufw-t, a DOCKER-USER láncban szűrünk: 80 és 5432 csak VNet B-ből.” |
| 1:40–2:20 | **VM B** fül: `~/tests/demo-vm-b.sh 1` – első 4 lépés | „VM B-re csak VM A-n át lehet belépni, publikus IP-je nincs. **1. forgatókönyv**: HTTP API hívás a peeringen keresztül; az API a kliens privát IP-jét látja. Új bejegyzést hozok létre, és visszalistázom.” |
| 2:20–2:55 | (folytatás) utolsó 2 lépés: psql SELECT, INSERT | „**2. forgatókönyv**: közvetlen adatbázis-elérés a csak olvasó reader szereppel – látszik az előbb létrehozott sor. Írni nem tud: permission denied, ez a legkisebb jogosultság elve.” |
| 2:55–3:30 | **VM A** fül: `~/tests/demo-vm-a.sh 2` | „**3. forgatókönyv**: VM A dedikált kulccsal SSH-zik VM B-re a privát IP-n, és rsync-kel átvisz egy jelentést; a két SHA-256 ellenőrzőösszeg egyezik.” |
| 3:30–4:05 | **VM B** fül: `~/tests/demo-vm-b.sh 2` | „VM B-n megérkezett a fájl, a napló szerint a belépés VM A-ról kulccsal történt. Negatív tesztek: VM A SSH-ja és az API 8000-es portja VM B-ről zárt. Az automatikus tesztszkript: 9 sikeres, 0 sikertelen.” |
| 4:05–4:20 | **Helyi gép** fül: `& "D:\Programs\Git\Git\bin\bash.exe" tests/external-negative-tests.sh 135.116.23.76` | „Kívülről, az internet felől a 80, 5432 és 8000 port zárt – csak az SSH nyitott, és az is csak az admin IP-ről.” |
| 4:20–4:40 | Portal: vm-a-server **Automatikus leállítás** | „Költségtakarékosság: B-sorozatú gépek, Standard HDD, egyetlen publikus IP, VPN Gateway helyett peering. VM A éjfélkor automatikusan leáll; Denmark Eastben ez a funkció nem elérhető, ezért VM B managed identityvel és crontabbal állítja le saját magát. Köszönöm a figyelmet.” |

## Felvétel után
- Nézd vissza: 4–5 perc, van hang, látszik mindhárom forgatókönyv és a konténerek.
- **Állítsd le mindkét VM-et** (Portal → Virtuális gépek → Leállítás), hogy ne fogyjon a kredit.
- Feltöltés: OneDrive / Google Drive / YouTube (nem nyilvános), „bárki, akinél a link van” jogosultsággal; privát ablakban ellenőrizd.
