# Démonstration de l'étape 3, pas à pas

Ce document dit comment rejouer la démonstration d'Oléa Sahel : P1 (réception et paiement des apports d'olives)
et P2 (traitement d'une commande export) dans Camunda, derrière la passerelle Kong et les deux ESB.

Deux façons de la jouer :

- **automatique** (partie 2) : un script joue les sept scénarios et vérifie chaque résultat. Environ 5 minutes ;
- **à la main** (partie 3), pour une présentation : on se connecte à la Tasklist sous le nom de chaque
  employé et on remplit ses formulaires. Environ 20 minutes.

Les commandes `sh ...` et `curl ...` se tapent dans Git Bash, depuis la racine du dépôt. Les mots de passe des
utilisateurs sont dans le README, partie « Comptes et clés de test ».

## 0. Une fois, avant la démo

Installer tout, comme le décrit le [README](README.md), partie « Installer et lancer », étapes 1 à 3 :
Kong, les deux ESB dans un runtime Mule, Camunda avec ses deux réglages, l'application de processus et les
utilisateurs. Puis jouer une fois la démonstration automatique (partie 2) : si elle finit sans `ÉCHEC`, tout est
prêt.

## 1. Le jour de la démo : lancer et vérifier (5 minutes)

1. Lancer Docker Desktop, puis Kong : `cd gateway && docker compose up -d && cd ..`
2. Lancer Mule depuis son dossier, dans une fenêtre qu'on laisse ouverte : `cd C:\mule ; .\bin\mule.bat`
   (PowerShell).
3. Lancer Camunda : `start-camunda.bat` à la racine du dossier de Camunda.
4. Dans Git Bash, définir `MULE_HOME`, puis vérifier que tout répond :

   ```sh
   export MULE_HOME=/c/mule
   curl -s -o /dev/null -w "Kong      %{http_code} (attendu 401)\n" http://localhost:8000/api/amont/lots
   curl -s -o /dev/null -w "ESB amont %{http_code} (attendu 200)\n" http://localhost:8091/console/
   curl -s -o /dev/null -w "ESB aval  %{http_code} (attendu 200)\n" http://localhost:8092/console/
   curl -s -o /dev/null -w "Camunda   %{http_code} (attendu 200)\n" http://localhost:8080/engine-rest/engine
   ```

5. Pour la démo à la main, partir de données neuves (sinon Salah est déjà connu des ESB) : redéposer les deux
   ESB, puis attendre environ 30 secondes que les consoles des ESB répondent de nouveau.

   ```sh
   cp esb-amont/target/esb-amont-1.0.0-SNAPSHOT-mule-application.jar $MULE_HOME/apps/esb-amont.jar
   cp esb-aval/target/esb-aval-1.0.0-SNAPSHOT-mule-application.jar   $MULE_HOME/apps/esb-aval.jar
   ```

6. Ouvrir la Tasklist (http://localhost:8080/camunda/app/tasklist/) dans une fenêtre normale, et Cockpit
   (http://localhost:8080/camunda/app/cockpit/) dans une fenêtre de navigation privée, connecté en `admin.si` :
   les deux sessions restent ouvertes en même temps.

## 2. Démonstration automatique

```sh
sh demo.sh             # services des ESB et contrôles de Kong (401, 403, 429), sur des données neuves
sh demo-camunda.sh     # l'incident (scénario 7), puis les six scénarios de P1 et P2
sh mesures.sh          # juste après : durées des dossiers, traçabilité, coût de Kong, incident
```

L'ordre compte. `demo.sh` a besoin des données neuves que les ESB chargent au démarrage de Mule (ou après le
point 5 de la partie 1) : lancé après `demo-camunda.sh`, il ne trouve plus de lot libre et sa commande export
reste « EN_ATTENTE_PRODUCTION ». `demo-camunda.sh`, lui, remet d'abord les deux ESB à neuf (grâce à `MULE_HOME`). Chaque contrôle affiche `OK`, et le
script finit par « Démonstration terminée ». Une erreur l'arrête avec `ÉCHEC :` et la cause (voir la partie 4).
Le scénario 6 attend volontairement une minute : c'est le minuteur de relance de P2. Pour comparer, la sortie
d'une exécution réussie est dans `rapport/demo-camunda-resultats.txt`.

| N° | Scénario | Ce que le script vérifie |
|---|---|---|
| 7 | ESB amont arrêté pendant P1 | trois essais, incident dans Cockpit, ESB relancé, dossier repris sans perte |
| 1 | Salah, nouvel agriculteur bio, apport conforme | fiche créée, lot LOT-2026-001, 4 800 TND, virement et fichier pour Sage |
| 2 | Hedi Karray, agriculteur connu, apport déclassé | pas de nouvelle fiche, lot d'huile lampante, 1 710 TND |
| 3 | Fatma Trabelsi, apport refusé | motif donné par la table de décision, apport sans lot |
| 4 | Commande de 500 L de bio | lot réservé, expédition dédouanée, facture de 6 000 EUR, commande payée |
| 5 | Commande de 1 000 L, certificat refusé | premier lot rendu au stock, un autre lot réservé, commande payée |
| 6 | Commande de 400 L de bio, sans lot | attente, minuteur, puis commande réveillée par un apport de P1 |

## 3. Démonstration à la main

Dans la Tasklist, chaque utilisateur se connecte, ouvre le filtre « Tâches de mon département », clique sur la
tâche, puis sur « Claim » (la prendre), remplit le formulaire et clique sur « Complete ». La tâche suivante
arrive chez le département suivant en moins d'une seconde. Pour changer d'utilisateur : menu en haut à droite,
« Log out ». Les libellés de Camunda sont en anglais ; les formulaires d'Oléa Sahel sont en français.

### Scène 1 : Salah apporte ses olives (P1)

| Qui se connecte | Tâche | Ce qu'on saisit | Ce qu'on montre |
|---|---|---|---|
| `agent.reception` | « Start process », puis « P1 - Réception et paiement des apports d'olives » | Numéro de CIN : `07345612` | P1 démarre ; l'ESB amont ne connaît pas ce CIN |
| `agent.reception` | Enregistrer le nouvel agriculteur | Nom : `Salah Mabrouk`, région : Sfax, téléphone : `+216 98 456 789`, cocher « Exploitation certifiée biologique » | la fiche est saisie une seule fois dans sa vie |
| `agent.reception` | Peser l'apport | bon de pesée : `L-2001`, poids net : `2000` | la pesée part à l'ESB au format du logiciel de pesage |
| `technicien.labo` | Prélever et analyser un échantillon | acidité : `0.35`, « Défauts visibles » non coché | la table de décision classe l'apport CONFORME ; deux tâches partent en même temps |
| `chef.production` | Affecter l'apport à un lot | cuve : `Cuve inox n° 3` | le lot bio LOT-2026-001 est proposé par l'ESB |
| `comptable.fournisseurs` | Valider le bon d'achat | cocher « Bon d'achat vérifié, virement autorisé » | le montant est déjà calculé : 2 000 kg × 2,4 = 4 800 TND |

Le virement est enregistré et le fichier pour Sage est déposé dans `$MULE_HOME/sage-import/`
(`paiement-PAI-....csv`) : on peut l'ouvrir pour montrer les écritures.

### Scène 2 (facultative) : un apport refusé

Refaire P1 avec `agent.reception` : CIN `04598761` (Fatma Trabelsi, déjà connue : pas de fiche à saisir), bon
`L-2003`, poids `2200`. Puis `technicien.labo` : acidité `1.2`, cocher « Défauts visibles ». La table de
décision répond REFUSE : `agent.reception` reçoit la tâche « Refuser l'apport et informer l'agriculteur », avec
le motif à communiquer, et coche « L'agriculteur a reçu l'avis de refus ».

### Scène 3 : l'importateur commande 500 L d'huile bio (P2)

| Qui se connecte | Tâche | Ce qu'on saisit | Ce qu'on montre |
|---|---|---|---|
| `charge.export` | « Start process », puis « P2 - Traitement d'une commande export » | client : Nordisk Olivhandel AB, catégorie : Extra vierge biologique, quantité : `500` | la liste des clients vient de l'ESB aval, à travers Kong : rien n'est ressaisi |
| `resp.qualite` | Signer le certificat d'analyse | décision : « Signer le certificat : le lot est conforme » | l'ESB a réservé le lot de Salah et calculé le certificat (0,4 % pour une limite de 0,8 %) |
| `agent.logistique` | Conditionner et préparer l'expédition | « Bidons inox 20 L », `25` colis, `520` kg | le numéro de lot suit la liste de colisage |
| `declarant.douane` | Accomplir les formalités douanières | déclaration : `EX1-2026-004512` | |
| `comptable.clients` | Encaisser le paiement | avis : `AVIS-2026-0778`, montant reçu : `6000` | **noter le numéro de facture** affiché en haut du formulaire (`FAC-...`) pour la scène 4 |

### Scène 4 : un an après, l'audit

Un auditeur demande d'où vient l'huile de la facture. Un seul appel, à travers Kong, avec la clé de Camunda,
remonte de la facture aux agriculteurs (remplacer `FAC-XXXXXX` par le numéro noté) :

```sh
CLE=$(sed -n 's/^passerelle.cle=//p' camunda/oleasahel-processus/src/main/resources/oleasahel.properties | tr -d '\r')
curl -s -H "apikey: $CLE" http://localhost:8000/api/aval/factures/FAC-XXXXXX/tracabilite | jq
```

La réponse cite la commande, le lot LOT-2026-001, ses apports et les trois agriculteurs, dont Salah Mabrouk.

### Scène 5 : Kong, la porte unique

Un appel sans clé est refusé avant d'atteindre l'ESB :

```sh
curl -s -o /dev/null -w "%{http_code}\n" http://localhost:8000/api/amont/lots     # 401
```

Le journal de Kong garde chaque appel : heure, qui appelle, demande, réponse.

```sh
docker logs oleasahel-kong 2>/dev/null | grep '^{' | tail -15 \
  | jq -r '[(.started_at / 1000 | floor | strflocaltime("%H:%M:%S")), (.consumer.username // "-"), .request.method, .request.uri, .response.status] | @tsv'
```

### Scène 6 : une panne ne fait rien perdre

```sh
PAUSE_INCIDENT=60 sh demo-camunda.sh incident
```

Le script arrête l'ESB amont, puis démarre P1. Après trois essais en 30 secondes environ, Camunda ouvre un
incident. Pendant la minute de pause, dans Cockpit : « Processes », puis « P1 - Réception et paiement des
apports d'olives » ; le dossier est arrêté sur « Identifier l'agriculteur » (rond rouge), et l'onglet
« Incidents » donne la cause (Kong a répondu 502). Ensuite, le script relance l'ESB et demande un nouvel essai :
le dossier reprend là où il s'était arrêté et va jusqu'au paiement.

Dans Cockpit, « Decisions », puis « Classer l'échantillon », montre aussi chaque passage de la table de décision,
avec l'acidité saisie et le statut rendu.

## 4. Si quelque chose ne marche pas

| Ce qu'on voit | Cause probable | Que faire |
|---|---|---|
| `jq: command not found` | `jq` n'est pas installé | `winget install jqlang.jq`, puis rouvrir Git Bash |
| `ÉCHEC : Kong ne répond pas` | Docker Desktop ou Kong arrêté | lancer Docker Desktop, puis `cd gateway && docker compose up -d` |
| `ÉCHEC : le WAR oleasahel-processus n'est pas déployé` | le WAR n'est pas dans Camunda | recopier `oleasahel-processus.war` dans `webapps/` (README, étape 3) |
| `ÉCHEC : lancer d'abord camunda/setup-users.sh` | utilisateurs absents | `sh camunda/setup-users.sh` |
| `setup-users.sh` affiche `ERREUR HTTP` à la création des utilisateurs | Camunda refuse le point de `agent.reception` | ajouter le réglage `userResourceWhitelistPattern` (README, étape 3, point 2), relancer Camunda |
| `ÉCHEC : les ESB ne sont pas à neuf` | `MULE_HOME` non défini, ou données déjà utilisées | `export MULE_HOME=/c/mule`, puis relancer le script |
| `ÉCHEC : esb-amont n'est pas redéployé` | Mule manque de mémoire | vérifier `MaxMetaspaceSize=1024m` (README, étape 2), puis redémarrer Mule |
| La liste des clients reste sur « Chargement... » au démarrage de P2 | réglage de sécurité de Camunda absent, ou Kong arrêté | ajouter le paramètre `contentSecurityPolicyValue` (README, étape 3, point 3), relancer Camunda |
| `demo.sh` affiche « Statut de la commande : EN_ATTENTE_PRODUCTION (attendu PAYEE) » | données déjà utilisées par une autre démonstration | remettre les ESB à neuf (partie 1, point 5), puis relancer `demo.sh` |
| Une tâche n'apparaît pas dans la Tasklist | mauvais utilisateur, ou filtre non choisi | vérifier le tableau de la scène ; ouvrir le filtre « Tâches de mon département » |
| Un port est déjà pris | un autre Tomcat ou Mule tourne | fermer l'autre programme (ports 8000, 8080, 8091, 8092) |

## 5. Après la démo

- Mule : `Ctrl+C` dans sa fenêtre.
- Camunda : `shutdown-camunda.bat` à la racine de son dossier.
- Kong : `cd gateway && docker compose down && cd ..`
