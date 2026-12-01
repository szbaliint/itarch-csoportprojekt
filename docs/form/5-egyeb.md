Megvalósítás során hozott döntések és tapasztalatok

1. Az Azure for Students korlátai: csak öt régió engedélyezett (policy), egyes méretek régiónként nem elérhetők („NotAvailableForSubscription”), és előfordult kapacitáshiány („AllocationFailed”) is. Ezért a régiót és a VM-méretet az az vm list-skus paranccsal előre ellenőriztük, majd az Azure által javasolt, egyenértékű méretre váltottunk.

2. Docker és tűzfal: a Docker által publikált portok megkerülik az ufw-t, mert a Docker saját iptables-szabályokat (DOCKER lánc) használ. Ha csak ufw-t használtunk volna, a 80-as és 5432-es port a gépen nem lett volna szűrve. A megoldás a DOCKER-USER lánc, kiegészítve azzal, hogy a portok csak a privát IP-re vannak kötve.

3. Automatikus leállítás régiófüggősége: a DevTest Labs auto-shutdown erőforrás Denmark East-ben nem érhető el. Helyette VM B felügyelt identitással, cron-ból szabadítja fel saját magát. Az identitás szerepköre csak erre az egy VM-re vonatkozik, így egy esetleges kompromittálás esetén sem fér hozzá más erőforráshoz.

4. Peering és NSG: a VirtualNetwork szolgáltatáscímke a peering után a távoli VNetet is magában foglalja. Ezért az alapértelmezett AllowVnetInBound szabály mindent engedne a két gép között. Ezt egy saját, 4000-es prioritású Deny szabállyal zártuk le, csak a szükséges portokat engedve.

5. Reprodukálhatóság: minden lépés szkriptben van (infra/deploy.sh, vm-a/setup-vm-a.sh, vm-b/setup-vm-b.sh, tests/*.sh), így a környezet üres előfizetésből néhány perc alatt újra felépíthető. A titkok minden futáskor újragenerálódnak.

Mappa- és fájllista: lásd README „Könyvtárszerkezet”.

Takarítás az ellenőrzés után: az group delete -n rg-itarch-projekt-GPYOKM --yes. Ez a projekt minden erőforrását törli (VM-ek, lemezek, publikus IP, VNetek, NSG-k, peering).
