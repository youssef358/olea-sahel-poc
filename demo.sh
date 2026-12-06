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
