Amit a megvalósítás közben tanultunk:

1. Az Azure for Students előfizetésben nem minden régió és gépméret érhető el. Érdemes a telepítés előtt ellenőrizni, mi választható, mert nálunk emiatt kellett régiót és méretet is váltani.

2. A Docker megkerüli az ufw tűzfalat. Hiába tiltja az ufw a portot, a Docker által publikált port elérhető maradhat. Ezt a DOCKER-USER lánc szabályaival oldottuk meg.

3. A peering alapból mindent átenged a két hálózat között, mert az Azure alapszabálya a társított VNetet is belső hálózatnak tekinti. Ezért kellett külön tiltó szabály.

4. Az automatikus leállítás Denmark Eastben nem érhető el. VM B-n ezért egy éjféli cron feladatot állítottunk be, amely a gép saját felügyelt identitásával kéri a leállítást. Ez az identitás csak ezt az egy gépet kezelheti.

A képen a vnet-a peeringje látszik: az állapota Connected, és teljesen szinkronizált.

Takarítás az értékelés után:
az group delete -n rg-itarch-projekt-GPYOKM --yes
