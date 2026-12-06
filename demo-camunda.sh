#!/bin/sh
# Étape 3 (L12) : démonstration de bout en bout des processus P1 et P2, pilotée par l'API REST de Camunda.
#
# Chaque tâche utilisateur est prise puis terminée au nom d'un utilisateur de son département, comme dans
# la Tasklist ; les tâches de service partent seules : Camunda -> Kong -> ESB amont ou aval.
# Après chaque scénario, le script relit les données des ESB à travers Kong pour vérifier le résultat.
#
# Prérequis (voir le README) : Kong lancé (gateway/), ESB amont et aval lancés à neuf (données de test),
# Camunda lancé avec le WAR oleasahel-processus, camunda/setup-users.sh passé ; outils curl et jq.
#
# Usage : sh demo-camunda.sh             l'incident (scénario 7) d'abord, puis les six scénarios
#         sh demo-camunda.sh scenarios   les six scénarios seulement
#         sh demo-camunda.sh incident    seulement l'incident (ESB amont arrêté puis relancé)
#
# Variables facultatives :
#   CAMUNDA     adresse de Camunda (http://localhost:8080)
#   PASSERELLE  adresse de Kong (http://localhost:8000/api)
#   MULE_HOME   runtime Mule local. Si elle est définie, le script remet les ESB à neuf au début, puis arrête
#               et relance l'ESB amont pour l'incident. Sinon, il vous demande de le faire.
#   PAUSE_INCIDENT  secondes d'attente pendant l'incident, le temps de le montrer dans Cockpit (0 par défaut)

DIR=$(cd "$(dirname "$0")" && pwd)
R=${CAMUNDA:-http://localhost:8080}/engine-rest
G=${PASSERELLE:-http://localhost:8000/api}
# Clé de TEST de Camunda auprès de Kong (la même que celle du WAR) : le script lit les ESB comme Camunda
CLE=${CLE_API:-$(sed -n 's/^passerelle.cle=//p' "$DIR/camunda/oleasahel-processus/src/main/resources/oleasahel.properties" | tr -d '\r')}
J='Content-Type: application/json'
MODE=${1:-tout}
TMP=${TMPDIR:-/tmp}/demo-camunda.$$

titre() { printf '\n==== %s ====\n' "$1"; }
info() { printf '  %s\n' "$1"; }
echec() { printf '\nÉCHEC : %s\n' "$1" >&2; rm -f "$TMP"; exit 1; }
verifier() { # $1 description, $2 valeur obtenue, $3 valeur attendue
  if [ "$2" = "$3" ]; then printf '  OK   %s : %s\n' "$1" "$2"; else echec "$1 : « $2 » au lieu de « $3 »"; fi
}

# Lecture d'une ressource des ESB à travers Kong
kong() { curl -s -H "apikey: $CLE" "$G$1"; }
# Valeur d'une variable de processus (historique : marche aussi pour une instance terminée)
# (les nombres sont arrondis au millième et écrits sans « .0 » : 4800.0 devient 4800)
var() { curl -s "$R/history/variable-instance?processInstanceId=$1&variableName=$2"   | jq -r '.[0].value | if type == "number" then (. * 1000 | round) / 1000 else . end'; }
# Variable JSON typée pour l'API REST : chaine, nombre (Double), entier (Long), booleen
s() { printf '"%s":{"value":"%s","type":"String"}' "$1" "$2"; }
d() { printf '"%s":{"value":%s,"type":"Double"}' "$1" "$2"; }
l() { printf '"%s":{"value":%s,"type":"Long"}' "$1" "$2"; }
b() { printf '"%s":{"value":%s,"type":"Boolean"}' "$1" "$2"; }

# Démarre un processus. $1 clé, $2 variables (sans accolades), $3 clé métier. Affiche l'identifiant d'instance.
demarrer() {
  printf '{"businessKey":"%s","variables":{%s}}' "$3" "$2" \
    | curl -s -X POST -H "$J" "$R/process-definition/key/$1/start" --data-binary @- | jq -r '.id // empty'
}

# Incident ouvert sur une instance (message), vide sinon
incident() { curl -s "$R/incident?processInstanceId=$1" | jq -r '.[0].incidentMessage // empty'; }

# Attend une tâche utilisateur et affiche son identifiant. $1 instance, $2 clé de la tâche, $3 délai max en secondes
attendre_tache() {
  i=0
  while [ $i -lt "${3:-60}" ]; do
    t=$(curl -s "$R/task?processInstanceId=$1&taskDefinitionKey=$2" | jq -r '.[0].id // empty')
    [ -n "$t" ] && { echo "$t"; return 0; }
    inc=$(incident "$1"); [ -n "$inc" ] && echec "incident sur l'instance $1 : $inc"
    sleep 1; i=$((i + 1))
  done
  echec "la tâche $2 n'est pas apparue (instance $1)"
}

# Prend la tâche au nom de l'utilisateur puis la termine avec les valeurs du formulaire.
# $1 instance, $2 clé de la tâche, $3 utilisateur, $4 variables (sans accolades), $5 délai max
terminer() {
  t=$(attendre_tache "$1" "$2" "${5:-60}") || exit 1
  nom=$(curl -s "$R/task/$t" | jq -r .name)
  curl -s -o /dev/null -X POST -H "$J" "$R/task/$t/claim" --data-binary "{\"userId\":\"$3\"}"
  code=$(printf '{"variables":{%s}}' "$4" | curl -s -o "$TMP" -w '%{http_code}' -X POST -H "$J" "$R/task/$t/complete" --data-binary @-)
  [ "$code" = 204 ] || echec "fin de la tâche $2 : HTTP $code $(cat "$TMP")"
  info "$3 : « $nom »"
}

# Attend la fin de l'instance. $1 instance, $2 délai max en secondes
attendre_fin() {
  i=0
  while [ $i -lt "${2:-60}" ]; do
    [ "$(curl -s "$R/history/process-instance/$1" | jq -r .state)" = COMPLETED ] && return 0
    inc=$(incident "$1"); [ -n "$inc" ] && echec "incident sur l'instance $1 : $inc"
    sleep 1; i=$((i + 1))
  done
  echec "l'instance $1 n'est pas terminée (activités en cours : $(curl -s "$R/process-instance/$1/activity-instances" | jq -c '[.childActivityInstances[].activityId]'))"
}

# Événement de fin atteint par une instance terminée (P1 en a trois)
fins() { curl -s "$R/history/activity-instance?processInstanceId=$1&activityType=noneEndEvent" | jq -r '[.[].activityId] | sort | join(" + ")'; }

# Attend qu'un service réponde (code 200). $1 adresse, $2 délai max
attendre_service() {
  i=0
  while [ $i -lt "${2:-120}" ]; do
    [ "$(curl -s -o /dev/null -w '%{http_code}' "$1")" = 200 ] && return 0
    sleep 2; i=$((i + 2))
  done
  return 1
}

# Redéploie un ESB dans le runtime Mule local (sa base H2 en mémoire repart des données de test)
# et attend la fin du déploiement : Mule retire l'archive et recrée le fichier « anchor ».
redeployer() {
  jar=$DIR/esb-$1/target/esb-$1-1.0.0-SNAPSHOT-mule-application.jar
  [ -f "$jar" ] || echec "$jar introuvable : construire l'ESB d'abord (voir le README)"
  cp "$jar" "$MULE_HOME/apps/esb-$1.jar"
  i=0
  until [ ! -f "$MULE_HOME/apps/esb-$1.jar" ] && [ -f "$MULE_HOME/apps/esb-$1-anchor.txt" ]; do
    [ $i -gt 180 ] && echec "esb-$1 n'est pas redéployé (voir $MULE_HOME/logs/mule_ee.log)"
    sleep 2; i=$((i + 2))
  done
}

prerequis() {
  titre "Vérification de l'environnement"
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$R/engine")" = 200 ] || echec "Camunda ne répond pas sur $R"
  [ "$(curl -s "$R/process-definition/count?key=p2-commande" | jq .count)" -ge 1 ] || echec "le WAR oleasahel-processus n'est pas déployé"
  [ "$(curl -s "$R/user/count?memberOfGroup=qualite" | jq .count)" -ge 1 ] || echec "lancer d'abord camunda/setup-users.sh"
  [ "$(curl -s -o /dev/null -w '%{http_code}' "$G/amont/lots")" = 401 ] || echec "Kong ne répond pas sur $G (docker compose up -d dans gateway/)"
  info "Camunda, WAR, utilisateurs et Kong : prêts"
  if [ -n "$MULE_HOME" ] && [ "$MODE" != incident ]; then
    info "Remise à neuf des deux ESB (redéploiement dans $MULE_HOME)"
    redeployer amont; redeployer aval
  fi
  attendre_service "http://localhost:8091/api/lots" 180 || echec "ESB amont absent (port 8091)"
  attendre_service "http://localhost:8092/api/clients" 180 || echec "ESB aval absent (port 8092)"
  [ "$MODE" = scenarios ] && verifier_a_neuf
}

# Données de test intactes : le lot bio et le lot non conforme sont en stock, Salah n'est pas encore connu
verifier_a_neuf() {
  [ "$(kong /amont/lots/LOT-2026-001 | jq -r .statut)" = EN_STOCK ] && [ "$(kong /amont/lots/LOT-2026-003 | jq -r .statut)" = EN_STOCK ] \
    && [ "$(kong '/amont/agriculteurs?cin=07345612' | jq length)" = 0 ] \
    || echec "les ESB ne sont pas à neuf : les redémarrer (ou définir MULE_HOME pour que le script le fasse)"
  info "ESB amont et aval à neuf, appelés à travers Kong"
}

# ---------------------------------------------------------------------------------------------
scenario_salah() {
  titre "Scénario 1 - P1 : Salah, nouvel agriculteur bio, apport conforme"
  P1_SALAH=$(demarrer p1-apports "$(s cin 07345612)" APPORT-SALAH)
  [ -n "$P1_SALAH" ] || echec "P1 n'a pas démarré"
  info "agent.reception démarre P1 (CIN 07345612), instance $P1_SALAH"
  terminer "$P1_SALAH" enregistrer_agriculteur agent.reception \
    "$(s nom 'Salah Mabrouk'),$(s region Sfax),$(s telephone '+216 98 456 789'),$(b bio true)"
  terminer "$P1_SALAH" peser_apport agent.reception "$(s numeroBonPesee L-2001),$(d poidsNetKg 2000)"
  terminer "$P1_SALAH" analyser_echantillon technicien.labo "$(d acidite 0.35),$(b defautsVisibles false)"
  terminer "$P1_SALAH" affecter_lot chef.production "$(s cuve 'Cuve inox n° 3')"
  terminer "$P1_SALAH" valider_bon_achat comptable.fournisseurs "$(b bonValide true)"
  attendre_fin "$P1_SALAH"
  verifier "table DMN" "$(var "$P1_SALAH" statutAnalyse)" CONFORME
  verifier "fins atteintes" "$(fins "$P1_SALAH")" "fin_lot + fin_paye"
  AGR=$(var "$P1_SALAH" agriculteurId); APP=$(var "$P1_SALAH" apportId)
  verifier "fiche créée dans le référentiel (ESB amont)" "$(kong '/amont/agriculteurs?cin=07345612' | jq -r '.[0].nom')" "Salah Mabrouk"
  verifier "apport $APP affecté au lot bio" "$(kong /amont/apports/$APP | jq -r '.statut + " " + .lotId')" "CONFORME LOT-2026-001"
  verifier "montant dû (2000 kg x 2,400 TND)" "$(var "$P1_SALAH" montantDu)" 4800
  PAI=$(var "$P1_SALAH" paiementId)
  verifier "virement enregistré (ESB aval)" "$(kong /aval/paiements/$PAI | jq -r '.type + " " + .tiersId + " " + (.montant|tostring)')" "VIREMENT_AGRICULTEUR $AGR 4800"
  info "export Sage : $(kong /aval/paiements/$PAI | jq -r .fichierSage)"
}

scenario_declasse() {
  titre "Scénario 2 - P1 : agriculteur connu, apport déclassé (huile lampante)"
  P=$(demarrer p1-apports "$(s cin 05123456)" APPORT-KARRAY)
  info "agent.reception démarre P1 (CIN 05123456, Hedi Karray), instance $P"
  terminer "$P" peser_apport agent.reception "$(s numeroBonPesee L-2002),$(d poidsNetKg 1800)"
  terminer "$P" analyser_echantillon technicien.labo "$(d acidite 1.6),$(b defautsVisibles false)"
  terminer "$P" affecter_lot chef.production "$(s cuve 'Cuve lampante n° 1')"
  terminer "$P" valider_bon_achat comptable.fournisseurs "$(b bonValide true)"
  attendre_fin "$P"
  verifier "table DMN" "$(var "$P" statutAnalyse)" DECLASSE
  verifier "agriculteur reconnu, pas de nouvelle fiche" "$(var "$P" agriculteurId)" AGR-003
  verifier "catégorie du lot" "$(kong /amont/lots/$(var "$P" lotId) | jq -r .categorie)" LAMPANTE
  verifier "montant dû (1800 kg x 0,950 TND)" "$(var "$P" montantDu)" 1710
}

scenario_refuse() {
  titre "Scénario 3 - P1 : apport refusé, agriculteur notifié"
  P=$(demarrer p1-apports "$(s cin 04598761)" APPORT-TRABELSI)
  info "agent.reception démarre P1 (CIN 04598761, Fatma Trabelsi), instance $P"
  terminer "$P" peser_apport agent.reception "$(s numeroBonPesee L-2003),$(d poidsNetKg 2200)"
  terminer "$P" analyser_echantillon technicien.labo "$(d acidite 1.2),$(b defautsVisibles true)"
  terminer "$P" refuser_apport agent.reception "$(b agriculteurInforme true)"
  attendre_fin "$P"
  verifier "table DMN" "$(var "$P" statutAnalyse)" REFUSE
  info "motif : $(var "$P" motifAnalyse)"
  verifier "fin atteinte" "$(fins "$P")" fin_refus
  verifier "apport refusé, sans lot (ESB amont)" "$(kong /amont/apports/$(var "$P" apportId) | jq -r '.statut + " " + (.lotId|tostring)')" "REFUSE null"
}

scenario_importateur() {
  titre "Scénario 4 - P2 : l'importateur d'Europe du Nord commande 500 L de bio"
  P2_NORDIC=$(demarrer p2-commande "$(s clientId CLI-004),$(s categorie EXTRA_VIERGE_BIO),$(l quantiteL 500)" COMMANDE-NORDISK-500)
  info "charge.export démarre P2 (CLI-004, 500 L bio), instance $P2_NORDIC"
  terminer "$P2_NORDIC" signer_certificat resp.qualite "$(b certificatValide true)"
  verifier "lot réservé" "$(var "$P2_NORDIC" lotId)" LOT-2026-001
  terminer "$P2_NORDIC" conditionner agent.logistique "$(s conditionnement 'Bidons inox 20 L'),$(l nombreColis 25),$(d poidsBrutKg 520)"
  terminer "$P2_NORDIC" formalites_douane declarant.douane "$(s numeroDeclaration EX1-2026-004512)"
  t=$(attendre_tache "$P2_NORDIC" encaisser_paiement) || exit 1
  MONTANT=$(var "$P2_NORDIC" montantFacture)
  terminer "$P2_NORDIC" encaisser_paiement comptable.clients "$(s referenceAvis AVIS-2026-0778),$(d montantRecu "$MONTANT")"
  attendre_fin "$P2_NORDIC"
  CMD=$(var "$P2_NORDIC" commandeId); FAC=$(var "$P2_NORDIC" factureId)
  verifier "commande payée (ESB aval)" "$(kong /aval/commandes/$CMD | jq -r '.statut + " " + .lotId')" "PAYEE LOT-2026-001"
  verifier "liste de colisage avec le lot" "$(kong /aval/expeditions/$(var "$P2_NORDIC" expeditionId) | jq -r '.statut + " " + .lotId')" "DEDOUANEE LOT-2026-001"
  verifier "facture (500 L x 12,00 EUR)" "$MONTANT" 6000
  verifier "Salah parmi les agriculteurs du lot (traçabilité de la facture)" \
    "$(kong /aval/factures/$FAC/tracabilite | jq -r '[.agriculteurs[].nom] | index("Salah Mabrouk") != null')" true
  info "agriculteurs du lot : $(kong /aval/factures/$FAC/tracabilite | jq -r '[.agriculteurs[].nom] | join(", ")')"
}

scenario_certificat() {
  titre "Scénario 5 - P2 : certificat non conforme, le lot est libéré et un autre est réservé"
  P=$(demarrer p2-commande "$(s clientId CLI-003),$(s categorie EXTRA_VIERGE),$(l quantiteL 1000)" COMMANDE-GOLDEN-1000)
  info "charge.export démarre P2 (CLI-003, 1000 L extra vierge), instance $P"
  attendre_tache "$P" signer_certificat >/dev/null || exit 1
  verifier "premier lot proposé" "$(var "$P" lotId)" LOT-2026-003
  info "certificat : $(var "$P" motifCertificat)"
  terminer "$P" signer_certificat resp.qualite "$(b certificatValide false)"
  # Le lot refusé est rendu au stock, puis exclu : la réservation suivante prend LOT-2026-002
  t=$(attendre_tache "$P" signer_certificat) || exit 1
  verifier "lot exclu" "$(var "$P" lotsExclus)" LOT-2026-003
  verifier "nouveau lot proposé" "$(var "$P" lotId)" LOT-2026-002
  verifier "lot refusé rendu au stock (ESB amont)" "$(kong /amont/lots/LOT-2026-003 | jq -r .statut)" EN_STOCK
  info "certificat : $(var "$P" motifCertificat)"
  terminer "$P" signer_certificat resp.qualite "$(b certificatValide true)"
  terminer "$P" conditionner agent.logistique "$(s conditionnement 'Fûts 200 L'),$(l nombreColis 5),$(d poidsBrutKg 1010)"
  terminer "$P" formalites_douane declarant.douane "$(s numeroDeclaration EX1-2026-004513)"
  t=$(attendre_tache "$P" encaisser_paiement) || exit 1
  terminer "$P" encaisser_paiement comptable.clients "$(s referenceAvis AVIS-2026-0779),$(d montantRecu "$(var "$P" montantFacture)")"
  attendre_fin "$P"
  verifier "commande payée sur le second lot" "$(kong /aval/commandes/$(var "$P" commandeId) | jq -r '.statut + " " + .lotId')" "PAYEE LOT-2026-002"
}

scenario_attente() {
  titre "Scénario 6 - P2 : pas de lot, minuteur de relance, puis lot signalé par P1"
  P=$(demarrer p2-commande "$(s clientId CLI-002),$(s categorie EXTRA_VIERGE_BIO),$(l quantiteL 400)" COMMANDE-NORTHERN-400)
  info "charge.export démarre P2 (CLI-002, 400 L bio), instance $P"
  terminer "$P" planifier_production chef.production "$(l delaiProductionJours 10),$(s messageClient 'Production prévue sous 10 jours')"
  verifier "commande en attente de production (ESB aval)" "$(kong /aval/commandes/$(var "$P" commandeId) | jq -r .statut)" EN_ATTENTE_PRODUCTION
  info "attente du minuteur de relance ($(var "$P" delaiRelance))..."
  DEBUT=$(date +%s)
  terminer "$P" planifier_production chef.production "$(l delaiProductionJours 7),$(s messageClient 'Toujours aucun lot : production confirmée sous 7 jours')" 150
  info "minuteur déclenché, réservation relancée sans succès après $(( $(date +%s) - DEBUT )) s"
  # Arrivée d'un apport bio : P1 crée un nouveau lot bio et réveille la commande (message LotDisponible)
  i=0; until [ "$(curl -s "$R/event-subscription?processInstanceId=$P&eventName=LotDisponible" | jq length)" = 1 ] || [ $i -gt 20 ]; do sleep 1; i=$((i + 1)); done
  P1=$(demarrer p1-apports "$(s cin 05234567)" APPORT-JEMLI)
  info "agent.reception démarre P1 (CIN 05234567, Salma Jemli, bio), instance $P1"
  terminer "$P1" peser_apport agent.reception "$(s numeroBonPesee L-2004),$(d poidsNetKg 2500)"
  terminer "$P1" analyser_echantillon technicien.labo "$(d acidite 0.3),$(b defautsVisibles false)"
  terminer "$P1" affecter_lot chef.production "$(s cuve 'Cuve inox n° 5')"
  terminer "$P1" valider_bon_achat comptable.fournisseurs "$(b bonValide true)"
  attendre_fin "$P1"
  NOUVEAU=$(var "$P1" lotId)
  verifier "commandes réveillées par le message LotDisponible" "$(var "$P1" commandesRelancees)" 1
  terminer "$P" signer_certificat resp.qualite "$(b certificatValide true)"
  verifier "lot réservé : le nouveau lot de P1" "$(var "$P" lotId)" "$NOUVEAU"
  terminer "$P" conditionner agent.logistique "$(s conditionnement 'Bouteilles verre 75 cl, cartons de 12'),$(l nombreColis 45),$(d poidsBrutKg 610)"
  terminer "$P" formalites_douane declarant.douane "$(s numeroDeclaration EX1-2026-004514)"
  t=$(attendre_tache "$P" encaisser_paiement) || exit 1
  terminer "$P" encaisser_paiement comptable.clients "$(s referenceAvis AVIS-2026-0780),$(d montantRecu "$(var "$P" montantFacture)")"
  attendre_fin "$P"
  verifier "commande payée sur le nouveau lot" "$(kong /aval/commandes/$(var "$P" commandeId) | jq -r '.statut + " " + .lotId')" "PAYEE $NOUVEAU"
}

scenario_incident() {
  titre "Scénario 7 - Fiabilité : ESB amont arrêté, incident dans Cockpit, relance"
  if [ -n "$MULE_HOME" ]; then
    rm -f "$MULE_HOME/apps/esb-amont-anchor.txt"
    info "ESB amont arrêté (retrait de esb-amont-anchor.txt)"
  else
    printf '  Arrêter l ESB amont (par exemple Stop dans Anypoint Studio), puis appuyer sur Entrée. '; read -r _
  fi
  i=0; until [ "$(curl -s -o /dev/null -w '%{http_code}' http://localhost:8091/api/lots)" != 200 ] || [ $i -gt 60 ]; do sleep 1; i=$((i + 1)); done
  P=$(demarrer p1-apports "$(s cin 04512345)" APPORT-INCIDENT)
  info "agent.reception démarre P1 (CIN 04512345), instance $P : Kong répond 502, Camunda réessaie 3 fois (R3/PT10S)"
  DEBUT=$(date +%s); i=0
  until [ -n "$(incident "$P")" ] || [ $i -gt 90 ]; do sleep 1; i=$((i + 1)); done
  [ -n "$(incident "$P")" ] || echec "aucun incident après 90 s"
  # (le message de l'incident tient sur plusieurs lignes : on le met sur une seule)
  info "incident après $(( $(date +%s) - DEBUT )) s : $(incident "$P" | tr -s '\n ' '  ' | cut -c1-150)"
  info "visible dans Cockpit : http://localhost:8080/camunda/app/cockpit/default/#/process-instance/$P"
  [ "${PAUSE_INCIDENT:-0}" -gt 0 ] && { info "pause de $PAUSE_INCIDENT s pour la capture d'écran"; sleep "$PAUSE_INCIDENT"; }
  if [ -n "$MULE_HOME" ]; then
    redeployer amont; info "ESB amont relancé (ses données de test repartent à neuf)"
  else
    printf '  Relancer l ESB amont, puis appuyer sur Entrée. '; read -r _
  fi
  attendre_service "http://localhost:8091/api/lots" 180 || echec "l'ESB amont ne répond pas"
  # Même geste que le bouton « Retry » de Cockpit : on rend un essai au job en échec
  JOB=$(curl -s "$R/incident?processInstanceId=$P" | jq -r '.[0].configuration')
  curl -s -o /dev/null -X PUT -H "$J" "$R/job/$JOB/retries" --data-binary '{"retries":1}'
  info "nouvel essai demandé pour le job $JOB"
  terminer "$P" peser_apport agent.reception "$(s numeroBonPesee L-2005),$(d poidsNetKg 1500)"
  verifier "incident résolu" "$(incident "$P")" ""
  terminer "$P" analyser_echantillon technicien.labo "$(d acidite 0.4),$(b defautsVisibles false)"
  terminer "$P" affecter_lot chef.production "$(s cuve 'Cuve inox n° 3')"
  terminer "$P" valider_bon_achat comptable.fournisseurs "$(b bonValide true)"
  attendre_fin "$P"
  verifier "apport repris sans perte (fins atteintes)" "$(fins "$P")" "fin_lot + fin_paye"
}

prerequis
case $MODE in
  tout|scenarios)
    # En mode « tout », l'incident passe en premier : relancer l'ESB amont efface sa base en mémoire,
    # ce qui effacerait les apports des six scénarios (et la traçabilité que lit ensuite mesures.sh).
    if [ "$MODE" = tout ]; then
      scenario_incident
      titre "Remise à neuf de l'ESB amont avant les six scénarios"
      if [ -n "$MULE_HOME" ]; then
        redeployer amont
      else
        printf '  Relancer encore l ESB amont (données de test à neuf), puis appuyer sur Entrée. '; read -r _
      fi
      attendre_service "http://localhost:8091/api/lots" 180 || echec "l'ESB amont ne répond pas"
      verifier_a_neuf
    fi
    scenario_salah; scenario_declasse; scenario_refuse
    scenario_importateur; scenario_certificat; scenario_attente ;;
  incident) scenario_incident ;;
  *) echec "mode inconnu : $MODE (tout, scenarios ou incident)" ;;
esac
rm -f "$TMP"
titre "Démonstration terminée"
info "Cockpit : http://localhost:8080/camunda/app/cockpit/   Tasklist : http://localhost:8080/camunda/app/tasklist/"
info "Journal des appels de Kong : docker logs oleasahel-kong"
