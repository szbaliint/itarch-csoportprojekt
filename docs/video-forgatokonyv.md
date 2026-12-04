# Videó-forgatókönyv – szóról szóra, egyszerűen

**Időkeret: 4–5 perc** (a kiírás pontozza). Ez a menet nagyjából 4:45.
A 🗣 sorokat mondd, a ▶ sorokat csináld. Nem kell szó szerint, mondd a saját szavaiddal.

## A projekt egy bekezdésben, hogy értsd, miről beszélsz
Van két gépünk a felhőben, két országban. Olyan, mint két iroda. **VM A** (Svédország) az, ahol a munka folyik: itt fut egy kis jegyzetelő program és az adatbázisa. **VM B** (Dánia) az ügyfél, aki ezt használja. A két iroda között van egy **privát folyosó** (peering), így nem az utcán, vagyis a nyílt interneten át beszélgetnek. Az ajtókban **portás** áll (NSG, tűzfal), aki csak azt engedi be, aki a listán van.

## Felvétel előtt
1. Fusson mindkét VM, és legyen nyitva a Terminal a három füllel, a négy Portal-fül és az ábra. Ha nincs: `powershell -ExecutionPolicy Bypass -File .\video-start.ps1`
2. Terminálban nagyítás: **Ctrl és +**, 3–4-szer. Értesítések némítása.
3. Egyszer menj végig rajta felvétel nélkül, stopperrel.
4. Felvétel indítása és leállítása: **Win + Alt + R**. A Game Bar egyszerre csak egy ablakot vesz fel, itt pedig váltani kell böngésző és terminál között, ezért **teljes képernyőt** rögzíts: OBS, vagy a Képmetsző (Win + Shift + R) az egész képernyőt kijelölve.

**A demószkript így működik:** kiírja a kérdést és a parancsot, majd vár. Elmondod, mi jön, **Entert** nyomsz, lefut, és a kék `=>` sor emlékeztet, mit kell látni. A kék sor előre megírt szöveg: mindig nézd meg, hogy az eredmény tényleg azt mutatja-e.

---

## 1. Miről szól? (0:00–0:35)
▶ Az **architektúraábra** látszik. Az egérrel mutass arra, amiről beszélsz.

🗣 „Sziasztok! A projektünkben két virtuális gép beszélget egymással az Azure felhőben. Az egyik Svédországban van, ő VM A, a kiszolgáló. A másik Dániában, ő VM B, az ügyfél. A két hálózatot egy privát összeköttetés, úgynevezett peering köti össze. Olyan ez, mint egy belső folyosó két iroda között: nem kell kimenni az utcára, vagyis az internetre. VM B-nek nincs is nyilvános címe.”

## 2. Az Azure-ban (0:35–1:15)
▶ Portal, **erőforráscsoport** fül.

🗣 „Itt van minden, amit létrehoztunk: a két gép, a hálózatok és a tűzfalszabályok.”

▶ **Peerings** fül, mutass a *Connected* feliratra.

🗣 „Ez a folyosó a két hálózat között. Connected, tehát él.”

▶ **nsg-vm-a bejövő szabályok** fül, menj végig felülről lefelé.

🗣 „Ez pedig a portás VM A ajtajában. Belépni csak a mi gépünkről lehet. A weboldalt és az adatbázist csak VM B hálózata éri el. A többieket elküldi.”

## 3. A konténerek (1:15–1:45)
▶ Terminal, **VM A** fül: `~/tests/demo-vm-a.sh 1`, majd 2 × Enter.

🗣 *(a második Enter után)* „VM A-n három konténer fut. A konténer olyan, mint egy doboz, amiben a program mindennel együtt van, ami kell neki. A web a bejárat, ez egy Nginx. Az api maga a program, ezt mi írtuk Pythonban. A db az adatbázis, PostgreSQL. Mindhárom fut. A portok csak a belső címen nyitottak.”

## 4. Első forgatókönyv: a program megszólítása (1:45–2:30)
▶ **VM B** fül: `~/tests/demo-vm-b.sh 1`, majd Enter.

🗣 „Átmentünk VM B-re, az ügyfélhez. Az első forgatókönyvben megszólítja a VM A-n futó programot.”

▶ Enter *(api/info)*

🗣 „Válaszolt. Azt is látja, ki kérdezte: 10.20.1.4, ez VM B belső címe. Tehát tényleg a privát folyosón mentünk.”

▶ Enter *(új bejegyzés)*

🗣 „Most beküldünk egy üzenetet. Elmentette, és kapott egy sorszámot.”

## 5. Második forgatókönyv: az adatbázis (2:30–3:05)
▶ Enter *(olvasás)*

🗣 „A második forgatókönyvben kihagyjuk a programot, és közvetlenül az adatbázist kérdezzük. Legfelül ott az üzenet, amit az előbb küldtünk.”

▶ Enter *(írási próba)*

🗣 „És ha írni próbálunk? Permission denied, nem engedi. Ezt szándékosan állítottuk így: ez a felhasználó csak olvashat. Mindenki csak annyi jogot kap, amennyi kell neki.”

## 6. Harmadik forgatókönyv: fájlküldés (3:05–3:45)
▶ **VM A** fül: `~/tests/demo-vm-a.sh 2`, majd Enter.

🗣 „A harmadik forgatókönyv visszafelé megy: VM A belép VM B-re, jelszó helyett kulccsal, és átküld egy fájlt. Ez a két hosszú kód a fájl ujjlenyomata, az egyik a küldőnél, a másik a fogadónál. Egyforma, tehát hibátlanul átért.”

▶ **VM B** fül: `~/tests/demo-vm-b.sh 2`, majd Enter.

🗣 „És itt is van VM B-n.”

## 7. Ami nem működhet (3:45–4:25)
▶ Enter *(SSH-próba)*

🗣 „Azt is megnéztük, hogy ami tilos, az tényleg tilos-e. VM B nem tud belépni VM A-ra. Zárva, így a jó.”

▶ Enter *(minden ellenőrzés, kb. 10 másodperc, közben beszélj)*

🗣 „Ez a szkript egyben lefuttatja az összes ellenőrzést, így bárki megismételheti. Kilenc sikeres, nulla sikertelen.”

▶ **Helyi gép** fül:
```powershell
& "D:\Programs\Git\Git\bin\bash.exe" tests/external-negative-tests.sh 135.116.23.76
```
🗣 „Végül kívülről, az internetről próbáljuk: a weboldal, az adatbázis és a program sem érhető el.”

## 8. Költség és zárás (4:25–4:45)
▶ Portal, **automatikus leállítás** fül.

🗣 „Figyeltünk a költségre is: kicsi gépeket és olcsó lemezt választottunk, és éjfélre automatikus leállítást állítottunk be. Köszönjük a figyelmet!”

---

## Ha valami félremegy
- **Elrontottad a szöveget:** tarts egy kis szünetet, és mondd újra. A rossz részt utólag kivághatod.
- **Kifutsz az 5 percből:** a 7. részből hagyd ki az SSH-próba magyarázatát, az összesítés úgyis tartalmazza.
- **Nem jön válasz:** Ctrl + C, és indítsd újra a szkriptet. Bármennyiszer futtatható.
- **Megszakadt a belépés:** a Helyi gép fülön `ssh -F ssh_config vm-a` vagy `ssh -F ssh_config vm-b`.

## Ha az oktató rákérdez
| Kérdés | Rövid válasz |
|---|---|
| Miért peering és nem VPN? | Olcsóbb és egyszerűbb, a forgalom pedig a Microsoft saját hálózatán marad. |
| Miért konténer? | Ugyanúgy indul bármelyik gépen, és egy paranccsal újraépíthető. |
| Mi az az NSG? | Az Azure tűzfala: lista arról, ki, honnan, melyik porton jöhet be. |
| Miért van külön `reader` felhasználó? | Ha kiszivárog a jelszava, akkor sem lehet vele módosítani az adatokat. |
| Hogyan lépsz be VM B-re, ha nincs nyilvános címe? | VM A-n keresztül, ő az ugródeszka (ProxyJump). |
| Hogyan áll le VM B? | Dániában nincs beépített automatikus leállítás, ezért egy időzített feladat állítja le, a gép saját, csak erre az egy gépre szóló jogosultságával. |

## Felvétel után
- Nézd vissza: 4–5 perc, van hang, olvasható a szöveg, megvan mindhárom forgatókönyv és a konténerek.
- Nem látszik jelszó vagy kulcs. A Portalon az e-mail-címed és az előfizetés-azonosító látszhat; ha zavar, takard ki.
- Állítsd le mindkét VM-et (Portal → Virtuális gépek → Leállítás).
- Töltsd fel (OneDrive, Google Drive vagy nem nyilvános YouTube), és privát ablakban próbáld ki a linket.
