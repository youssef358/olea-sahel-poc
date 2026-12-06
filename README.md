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

Les étapes 1 à 4 ci-dessous suffisent pour rejouer toute la démonstration sur un autre poste. On lance dans
l'ordre : Kong, les ESB, Camunda, puis les scripts. Les commandes `sh ...` se tapent dans Git Bash, depuis la
racine du dépôt.

### Avant de commencer

| Outil | Sert à | Où le trouver |
|---|---|---|
| JDK 17 | Camunda et Mule | `JAVA_HOME` doit pointer dessus |
| Docker Desktop | Kong | à lancer avant l'étape 1 |
| Anypoint Studio 7, avec le runtime Mule 4.13 EE | les deux ESB | celui de l'étape 2 ; il fournit aussi Maven |
| Camunda 7.18, distribution Tomcat | le moteur de processus | [camunda-bpm-tomcat-7.18.0.zip](https://downloads.camunda.cloud/release/camunda-bpm/tomcat/7.18/camunda-bpm-tomcat-7.18.0.zip) |
| Git Bash, `curl`, `jq` | les scripts de démo | `jq` n'est pas fourni avec Git Bash : `winget install jqlang.jq`, puis rouvrir Git Bash |

Les ports 8000 et 8001 (Kong), 8080 (Camunda), 8091 et 8092 (ESB) doivent être libres.
Versions utilisées pour le PoC : Camunda 7.18 (Tomcat 9.0.58), Mule 4.13 EE, Kong 3.9.5.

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

Les ESB tournent dans un runtime Mule autonome : celui fourni avec Anypoint Studio. Le script de démonstration
s'en sert pour remettre les données à neuf et pour simuler la panne de l'ESB amont.

1. Copier le runtime hors de Studio, par exemple dans `C:\mule` : c'est le dossier
   `C:\AnypointStudio\plugins\org.mule.tooling.server.4.13.ee_*\mule`. Puis, dans Git Bash :
   `export MULE_HOME=/c/mule` (à refaire dans chaque nouveau Git Bash).
2. Dans `$MULE_HOME/conf/wrapper.conf`, remplacer `-XX:MaxMetaspaceSize=256m` par `-XX:MaxMetaspaceSize=1024m`.
   Sans cela, Mule manque de mémoire au troisième redéploiement, et le script de démonstration en fait trois.
3. Construire les deux ESB avec le Maven de Studio et les déposer dans le runtime :

   ```sh
   MVN=$(ls -d /c/AnypointStudio/plugins/org.mule.tooling.maven.dist_*/apache-maven-*/bin/mvn | head -1)
   (cd esb-amont && "$MVN" clean package -DskipTests)
   (cd esb-aval  && "$MVN" clean package -DskipTests)
   cp esb-amont/target/esb-amont-1.0.0-SNAPSHOT-mule-application.jar $MULE_HOME/apps/esb-amont.jar
   cp esb-aval/target/esb-aval-1.0.0-SNAPSHOT-mule-application.jar   $MULE_HOME/apps/esb-aval.jar
   ```

4. Lancer Mule depuis son propre dossier, dans un terminal qu'on laisse ouvert : `cd C:\mule ; .\bin\mule.bat`
   dans PowerShell (`cd $MULE_HOME && bin/mule` sous Linux ou macOS). Les ESB sont prêts quand
   http://localhost:8091/console/ et http://localhost:8092/console/ s'ouvrent.

On peut aussi lancer les deux projets dans Anypoint Studio, comme à l'étape 2 : sans `MULE_HOME`, le script de
démonstration demande alors de relancer les ESB à la main.

- Les `pom.xml` déclarent le dépôt public de MuleSoft : une dépendance du module APIkit n'est pas sur le dépôt
  privé sans identifiants.
- Mule retire le `.jar` de `apps/` une fois l'application déployée et crée `esb-amont-anchor.txt`. Supprimer ce
  fichier arrête l'application ; redéposer le `.jar` la redéploie, bases H2 remises à neuf.
- Chaque redéploiement garde un peu de mémoire : après quelques démonstrations complètes, redémarrer Mule.
  En cas de manque de mémoire, la JVM écrit un vidage `.hprof` dans le dossier d'où Mule a été lancé.
- Les bases sont en H2 (en mémoire) et se remplissent au démarrage. Pour MySQL, exécuter les scripts de
  `src/main/resources/db/` de chaque ESB, puis modifier `config.properties`.
- L'ESB aval écrit les fichiers d'import de Sage 100 dans `$MULE_HOME/sage-import/`
  (`facture-<id>.csv`, `paiement-<id>.csv`).
- Consoles des API : http://localhost:8091/console/ et http://localhost:8092/console/

### 3. Camunda 7

1. Décompresser `camunda-bpm-tomcat-7.18.0.zip` (lien plus haut). Appelons `<camunda>` le dossier obtenu.
2. Dans `<camunda>/server/apache-tomcat-9.0.58/conf/bpm-platform.xml`, ajouter dans `<properties>` du moteur :

   ```xml
   <!-- identifiants des utilisateurs avec un point : agent.reception -->
   <property name="userResourceWhitelistPattern">[a-zA-Z0-9]+([.][a-zA-Z0-9]+)*</property>
   ```

   Le niveau d'historique `full` de la distribution convient aux mesures.
3. Dans `<camunda>/server/apache-tomcat-9.0.58/webapps/camunda/WEB-INF/web.xml`, dans le `<filter>` nommé
   `HttpHeaderSecurity`, ajouter ce paramètre (sur une seule ligne, tel quel) :

   ```xml
   <init-param>
     <param-name>contentSecurityPolicyValue</param-name>
     <param-value>base-uri 'self';script-src $NONCE 'strict-dynamic' 'unsafe-eval' https: 'self' 'unsafe-inline';style-src 'unsafe-inline' 'self';default-src 'self';connect-src 'self' http://localhost:8000;img-src 'self' data:;block-all-mixed-content;form-action 'self';frame-ancestors 'none';object-src 'none';sandbox allow-forms allow-scripts allow-same-origin allow-popups allow-downloads</param-value>
   </init-param>
   ```

   C'est la politique de sécurité par défaut de Camunda, plus `http://localhost:8000` : le formulaire de démarrage
   de P2 lit la liste des clients à travers Kong, depuis le navigateur. Sans ce réglage, seule cette liste
   manque. En exploitation, Kong serait servi sous la même adresse que Camunda et ce réglage serait inutile.
4. Lancer Camunda : `start-camunda.bat` (Windows) ou `start-camunda.sh`, à la racine de `<camunda>`. Il répond
   sur http://localhost:8080 au bout d'une minute environ.
5. Construire et déployer l'application de processus :

   ```sh
   cd camunda/oleasahel-processus
   ./mvnw clean package          # télécharge Maven au premier lancement ; lance aussi les tests
   cp target/oleasahel-processus.war <camunda>/server/apache-tomcat-9.0.58/webapps/
   cd ../..
   ```

   Le journal de Tomcat affiche le déploiement de `p1-apports`, `p2-commande` et `classer-echantillon`.
6. Créer les groupes, utilisateurs et autorisations : `sh camunda/setup-users.sh` (relançable sans effet de bord).

La configuration de la passerelle est dans `src/main/resources/oleasahel.properties` (adresse de Kong, clé de
Camunda, délai de relance de P2) ; les variables d'environnement `OLEA_PASSERELLE_URL`, `OLEA_PASSERELLE_CLE`
et `OLEA_DELAI_RELANCE` la remplacent sans reconstruire le WAR.

### 4. Démonstrations et mesures

```sh
sh demo-camunda.sh     # P1 et P2 de bout en bout (MULE_HOME défini, étape 2) : incident d'abord, puis six scénarios
sh mesures.sh          # juste après : durées des dossiers, traçabilité, coût de Kong, incident
sh demo.sh             # services des ESB, à travers Kong : en dernier, car il crée ses propres données
```

**Résultat attendu.** Chaque contrôle affiche `OK` et le script finit par « Démonstration terminée ». Une
erreur arrête le script avec `ÉCHEC :` et la cause. La sortie d'une exécution réussie est dans
`rapport/demo-camunda-resultats.txt`, pour comparer. Le scénario 6 attend volontairement une minute (le minuteur
de relance de P2).

- `demo-camunda.sh` remet les deux ESB à neuf quand `MULE_HOME` est défini (sinon il demande de les relancer),
  puis joue : l'incident (ESB amont arrêté puis relancé), Salah (nouvel agriculteur bio, payé), un apport
  déclassé, un apport refusé, la commande de 500 L de l'importateur nordique, le certificat refusé puis un autre
  lot, la commande sans lot (minuteur puis message « lot disponible »). Chaque scénario vérifie les données
  des ESB à travers Kong. Modes : `scenarios` (sans l'incident), `incident` (seul).
  `PAUSE_INCIDENT=60` laisse une minute pour voir l'incident dans Cockpit.
- `demo.sh` crée ses propres données : le lancer après `demo-camunda.sh` et `mesures.sh`, pas avant.

### 5. À la main dans la Tasklist

Pour une présentation, on peut jouer l'histoire du rapport à la main, en changeant d'utilisateur à chaque tâche
(mots de passe dans « Comptes et clés de test », plus bas).

- Tasklist : http://localhost:8080/camunda/app/tasklist/ ; Cockpit : http://localhost:8080/camunda/app/cockpit/
- Partir de données neuves : redéposer les deux `.jar` dans `$MULE_HOME/apps` (étape 2, point 3), sinon Salah
  est déjà connu et la tâche « Enregistrer le nouvel agriculteur » n'apparaît pas.
- Chaque utilisateur ouvre le filtre « Tâches de mon département », clique sur la tâche, puis « Claim » (la
  prendre), remplit le formulaire et clique « Complete ». La tâche suivante arrive en moins d'une seconde.

**P1 : Salah apporte ses olives.**

| Qui se connecte | Tâche | Ce qu'on saisit |
|---|---|---|
| `agent.reception` | « Start process », puis « P1 - Réception et paiement des apports d'olives » | CIN `07345612` |
| `agent.reception` | Enregistrer le nouvel agriculteur | Salah Mabrouk, région Sfax, téléphone +216 98 456 789, case bio cochée |
| `agent.reception` | Peser l'apport | bon de pesée `L-2001`, poids net `2000` |
| `technicien.labo` | Prélever et analyser un échantillon | acidité `0.35`, sans défaut visible : la table de décision répond CONFORME |
| `chef.production` | Affecter l'apport à un lot | cuve `Cuve inox n° 3` (le lot LOT-2026-001 est proposé) |
| `comptable.fournisseurs` | Valider le bon d'achat | cocher « Bon d'achat vérifié » : 4 800 TND, virement et fichier pour Sage |

Pour montrer un refus, refaire P1 avec le CIN `04598761` (Fatma Trabelsi), bon `L-2003`, `2200` kg, acidité
`1.2` et défauts visibles cochés : la table répond REFUSE et l'agent de réception reçoit le motif à communiquer.

**P2 : l'importateur commande 500 L d'huile bio.**

| Qui se connecte | Tâche | Ce qu'on saisit |
|---|---|---|
| `charge.export` | « Start process », puis « P2 - Traitement d'une commande export » | client Nordisk Olivhandel AB, extra vierge bio, `500` L |
| `resp.qualite` | Signer le certificat d'analyse | décision « Signer le certificat » (acidité maximale 0,4 %, limite 0,8 %) |
| `agent.logistique` | Conditionner et préparer l'expédition | `Bidons inox 20 L`, `25` colis, `520` kg |
| `declarant.douane` | Accomplir les formalités douanières | déclaration `EX1-2026-004512` |
| `comptable.clients` | Encaisser le paiement | avis `AVIS-2026-0778`, montant `6000` |

Ensuite, `admin.si` ouvre Cockpit : les deux dossiers sont terminés, avec leur historique et la décision de la
table. Pour montrer la panne, lancer `PAUSE_INCIDENT=60 sh demo-camunda.sh incident` : pendant une minute,
Cockpit montre le dossier arrêté et son incident.

Le formulaire de démarrage de P2 lit la liste des clients à travers Kong (clé de test des formulaires, autorisée
par CORS pour `http://localhost:8080`).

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

- Bases H2 en mémoire : relancer un ESB efface ses données (MySQL prévu, scripts dans `src/main/resources/db/` de chaque ESB).
- Pas de broker de messages ni d'adaptateur SCADA : prévus pour l'étape 4 (voir `docs/strategie-esb.md`).
- L'export ArchiMate (`oleasahel-modele.xml`) n'est pas dans le dépôt.
