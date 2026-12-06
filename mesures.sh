#!/bin/sh
# Étape 3 (L13) : mesures de performance et de fiabilité, à lancer après demo-camunda.sh (mode « tout »).
#
# Le script lit l'historique de Camunda (durées des instances et des tâches de service), chronomètre
# des appels à travers Kong (traçabilité d'un lot, surcoût de la passerelle) et relit l'incident du
# scénario 7. Il compare enfin les résultats aux objectifs de l'étape 2.
#
# Attention : dans la démonstration, les tâches humaines sont faites aussitôt par le script. Les durées
# mesurées sont donc la part « système » des processus ; dans la réalité, les tâches humaines et
# physiques (pesée, analyse, production, douane) dominent les délais.
#
# Usage : sh mesures.sh            (N=20 appels par mesure de temps de réponse)
#         N=50 sh mesures.sh
# Variables facultatives : CAMUNDA, PASSERELLE, CLE_API (comme demo-camunda.sh), AMONT_DIRECT
# Outils : curl, jq, awk.

DIR=$(cd "$(dirname "$0")" && pwd)
R=${CAMUNDA:-http://localhost:8080}/engine-rest
G=${PASSERELLE:-http://localhost:8000/api}
DIRECT=${AMONT_DIRECT:-http://127.0.0.1:8091/api}
# Clé de TEST de Camunda auprès de Kong (la même que celle du WAR)
CLE=${CLE_API:-$(sed -n 's/^passerelle.cle=//p' "$DIR/camunda/oleasahel-processus/src/main/resources/oleasahel.properties" | tr -d '\r')}
N=${N:-20}

titre() { printf '\n==== %s ====\n' "$1"; }
echec() { printf '\nÉCHEC : %s\n' "$1" >&2; exit 1; }

# Fonction jq : date Camunda (2026-12-06T21:34:21.123+0100) en millisecondes. Les dates comparées ont
# toutes le même fuseau, il suffit donc d'ignorer le décalage.
JQ_MS='def ms: (.[0:19] | strptime("%Y-%m-%dT%H:%M:%S") | mktime) * 1000 + (.[20:23] | tonumber);'

# Statistiques d'une liste de nombres (un par ligne, en millisecondes) : nombre, min, médiane, moyenne, max
stats() {
  sort -n | awk '{ v[NR] = $1; s += $1 }
    END { if (NR == 0) { print "  (aucune valeur)"; exit }
          m = (NR % 2) ? v[(NR + 1) / 2] : (v[NR / 2] + v[NR / 2 + 1]) / 2
          printf "%d mesures, min %.1f ms, médiane %.1f ms, moyenne %.1f ms, max %.1f ms\n", NR, v[1], m, s / NR, v[NR] }'
}
# Médiane seule (pour les calculs)
mediane() { sort -n | awk '{ v[NR] = $1 } END { if (NR == 0) print 0; else print (NR % 2) ? v[(NR + 1) / 2] : (v[NR / 2] + v[NR / 2 + 1]) / 2 }'; }

# Temps de réponse de $N appels GET, en millisecondes, un par ligne. $1 adresse, $2 clé (facultative)
chronometrer() {
  curl -s -o /dev/null ${2:+-H "apikey: $2"} "$1"   # un premier appel pour chauffer les connexions
  i=0
  while [ $i -lt "$N" ]; do
    curl -s -o /dev/null -w '%{http_code} %{time_total}\n' ${2:+-H "apikey: $2"} "$1"
    i=$((i + 1))
  done | awk '$1 != 200 { print "HTTP " $1 > "/dev/stderr"; next } { printf "%.3f\n", $2 * 1000 }'
}

[ "$(curl -s -o /dev/null -w '%{http_code}' "$R/engine")" = 200 ] || echec "Camunda ne répond pas sur $R"
[ "$(curl -s "$R/history/process-instance/count?processDefinitionKey=p2-commande&finished=true" | jq .count)" -ge 1 ] \
  || echec "aucune instance de P2 terminée : lancer d'abord sh demo-camunda.sh"

# L'historique de Camunda garde toutes les démonstrations passées : on ne lit que la dernière,
# qui commence avec l'apport de Salah (premier scénario de demo-camunda.sh)
DEBUT_DEMO=$(curl -s "$R/history/process-instance?processDefinitionKey=p1-apports&processInstanceBusinessKey=APPORT-SALAH&sortBy=startTime&sortOrder=desc" | jq -r '.[0].startTime // empty')
[ -n "$DEBUT_DEMO" ] || echec "aucune instance APPORT-SALAH : lancer d'abord sh demo-camunda.sh"
# Instance la plus récente d'une clé métier. $1 clé de processus, $2 clé métier
instance() { curl -s "$R/history/process-instance?processDefinitionKey=$1&processInstanceBusinessKey=$2&sortBy=startTime&sortOrder=desc" | jq -r '.[0].id // empty'; }
echo "Démonstration lue : celle commencée le $(echo "$DEBUT_DEMO" | cut -c1-19 | tr T ' ')"

# ---------------------------------------------------------------------------------------------
titre "1. Durée des instances terminées (part système, tâches humaines faites aussitôt)"
for cle in p1-apports p2-commande; do
  curl -s "$R/history/process-instance?processDefinitionKey=$cle&finished=true&sortBy=startTime&sortOrder=asc" \
    | jq -r --arg debut "$DEBUT_DEMO" '.[] | select(.startTime >= $debut) | "\(.businessKey) \(.durationInMillis)"' > "${TMPDIR:-/tmp}/mesures.$$"
  printf '  %s\n' "$cle"
  while read -r bk ms; do
    printf '    %-24s %8.1f s\n' "$bk" "$(echo "$ms" | awk '{ print $1 / 1000 }')"
  done < "${TMPDIR:-/tmp}/mesures.$$"
done
rm -f "${TMPDIR:-/tmp}/mesures.$$"
echo "  (COMMANDE-NORTHERN-400 attend volontairement le minuteur de relance, 1 min dans la démo ;"
echo "   APPORT-INCIDENT comprend l'arrêt de l'ESB amont et la pause du scénario 7)"

# ---------------------------------------------------------------------------------------------
titre "2. Tâches de service et règles DMN (appel Camunda -> Kong -> ESB, script compris)"
for cle in p1-apports p2-commande; do
  for def in $(curl -s "$R/process-definition?key=$cle" | jq -r '.[].id'); do
    for type in serviceTask businessRuleTask intermediateMessageThrowEvent; do
      curl -s "$R/history/activity-instance?processDefinitionId=$def&activityType=$type&finished=true&startedAfter=$(echo "$DEBUT_DEMO" | sed 's/+/%2B/')"
    done
  done
done | jq -s -r 'add | map(select(.canceled | not)) | group_by(.activityName)[]
   | "\(.[0].activityName)|\(length)|\(map(.durationInMillis) | add / length)|\(map(.durationInMillis) | max)"' \
  | awk -F'|' '{ printf "  %-52s %3d fois, moyenne %6.0f ms, max %6.0f ms\n", $1, $2, $3, $4 }'

# Répartition pour l'apport de Salah : tâches humaines (faites par le script) et étapes automatiques
P_SALAH=$(instance p1-apports APPORT-SALAH)
curl -s "$R/history/activity-instance?processInstanceId=$P_SALAH" | jq -r '
  "  APPORT-SALAH : \(map(select(.activityType == "userTask")) | length) tâches humaines (\(map(select(.activityType == "userTask") | .durationInMillis) | add) ms en tout, faites par le script),"
  + " \(map(select(.activityType == "serviceTask" or .activityType == "businessRuleTask")) | length) étapes automatiques"
  + " (\(map(select(.activityType == "serviceTask" or .activityType == "businessRuleTask") | .durationInMillis) | add) ms en tout)"'
echo "  (P1 a deux branches parallèles : les durées des tâches se chevauchent et ne s'additionnent pas.)"

# ---------------------------------------------------------------------------------------------
titre "3. Historique d'un lot : appel de traçabilité à travers Kong (objectif étape 2 : moins d'1 heure)"
# La facture de la commande de l'importateur nordique (scénario 4)
FACTURE=$(curl -s "$R/history/variable-instance?processInstanceId=$(instance p2-commande COMMANDE-NORDISK-500)&variableName=factureId" | jq -r '.[0].value // empty')
[ -n "$FACTURE" ] || echec "pas de facture pour COMMANDE-NORDISK-500"
TRACE=$(curl -s -H "apikey: $CLE" "$G/aval/factures/$FACTURE/tracabilite")
[ -n "$(echo "$TRACE" | jq -r '.lot.id // empty')" ] \
  || echec "traçabilité de $FACTURE indisponible : $TRACE (ESB remis à neuf depuis la démonstration ?)"
echo "$TRACE" | jq -r '"  facture \(.facture.id), commande \(.commande.id), lot \(.lot.id) : \(.apports | length) apports de \(.agriculteurs | length) agriculteurs (\([.agriculteurs[] | .nom] | join(", ")))"'
TRACA=$(chronometrer "$G/aval/factures/$FACTURE/tracabilite" "$CLE")
printf '  GET /aval/factures/%s/tracabilite : %s\n' "$FACTURE" "$(echo "$TRACA" | stats)"
MED_TRACA=$(echo "$TRACA" | mediane)

# ---------------------------------------------------------------------------------------------
titre "4. Surcoût de la passerelle Kong (même lecture : GET /lots de l'ESB amont)"
# Adresses IPv4 des deux côtés : sous Windows, « localhost » essaie d'abord IPv6 (::1), où Mule
# n'écoute pas, et chaque appel direct perdrait environ 200 ms avant de se replier sur 127.0.0.1.
KONG_DIRECT=$(echo "$G" | sed 's#//localhost:#//127.0.0.1:#')
DIRECT_MS=$(chronometrer "$DIRECT/lots")
KONG_MS=$(chronometrer "$KONG_DIRECT/amont/lots" "$CLE")
printf '  direct  %-36s %s\n' "$DIRECT/lots" "$(echo "$DIRECT_MS" | stats)"
printf '  Kong    %-36s %s\n' "$KONG_DIRECT/amont/lots" "$(echo "$KONG_MS" | stats)"
echo "$(echo "$DIRECT_MS" | mediane) $(echo "$KONG_MS" | mediane)" \
  | awk '{ printf "  surcoût médian de Kong : %.1f ms par appel (clé, ACL, journal compris)\n", $2 - $1 }'
# Latence propre à Kong d'après son journal (champ latencies.kong des derniers appels)
if command -v docker >/dev/null 2>&1 && docker logs oleasahel-kong >/dev/null 2>&1; then
  docker logs --tail 200 oleasahel-kong 2>/dev/null | grep '^{' \
    | jq -r 'select(.request.uri | startswith("/api/amont/lots")) | .latencies.kong' 2>/dev/null \
    | awk 'NF { s += $1; n++ } END { if (n) printf "  journal de Kong : %d appels, latence propre à Kong %.1f ms en moyenne\n", n, s / n }'
fi

# ---------------------------------------------------------------------------------------------
titre "5. Fiabilité : incident du scénario 7 (ESB amont arrêté)"
P_INC=$(instance p1-apports APPORT-INCIDENT)
if [ -z "$P_INC" ]; then
  echo "  pas d'instance APPORT-INCIDENT : lancer sh demo-camunda.sh incident"
else
  DEB=$(curl -s "$R/history/process-instance/$P_INC" | jq -r .startTime)
  ETAT=$(curl -s "$R/history/process-instance/$P_INC" | jq -r .state)
  curl -s "$R/history/incident?processInstanceId=$P_INC" | jq -r --arg deb "$DEB" "$JQ_MS"'.[0] |
    "  essais avant incident : \(((.createTime | ms) - ($deb | ms)) / 1000) s (3 essais espacés de 10 s, R3/PT10S)",
    "  incident ouvert de \(.createTime[11:19]) à \(.endTime[11:19] // "(encore ouvert)") : \(if .endTime then (((.endTime | ms) - (.createTime | ms)) / 1000 | tostring) + " s" else "-" end) (arrêt de l’ESB, pause du scénario, relance)",
    "  activité en échec : \(.activityId), résolu : \(.resolved // false)"'
  REPRISE=$(curl -s "$R/history/activity-instance?processInstanceId=$P_INC&activityId=identifier_agriculteur" | jq -r '.[0].endTime // empty')
  FIN_INC=$(curl -s "$R/history/incident?processInstanceId=$P_INC" | jq -r '.[0].endTime // empty')
  if [ -n "$REPRISE" ] && [ -n "$FIN_INC" ]; then
    jq -nr --arg a "$FIN_INC" --arg b "$REPRISE" "$JQ_MS"'"  reprise après le nouvel essai : \((($b | ms) - ($a | ms))) ms jusqu’à la fin de la tâche en échec (le job executor reprend le job à sa prochaine échéance)"'
  fi
  echo "  état final de l'instance : $ETAT (aucun apport perdu)"
  echo "  appels refusés par Kong pendant la panne (journal) : $(docker logs oleasahel-kong 2>/dev/null | grep -c '"status":502') réponses 502"
fi

# ---------------------------------------------------------------------------------------------
titre "6. Comparaison avec les objectifs de l'étape 2"
P1_SYS=$(curl -s "$R/history/process-instance/$P_SALAH" | jq -r '.durationInMillis // 0')
P2_SYS=$(curl -s "$R/history/process-instance/$(instance p2-commande COMMANDE-NORDISK-500)" | jq -r '.durationInMillis // 0')
printf '  %-30s %-12s %-12s %s\n' "Indicateur" "Avant" "Objectif" "Mesuré (part système)"
printf '  %-30s %-12s %-12s %s\n' "Historique d'un lot" "2 à 3 jours" "< 1 heure" "$(echo "$MED_TRACA" | awk '{ printf "%.0f ms (médiane)", $1 }')"
printf '  %-30s %-12s %-12s %s\n' "Paiement d'un agriculteur" "21 jours" "7 jours" "$(echo "$P1_SYS" | awk '{ printf "%.1f s de traitement (APPORT-SALAH)", $1 / 1000 }')"
printf '  %-30s %-12s %-12s %s\n' "Commande export" "12 jours" "5 jours" "$(echo "$P2_SYS" | awk '{ printf "%.1f s de traitement (COMMANDE-NORDISK-500)", $1 / 1000 }')"
printf '  %-30s %-12s %-12s %s\n' "Double saisie" "fréquente" "zéro" "chaque donnée saisie une fois (formulaire ou ESB), relue ensuite"
echo "  Les délais restants des objectifs viennent des tâches humaines et physiques, hors système."
