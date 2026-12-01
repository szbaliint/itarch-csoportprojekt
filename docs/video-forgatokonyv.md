# Videóbemutató – forgatókönyv (kb. 4:30)

Felvétel: képernyőfelvétel (pl. Windows: Win+Alt+R az Xbox Game Barral, vagy OBS), egy terminálablak + Azure Portal.
Előtte: mindkét VM fusson (Portal → Virtuális gépek → Indítás), és egyszer futtasd le a teszteket, hogy biztosan működjenek.
Feltöltés: OneDrive / Google Drive / YouTube (nem nyilvános), a link „bárki megtekintheti” jogosultsággal.

| Idő | Mit mutass | Mit mondj |
|---|---|---|
| 0:00–0:25 | Az architektúraábra (docs/architecture.png) | „Két Debian VM, két régióban: Sweden Central és Denmark East, külön VNetekben, globális VNet peeringgel. VM A-n három konténer fut, VM B a kliens, és nincs publikus IP-je.” |
| 0:25–1:05 | Azure Portal → rg-itarch-projekt-GPYOKM erőforráslista; vnet-a → Peerings (Connected); nsg-vm-a bejövő szabályai | „Itt az erőforráscsoport. A peering mindkét irányban Connected. Az NSG csak az admin IP-ről enged SSH-t, a 80-as és 5432-es portot csak VM B alhálózatáról, a többi VNet-forgalmat 4000-es prioritással tiltjuk.” |
| 1:05–1:35 | Terminál: `ssh vm-a` → `docker compose -f ~/vm-a/docker-compose.yml ps` | „Belépek VM A-ra kulccsal. Docker Compose-zal fut az Nginx, a Flask API és a PostgreSQL; a portok csak a privát IP-re vannak kötve.” |
| 1:35–2:25 | `ssh vm-b` (ProxyJump) → `curl -s http://10.10.1.4/api/info \| jq .` → POST `/api/notes` → GET `/api/notes` | „VM B-re csak VM A-n át lehet belépni. **1. forgatókönyv**: HTTP API hívás a peeringen keresztül; az API a kliens privát IP-jét, 10.20.1.4-et látja. Új bejegyzést hozok létre, ami az adatbázisba kerül.” |
| 2:25–3:05 | VM B: `psql -h 10.10.1.4 -U reader -d itarch -c 'SELECT * FROM notes;'` majd egy INSERT kísérlet | „**2. forgatókönyv**: közvetlen adatbázis-elérés a csak olvasó reader szereppel – látszik az előbb létrehozott sor. Írni nem tud: permission denied, ez a legkisebb jogosultság elve.” |
| 3:05–3:40 | VM A: `~/tests/transfer-to-vm-b.sh` | „**3. forgatókönyv**: VM A SSH-val, dedikált kulccsal belép VM B-re, és rsync-kel átvisz egy jelentést; a két SHA-256 ellenőrzőösszeg egyezik.” |
| 3:40–4:15 | VM B: `~/tests/run-tests-from-vm-b.sh` (összesítés), majd helyi gépen `./tests/external-negative-tests.sh <PIP>` | „Az automatikus tesztszkript minden pozitív és negatív esetet lefuttat: VM B-ről VM A SSH-ja és az API 8000-es portja tiltott, kívülről a 80, 5432 és 8000 zárt.” |
| 4:15–4:40 | Portal: VM → Automatikus leállítás; ábra költség-része | „Költségtakarékosság: B-sorozatú gépek, HDD, egyetlen publikus IP, VPN Gateway helyett peering, éjféli automatikus leállítás. Köszönöm a figyelmet.” |
