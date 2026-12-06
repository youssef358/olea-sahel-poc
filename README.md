# PoC Oléa Sahel

Preuve de concept du projet d'urbanisation du SI d'Oléa Sahel (INSAT, module Urbanisation des SI, groupe 5).

- **Étape 2** : deux applications Mule, une par ESB, avec leurs services REST.
- **Étape 3** : les processus P1 (réception et paiement des apports d'olives) et P2 (traitement d'une commande
  export) s'exécutent dans **Camunda 7**. Camunda appelle les ESB à travers la passerelle **Kong** ; deux
  services s'ajoutent à l'ESB aval (Expéditions, Paiements). Le rapport est dans `rapport/rapport-etape3.pdf`.

Chaîne des appels : Tasklist (utilisateurs des départements) → Camunda (ordre et conditions) → Kong (clé, droits,
journal) → ESB amont ou aval (formats des applications) → base de l'ESB ou application conservée (export Sage).
Camunda n'appelle jamais un port d'ESB directement et ne lit aucune base (principe 3).

## Contenu du dépôt

| Dossier ou fichier | Contenu |
|---|---|
| `esb-amont/` (port 8091) | Agriculteurs, Apports, Analyses, Lots |
| `esb-aval/` (port 8092) | Clients, Commandes, Factures, Expéditions, Paiements |
| `camunda/oleasahel-processus/` | Application de processus (WAR) : `p1-apports.bpmn`, `p2-commande.bpmn`, `classer-echantillon.dmn`, formulaires de la Tasklist, configuration de la passerelle |
| `camunda/setup-users.sh` | Groupes (un par département), utilisateurs (un par rôle) et autorisations, par l'API REST |
| `gateway/` | Kong 3.9 sans base de données : `kong.yml` (routes, clés de test, limite de débit, journal), `docker-compose.yml` |
| `demo.sh` | Démo des services des ESB (étape 2), puis des services de l'étape 3 et des contrôles de Kong |
| `demo-camunda.sh` | Démo de bout en bout de P1 et P2 dans Camunda (sept scénarios, avec vérification des données) |
| `mesures.sh` | Durées lues dans l'historique de Camunda, temps de la traçabilité, surcoût de Kong, incident |
| `docs/strategie-esb.md` | Stratégie ESB : flux, modes synchrone et asynchrone, erreurs, passerelle |
| `rapport/` | Sources Typst, figures et `rapport-etape3.pdf` |

Les contrats d'API sont dans `src/main/resources/api` de chaque ESB. Les types partagés
(`oleasahel-types.raml`) et les fonctions de conversion (`olea/canonique.dwl`) sont identiques dans les deux projets.

## Services

Neuf services ; les ajouts de l'étape 3 sont en gras.

| Service | ESB | Endpoints |
|---|---|---|
| Agriculteurs | amont | `GET /agriculteurs` (**filtre `?cin=`**), `POST /agriculteurs`, `GET /agriculteurs/{id}` |
| Apports | amont | `POST /apports`, `POST /apports/import-pesagepro`, `GET /apports/{id}`, **`POST /apports/{id}/bon-achat`** |
| Analyses | amont | `PUT /apports/{id}/analyse` |
| Lots | amont | `GET /lots`, `GET /lots/{id}`, `PUT /lots/{id}/reservation`, **`DELETE /lots/{id}/reservation`**, **`GET /lots/{id}/certificat`**, `GET /lots/{id}/tracabilite` |
| Clients | aval | `GET/POST /clients`, `GET /clients/{id}` |
| Commandes | aval | `POST /commandes` (**`?reserver=false`**), `GET /commandes/{id}`, **`POST /commandes/{id}/reservation`** |
| Factures | aval | `POST /factures` (**rejouable, commande expédiée acceptée**), `GET /factures/{id}`, `GET /factures/{id}/tracabilite` |
| **Expéditions** | aval | **`POST /expeditions`, `GET /expeditions/{id}`, `PUT /expeditions/{id}/declaration`** |
| **Paiements** | aval | **`POST /paiements`, `GET /paiements/{id}`** (virement à un agriculteur ou encaissement d'un client, écritures Sage) |

À travers Kong, les mêmes services sont sous `http://localhost:8000/api/amont/...` et `http://localhost:8000/api/aval/...`.

## Installer et lancer

Outils : JDK 17, `curl`, `jq` et un shell POSIX (Git Bash sous Windows), Docker Desktop pour Kong.
Versions utilisées pour le PoC : Camunda 7.18 (distribution Tomcat 9), Mule 4.13 EE, Kong 3.9.5.

### 1. Passerelle Kong

```sh
cd gateway
docker compose up -d
curl -i http://localhost:8000/api/amont/lots      # 401 : la clé manque, Kong refuse
docker logs -f oleasahel-kong                     # journal des appels (une ligne JSON par appel)
```

Kong lit `kong.yml` au démarrage (mode sans base). Après une modification : `docker compose restart`.
Kong joint les ESB par `host.docker.internal` (ports 8091 et 8092 de la machine).

### 2. Les deux ESB

Comme à l'étape 2, on peut importer `esb-amont` et `esb-aval` dans Anypoint Studio et les lancer ensemble.
Sans Studio ouvert, on les construit avec Maven et on les dépose dans un runtime Mule autonome :

```sh
# Maven et le runtime fournis avec Anypoint Studio, par exemple :
#   C:\AnypointStudio\plugins\org.mule.tooling.maven.dist_*\apache-maven-*\bin\mvn
#   C:\AnypointStudio\plugins\org.mule.tooling.server.4.13.ee_*\mule   (à copier, par exemple dans C:\mule)
cd esb-amont && mvn clean package -DskipTests && cd ..
cd esb-aval  && mvn clean package -DskipTests && cd ..
cp esb-amont/target/esb-amont-1.0.0-SNAPSHOT-mule-application.jar $MULE_HOME/apps/esb-amont.jar
cp esb-aval/target/esb-aval-1.0.0-SNAPSHOT-mule-application.jar   $MULE_HOME/apps/esb-aval.jar
$MULE_HOME/bin/mule          # (mule.bat sous Windows)
```

- Les `pom.xml` déclarent le dépôt public de MuleSoft : une dépendance du module APIkit n'est pas sur le dépôt
  privé sans identifiants.
- Mule retire le `.jar` de `apps/` une fois l'application déployée et crée `esb-amont-anchor.txt`. Supprimer ce
  fichier arrête l'application ; redéposer le `.jar` la redéploie, bases H2 remises à neuf.
- Pour redéployer sans redémarrer Mule, monter `wrapper.java.additional.<n>=-XX:MaxMetaspaceSize=1024m`
  dans `conf/wrapper.conf` (256m par défaut : le troisième redéploiement manque de mémoire). Chaque
  redéploiement garde un peu de mémoire : après quelques démonstrations complètes, redémarrer Mule.
  Lancer Mule depuis son propre dossier : en cas de manque de mémoire, la JVM y écrit un vidage `.hprof`.
- Les bases sont en H2 (en mémoire) et se remplissent au démarrage. Pour MySQL, exécuter les scripts de
  `db/` puis modifier `config.properties`.
- L'ESB aval écrit les fichiers d'import de Sage 100 dans `$MULE_HOME/sage-import/`
  (`facture-<id>.csv`, `paiement-<id>.csv`).
- Consoles des API : http://localhost:8091/console/ et http://localhost:8092/console/

### 3. Camunda 7

1. Télécharger la distribution Tomcat de Camunda 7.18 et la décompresser ; `JAVA_HOME` pointe sur un JDK 17.
2. Dans `server/apache-tomcat-9.0.58/conf/bpm-platform.xml`, ajouter dans `<properties>` du moteur :

   ```xml
   <!-- identifiants des utilisateurs avec un point : agent.reception -->
   <property name="userResourceWhitelistPattern">[a-zA-Z0-9]+([.][a-zA-Z0-9]+)*</property>
   ```

   Le niveau d'historique `full` de la distribution convient aux mesures.
3. Le formulaire de démarrage de P2 lit la liste des clients à travers Kong, depuis le navigateur. La politique
   de sécurité du contenu (CSP) des webapps de Camunda n'autorise que leur propre origine : dans
   `server/apache-tomcat-9.0.58/webapps/camunda/WEB-INF/web.xml`, filtre `HttpHeaderSecurity`, ajouter le
   paramètre `contentSecurityPolicyValue` avec la politique par défaut de Camunda plus
   `connect-src 'self' http://localhost:8000`. En exploitation, Kong serait servi sous la même origine (proxy
   inverse) et ce réglage ne serait pas nécessaire. Sans lui, seule la liste des clients manque.
4. Lancer Camunda : `start.bat` ou `start.sh` à la racine de la distribution (port 8080).
5. Construire et déployer l'application de processus :

   ```sh
   cd camunda/oleasahel-processus
   ./mvnw clean package          # mvnw.cmd sous Windows ; télécharge Maven au premier lancement
   cp target/oleasahel-processus.war <camunda>/server/apache-tomcat-9.0.58/webapps/
   ```

   Le journal de Tomcat affiche le déploiement de `p1-apports`, `p2-commande` et `classer-echantillon`.
6. Créer les groupes, utilisateurs et autorisations : `sh camunda/setup-users.sh` (relançable sans effet de bord).

La configuration de la passerelle est dans `src/main/resources/oleasahel.properties` (adresse de Kong, clé de
Camunda, délai de relance de P2) ; les variables d'environnement `OLEA_PASSERELLE_URL`, `OLEA_PASSERELLE_CLE`
et `OLEA_DELAI_RELANCE` la remplacent sans reconstruire le WAR.

### 4. Démonstrations et mesures

```sh
sh demo.sh                                   # services des ESB (étape 2) puis de l'étape 3, à travers Kong
MULE_HOME=/chemin/vers/mule sh demo-camunda.sh   # P1 et P2 de bout en bout : incident d'abord, puis six scénarios
sh mesures.sh                                # à lancer juste après demo-camunda.sh
```

- `demo-camunda.sh` remet les deux ESB à neuf quand `MULE_HOME` est défini (sinon il demande de les relancer),
  puis joue : l'incident (ESB amont arrêté puis relancé), Salah (nouvel agriculteur bio, payé), un apport
  déclassé, un apport refusé, la commande de 500 L de l'importateur nordique, le certificat refusé puis un autre
  lot, la commande sans lot (minuteur puis message « lot disponible »). Chaque scénario vérifie les données
  des ESB à travers Kong. Modes : `scenarios` (sans l'incident), `incident` (seul).
  `PAUSE_INCIDENT=60` laisse une minute pour voir l'incident dans Cockpit.
- `demo.sh` crée ses propres données : le lancer après `demo-camunda.sh` et `mesures.sh`, pas avant.

### 5. À la main dans la Tasklist

- Tasklist : http://localhost:8080/camunda/app/tasklist/ ; Cockpit : http://localhost:8080/camunda/app/cockpit/
- Se connecter avec un compte du tableau ci-dessous. Le filtre « Tâches de mon département » montre les tâches
  des groupes de l'utilisateur. `agent.reception` démarre P1 (« Start process »), `charge.export` démarre P2.
- Le formulaire de démarrage de P2 lit la liste des clients à travers Kong (clé de test des formulaires,
  autorisée par CORS pour `http://localhost:8080`).

### 6. Rapport de l'étape 3

Le rapport est écrit en Typst (police Libertinus Serif). Depuis la racine du dépôt :

```sh
typst compile rapport/rapport-etape3.typ rapport/rapport-etape3.pdf
```

Les figures sont dans `rapport/figures/` ; `rapport/mesures-resultats.txt` et `rapport/demo-camunda-resultats.txt`
gardent les sorties des scripts dont viennent les chiffres du rapport.

## Comptes et clés de test

**ATTENTION : mots de passe et clés de TEST, pour la démo locale uniquement.** En exploitation, les comptes
viendraient de l'annuaire de l'entreprise (LDAP) et les clés de l'environnement, sans rien dans le dépôt.

| Utilisateur | Groupe | Rôle | Mot de passe (TEST) |
|---|---|---|---|
| `agent.reception` | approvisionnement | Agent de réception | `B6vWbQTM-Olea` |
| `resp.appro` | approvisionnement | Responsable approvisionnement | `8CZqOfMF-Olea` |
| `technicien.labo` | qualite | Technicien de laboratoire | `Y7lmwrHF-Olea` |
| `resp.qualite` | qualite | Responsable qualité | `0cmEKFUW-Olea` |
| `chef.production` | production | Chef de production | `JFUcCHwT-Olea` |
| `charge.export` | commercial | Chargé de clientèle export | `EVilnU2B-Olea` |
| `agent.logistique` | logistique | Agent logistique | `MIupew9J-Olea` |
| `declarant.douane` | logistique | Déclarant en douane | `Sw5OcSTA-Olea` |
| `comptable.fournisseurs` | finance | Comptable fournisseurs | `tsXOdFTF-Olea` |
| `comptable.clients` | finance | Comptable clients | `IKoeMW5u-Olea` |
| `admin.si` | camunda-admin | Administrateur du SI (Cockpit) | `dXtUVpwx-Olea` |

La distribution de Camunda contient aussi ses comptes d'exemple (`demo`, `john`, `mary`, `peter`) et l'exemple
de facture : à supprimer hors démo.

Clés Kong (consommateurs `camunda`, `importateur-nordique`, `formulaires-tasklist`) : dans `gateway/kong.yml`,
marquées « CLÉ DE TEST ». La clé de Camunda est aussi dans `oleasahel.properties` et la clé des formulaires
dans `forms/p2-commande.html`.

## Limites connues

- Bases H2 en mémoire : relancer un ESB efface ses données (MySQL prévu, scripts dans `db/`).
- Pas de broker de messages ni d'adaptateur SCADA : prévus pour l'étape 4 (voir `docs/strategie-esb.md`).
- L'export ArchiMate (`oleasahel-modele.xml`) n'est pas dans le dépôt.
