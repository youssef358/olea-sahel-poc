# Stratégie ESB

## Rôle des deux ESB

| | ESB amont | ESB aval |
|---|---|---|
| Départements | Approvisionnement, Qualité, Production | Commercial, Logistique, Finance |
| Services | Agriculteurs, Apports, Analyses, Lots | Clients, Commandes, Factures, Expéditions, Paiements |
| Base | agriculteur, apport, lot, bon_achat | client, commande, facture, expedition, paiement |
| Applications raccordées | PesagePro, LaboNote, SCADA | Odoo, GestExpé, Sage 100, portail douane |
| Processus (orchestrés par Camunda à l'étape 3) | P1 | P2 |

Le découpage suit la chaîne de valeur. Pendant la campagne (novembre à février), l'amont reçoit beaucoup d'apports : avec deux ESB, cette charge ne ralentit pas les commandes export.

Chaque ESB est le seul à accéder à sa base. L'aval ne garde pas de copie des lots : il les lit et les réserve par l'API de l'amont. Un paiement ne garde que des références (bon d'achat, agriculteur, facture, client), sans copie des données de l'amont (principe 1).

## Orchestration (étape 3)

Camunda 7 décide de l'ordre des tâches et des conditions ; les ESB parlent le format des applications. Chaîne des appels : Camunda → Kong (`/api/amont/*`, `/api/aval/*`) → ESB du domaine → sa base ou l'application conservée. Camunda n'appelle jamais un port d'ESB et ne lit aucune base (principe 3).

- Chaque tâche de service est asynchrone dans Camunda (`asyncBefore`) : l'utilisateur qui termine sa tâche n'attend pas l'appel suivant, et un échec ne fait pas perdre l'étape.
- Un appel qui répond hors 2xx lève une erreur. Camunda réessaie 3 fois à 10 s d'intervalle (`R3/PT10S`), puis ouvre un incident visible dans Cockpit. Une fois la cause réglée (ESB relancé), « Retry » reprend l'instance là où elle s'était arrêtée.
- Les réponses métier attendues ne sont pas des erreurs : un CIN inconnu (liste vide) mène à l'enregistrement de l'agriculteur, un lot introuvable mène à la planification d'une production, un certificat non conforme mène à la libération du lot.

## Flux

| Flux | Source et cible | Mode | Stratégie | Erreur |
|---|---|---|---|---|
| Apport PesagePro | PesagePro vers amont | synchrone | transformation vers le type Apport | 404 si agriculteur inconnu |
| Résultat d'analyse | LaboNote vers amont | synchrone | routage selon le statut (conforme, déclassé, refusé) | 409 si déjà analysé |
| Volumes triturés | SCADA vers amont | asynchrone (fichier) | adaptateur fichier, reporté à l'étape 4 | fichier mis de côté |
| Recherche de lot | aval vers amont | synchrone | retry : 3 essais, 1 s d'intervalle | 503 si l'amont ne répond pas |
| Réservation de lot | aval vers amont | synchrone | idempotente : rejouer la même réservation ne change rien | 409 si lot déjà pris |
| Commande sans lot | aval | synchrone | routage : statut EN_ATTENTE_PRODUCTION | |
| Facture | aval vers Sage 100 | asynchrone (fichier) | export CSV au format d'import Sage, Sage n'est pas modifié ; rejouable (200 et même facture) | le fichier attend l'import |
| Traçabilité | aval vers amont | synchrone | agrégation facture, commande, lot, apports, agriculteurs | 409 si commande sans lot |
| Pointages | Excel vers paie | asynchrone (CSV) | inchangé, hors PoC | |

### Flux ajoutés à l'étape 3

| Flux | Source et cible | Mode | Stratégie | Erreur |
|---|---|---|---|---|
| Identifier un agriculteur | Camunda (P1) vers amont | synchrone | recherche par CIN (`GET /agriculteurs?cin=`) ; liste vide = nouvel agriculteur | technique : nouvel essai puis incident |
| Bon d'achat | Camunda (P1) vers amont | synchrone | montant = poids × prix de la catégorie (`config.properties`) ; idempotent : un bon par apport (201 puis 200) | 409 si apport refusé ou pas encore analysé |
| Virement à l'agriculteur | Camunda (P1) vers aval, puis Sage 100 | synchrone, puis fichier | service Paiements ; insertion, statut et fichier CSV dans une même transaction ; idempotent sur (type, référence) | 409 si la référence est déjà payée à un autre tiers |
| Certificat d'analyse d'un lot | Camunda (P2) vers amont | synchrone | agrégation : acidité maximale des apports du lot comparée au seuil de la catégorie | 404 si lot inconnu |
| Libération d'un lot | Camunda (P2) vers amont | synchrone | `DELETE /lots/{id}/reservation`, idempotente | 409 si le lot est déjà expédié |
| Commande puis réservation | Camunda (P2) vers aval, puis amont | synchrone | la commande est enregistrée sans réservation, puis la réservation est demandée (et relancée) ; les lots exclus sont passés en paramètre | 503 si l'amont ne répond pas : nouvel essai puis incident |
| Liste de colisage | Camunda (P2) vers aval | synchrone | service Expéditions ; une expédition par commande (idempotent) | 409 si la commande n'est pas confirmée |
| Déclaration d'exportation | Camunda (P2) vers aval | synchrone | le numéro du portail de la douane passe l'expédition à DEDOUANEE et la commande à EXPEDIEE ; rejouable avec le même numéro | 409 si un autre numéro est déjà enregistré |
| Encaissement du client | Camunda (P2) vers aval, puis Sage 100 | synchrone, puis fichier | service Paiements ; contrôle de la facture et du client ; commande PAYEE ; écritures BQ 512000 / 411000 | 404 facture inconnue, 409 autre client |
| Lot disponible | P1 vers P2 (dans Camunda) | asynchrone (message) | P1 signale un nouveau lot ; les commandes en attente de la catégorie retentent leur réservation sans attendre le minuteur | sans commande en attente, le message est ignoré |

Les fichiers Sage (`$MULE_HOME/sage-import/`) suivent le format d'import des écritures (CSV séparé par des points-virgules) : journal, date, pièce, compte général, compte tiers, libellé, débit, crédit. Un virement à un agriculteur donne deux écritures (achat 601000 / 401000, banque 401000 / 512000) ; un encaissement en donne une (banque 512000 / 411000).

## Vocabulaire commun

Les types partagés (`oleasahel-types.raml`) fixent un seul nom par notion :

| Termes utilisés aujourd'hui | Terme commun |
|---|---|
| apport, livraison, réception, arrivage | Apport |
| fournisseur, producteur, agriculteur | Agriculteur |
| n° de lot, cuve | Lot |
| importateur, client | Client |
| bon de réception, bon de paiement | Bon d'achat |
| colisage, envoi | Expédition |
| virement, règlement, encaissement | Paiement |

## Synchrone et asynchrone

Synchrone pour tout ce qui attend une réponse immédiate : apport, analyse, réservation, commande, certificat, expédition, traçabilité.

Asynchrone, en place à l'étape 3 :
- les tâches de service de Camunda (job executor, nouvel essai automatique) ;
- les fichiers d'import de Sage (factures et paiements) ;
- le message « lot disponible » de P1 vers P2, dans le moteur de Camunda.

Reporté à l'étape 4 :
- événements `ApportAnalyse` et `LotReserve` publiés sur un broker (publish/subscribe), qui remplaceraient le message interne à Camunda ;
- adaptateur fichier pour le SCADA (volumes triturés) ;
- notifications aux agriculteurs (aujourd'hui, la tâche « informer l'agriculteur » est faite par une personne) ;
- bases MySQL à la place de H2 en mémoire.

## Passerelle API

| Route | Cible | Politique |
|---|---|---|
| `/api/amont/*` | ESB amont (8091) | clé API ; groupe `interne` seulement |
| `/api/aval/*` | ESB aval (8092) | clé API ; groupes `interne`, `importateurs`, `formulaires` ; 10 appels par minute pour l'importateur ; CORS pour les formulaires de la Tasklist |

Passerelle : Kong 3.9 (open source), configuration déclarative `gateway/kong.yml`, sans base de données.

| Consommateur | Groupe | Usage |
|---|---|---|
| `camunda` | interne | tâches de service de P1 et P2 |
| `importateur-nordique` | importateurs | exemple d'importateur qui lit l'aval |
| `formulaires-tasklist` | formulaires | liste des clients dans le formulaire de démarrage de P2 |

Kong refuse un appel sans clé (401) ou d'un groupe non autorisé (403), répond 429 au-delà de la limite et 502 si l'ESB est arrêté. Le plugin `file-log` écrit chaque appel (consommateur, route, statut, latences) sur la sortie standard : `docker logs oleasahel-kong` est le journal des appels, preuve d'audit pour l'ISO 22000.
