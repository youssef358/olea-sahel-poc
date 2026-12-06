#!/bin/sh
# Démo du PoC (les deux ESB doivent être lancés)
A=http://localhost:8091/api
V=http://localhost:8092/api
J='Content-Type: application/json'
titre() { printf '\n==== %s ====\n' "$1"; }
champ() { sed -n "s/.*\"$1\" *: *\"\([^\"]*\)\".*/\1/p" | head -1; }

titre "Nouvel agriculteur"
AGR=$(curl -s -X POST $A/agriculteurs -H "$J" -d '{"nom":"Ali Gargouri","cin":"06987654","region":"Sfax","bio":true}')
echo "$AGR"; AGR_ID=$(echo "$AGR" | champ id)

titre "Apport reçu du pont-bascule (format PesagePro)"
APP=$(curl -s -X POST $A/apports/import-pesagepro -H "$J" -d "{\"num_livraison\":\"L-1203\",\"code_fournisseur\":\"$AGR_ID\",\"poids_net_kg\":5000}")
echo "$APP"; APP_ID=$(echo "$APP" | champ id)

titre "Analyse conforme"
curl -s -X PUT $A/apports/$APP_ID/analyse -H "$J" -d '{"statut":"CONFORME","acidite":0.3}'; echo

titre "Analyse déclassée"
APP2=$(curl -s -X POST $A/apports -H "$J" -d '{"agriculteurId":"AGR-003","poidsKg":2000}')
APP2_ID=$(echo "$APP2" | champ id)
curl -s -X PUT $A/apports/$APP2_ID/analyse -H "$J" -d '{"statut":"DECLASSE","acidite":2.4}'; echo

titre "Commande de 500 L bio"
CMD=$(curl -s -X POST $V/commandes -H "$J" -d '{"clientId":"CLI-001","categorie":"EXTRA_VIERGE_BIO","quantiteL":500}')
echo "$CMD"; CMD_ID=$(echo "$CMD" | champ id)

titre "Commande sans lot disponible"
curl -s -X POST $V/commandes -H "$J" -d '{"clientId":"CLI-002","categorie":"EXTRA_VIERGE","quantiteL":99999}'; echo

titre "Facture"
FAC=$(curl -s -X POST $V/factures -H "$J" -d "{\"commandeId\":\"$CMD_ID\"}")
echo "$FAC"; FAC_ID=$(echo "$FAC" | champ id)

titre "Traçabilité de la facture"
curl -s $V/factures/$FAC_ID/tracabilite; echo

# =====================================================================================
# Étape 3 : les services ajoutés (bon d'achat, certificat, expéditions, paiements) et la
# passerelle Kong. Tous ces appels passent par Kong (port 8000) avec une clé de TEST.
# Prérequis en plus : Kong lancé (cd gateway && docker compose up -d).
# =====================================================================================
K=http://localhost:8000/api
# Clé de TEST d'un consommateur Kong, lue dans gateway/kong.yml
cle() { awk -v u="$1" '$0 ~ "username: " u { f = 1 } f && /- key:/ { print $3; exit }' "$(dirname "$0")/gateway/kong.yml"; }
CAMUNDA_CLE=$(cle camunda)
IMPORT_CLE=$(cle importateur-nordique)
code() { curl -s -o /dev/null -w '%{http_code}' "$@"; }

titre "Kong : sans clé, mauvais groupe, bonne clé"
echo "GET /amont/lots sans clé                  -> HTTP $(code $K/amont/lots)  (attendu 401)"
echo "GET /amont/lots, clé importateur          -> HTTP $(code -H "apikey: $IMPORT_CLE" $K/amont/lots)  (attendu 403 : l'amont est interne)"
echo "GET /amont/lots, clé Camunda              -> HTTP $(code -H "apikey: $CAMUNDA_CLE" $K/amont/lots)  (attendu 200)"

titre "Bon d'achat de l'apport conforme (amont, à travers Kong)"
BA=$(curl -s -X POST -H "apikey: $CAMUNDA_CLE" $K/amont/apports/$APP_ID/bon-achat)
echo "$BA"; BA_ID=$(echo "$BA" | champ id)
echo "Même demande rejouée -> HTTP $(code -X POST -H "apikey: $CAMUNDA_CLE" $K/amont/apports/$APP_ID/bon-achat)  (attendu 200, même bon)"

titre "Virement à l'agriculteur et écritures Sage (aval)"
MONTANT=$(echo "$BA" | sed -n 's/.*"montant" *: *\([0-9.]*\).*/\1/p' | head -1)
curl -s -X POST -H "apikey: $CAMUNDA_CLE" -H "$J" $K/aval/paiements \
  -d "{\"type\":\"VIREMENT_AGRICULTEUR\",\"reference\":\"$BA_ID\",\"tiersId\":\"$AGR_ID\",\"montant\":$MONTANT,\"devise\":\"TND\"}"; echo

titre "Commande export à travers Kong, certificat du lot, expédition et douane"
CMD2=$(curl -s -X POST -H "apikey: $CAMUNDA_CLE" -H "$J" $K/aval/commandes -d '{"clientId":"CLI-004","categorie":"EXTRA_VIERGE","quantiteL":300}')
echo "$CMD2"; CMD2_ID=$(echo "$CMD2" | champ id); LOT2=$(echo "$CMD2" | champ lotId)
CERT=$(curl -s -H "apikey: $CAMUNDA_CLE" $K/amont/lots/$LOT2/certificat); echo "$CERT"
# Certificat non conforme : comme P2, on libère le lot et on réserve un autre lot, en excluant le premier
if echo "$CERT" | grep -q '"conforme" *: *false'; then
  echo "Lot $LOT2 non conforme : libération, puis réservation d'un autre lot"
  curl -s -o /dev/null -X DELETE -H "apikey: $CAMUNDA_CLE" $K/amont/lots/$LOT2/reservation
  CMD2=$(curl -s -X POST -H "apikey: $CAMUNDA_CLE" -H "$J" $K/aval/commandes/$CMD2_ID/reservation -d "{\"lotsExclus\":[\"$LOT2\"]}")
  LOT2=$(echo "$CMD2" | champ lotId)
  curl -s -H "apikey: $CAMUNDA_CLE" $K/amont/lots/$LOT2/certificat; echo
fi
EXP=$(curl -s -X POST -H "apikey: $CAMUNDA_CLE" -H "$J" $K/aval/expeditions \
  -d "{\"commandeId\":\"$CMD2_ID\",\"conditionnement\":\"Bidons inox 20 L\",\"nombreColis\":15,\"poidsBrutKg\":310}")
echo "$EXP"; EXP_ID=$(echo "$EXP" | champ id)
curl -s -X PUT -H "apikey: $CAMUNDA_CLE" -H "$J" $K/aval/expeditions/$EXP_ID/declaration -d '{"numeroDeclaration":"EX1-2026-004512"}'; echo

titre "Facture, encaissement du client et écritures Sage"
FAC2=$(curl -s -X POST -H "apikey: $CAMUNDA_CLE" -H "$J" $K/aval/factures -d "{\"commandeId\":\"$CMD2_ID\"}")
echo "$FAC2"; FAC2_ID=$(echo "$FAC2" | champ id)
MONTANT2=$(echo "$FAC2" | sed -n 's/.*"montant" *: *\([0-9.]*\).*/\1/p' | head -1); DEVISE2=$(echo "$FAC2" | champ devise)
curl -s -X POST -H "apikey: $CAMUNDA_CLE" -H "$J" $K/aval/paiements \
  -d "{\"type\":\"ENCAISSEMENT_CLIENT\",\"reference\":\"$FAC2_ID\",\"tiersId\":\"CLI-004\",\"montant\":$MONTANT2,\"devise\":\"$DEVISE2\"}"; echo
echo "Statut de la commande : $(curl -s -H "apikey: $CAMUNDA_CLE" $K/aval/commandes/$CMD2_ID | champ statut)  (attendu PAYEE)"

titre "Kong : limite de 10 appels par minute pour l'importateur nordique"
i=1; while [ $i -le 12 ]; do printf '%s ' "$(code -H "apikey: $IMPORT_CLE" $K/aval/clients)"; i=$((i + 1)); done
echo " (attendu : 200 puis 429 au-delà de 10 appels dans la minute)"
