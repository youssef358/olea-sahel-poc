# PoC Oléa Sahel

Deux applications Mule, une par ESB :

- `esb-amont` (port 8091) : agriculteurs, apports, analyses, lots
- `esb-aval` (port 8092) : clients, commandes, factures

Les contrats d'API sont dans `src/main/resources/api` de chaque projet. La stratégie ESB est dans `docs/strategie-esb.md`.

## Services

| Service | ESB | Endpoints |
|---|---|---|
| Agriculteurs | amont | `GET/POST /agriculteurs`, `GET /agriculteurs/{id}` |
| Apports | amont | `POST /apports`, `POST /apports/import-pesagepro`, `GET /apports/{id}` |
| Analyses | amont | `PUT /apports/{id}/analyse` |
| Lots | amont | `GET /lots`, `GET /lots/{id}`, `PUT /lots/{id}/reservation`, `GET /lots/{id}/tracabilite` |
| Clients | aval | `GET/POST /clients`, `GET /clients/{id}` |
| Commandes | aval | `POST /commandes`, `GET /commandes/{id}` |
| Factures | aval | `POST /factures`, `GET /factures/{id}`, `GET /factures/{id}/tracabilite` |

## Lancement

1. Importer les deux projets dans Anypoint Studio (Anypoint Studio project from File System).
2. Créer une Run Configuration qui contient les deux projets, puis la lancer.
3. Consoles : http://localhost:8091/console/ et http://localhost:8092/console/
4. Scénario complet : `sh demo.sh`

Par défaut, les bases sont en H2 (en mémoire) et se remplissent au démarrage. Pour utiliser MySQL, exécuter les scripts de `db/` puis modifier `config.properties`.
