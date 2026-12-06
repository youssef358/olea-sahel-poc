# Stratégie ESB

## Rôle des deux ESB

| | ESB amont | ESB aval |
|---|---|---|
| Départements | Approvisionnement, Qualité, Production | Commercial, Logistique, Finance |
| Services | Agriculteurs, Apports, Analyses, Lots | Clients, Commandes, Factures |
| Base | agriculteur, apport, lot | client, commande, facture |
| Applications raccordées | PesagePro, LaboNote, SCADA | Odoo, GestExpé, Sage 100, portail douane |
| Processus | P1 | P2 |

Le découpage suit la chaîne de valeur. Pendant la campagne (novembre à février), l'amont reçoit beaucoup d'apports : avec deux ESB, cette charge ne ralentit pas les commandes export.

Chaque ESB est le seul à accéder à sa base. L'aval ne garde pas de copie des lots : il les lit et les réserve par l'API de l'amont.

## Flux

| Flux | Source et cible | Mode | Stratégie | Erreur |
|---|---|---|---|---|
| Apport PesagePro | PesagePro vers amont | synchrone | transformation vers le type Apport | 404 si agriculteur inconnu |
| Résultat d'analyse | LaboNote vers amont | synchrone | routage selon le statut (conforme, déclassé, refusé) | 409 si déjà analysé |
| Volumes triturés | SCADA vers amont | asynchrone (fichier) | adaptateur fichier, prévu à l'étape 3 | fichier mis de côté |
| Recherche de lot | aval vers amont | synchrone | retry : 3 essais, 1 s d'intervalle | 503 si l'amont ne répond pas |
| Réservation de lot | aval vers amont | synchrone | idempotente : rejouer la même réservation ne change rien | 409 si lot déjà pris |
| Commande sans lot | aval | synchrone | routage : statut EN_ATTENTE_PRODUCTION | |
| Facture | aval vers Sage 100 | asynchrone (fichier) | export CSV au format d'import Sage, Sage n'est pas modifié | le fichier attend l'import |
| Traçabilité | aval vers amont | synchrone | agrégation facture, commande, lot, apports, agriculteurs | 409 si commande sans lot |
| Pointages | Excel vers paie | asynchrone (CSV) | inchangé, hors PoC | |

## Vocabulaire commun

Les types partagés (`oleasahel-types.raml`) fixent un seul nom par notion :

| Termes utilisés aujourd'hui | Terme commun |
|---|---|
| apport, livraison, réception, arrivage | Apport |
| fournisseur, producteur, agriculteur | Agriculteur |
| n° de lot, cuve | Lot |
| importateur, client | Client |

## Synchrone et asynchrone

Synchrone pour tout ce qui attend une réponse immédiate : apport, analyse, réservation, commande, traçabilité.

Asynchrone à l'étape 3 :
- événements `ApportAnalyse` et `LotReserve` publiés sur un broker (publish/subscribe) ;
- fichiers pour Sage et pour le SCADA ;
- notifications aux agriculteurs.

## Passerelle API

| Route | Cible | Politique |
|---|---|---|
| `/api/amont/*` | ESB amont (8091) | clé API interne |
| `/api/aval/*` | ESB aval (8092) | clé API et limite de débit pour les importateurs |

Passerelle retenue : Kong (open source).
