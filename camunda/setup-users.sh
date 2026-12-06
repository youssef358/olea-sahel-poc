#!/bin/sh
# Étape 3 (L2) : groupes, utilisateurs et autorisations d'Oléa Sahel dans Camunda 7, par l'API REST.
# Un groupe Camunda par département (mêmes noms que les couloirs BPMN), un utilisateur par rôle,
# et un administrateur du SI (groupe camunda-admin) pour Cockpit et Admin.
# Le script peut être relancé : ce qui existe déjà est laissé tel quel.
#
# Usage : sh camunda/setup-users.sh            (Camunda sur http://localhost:8080)
#         CAMUNDA=http://hote:8080 sh camunda/setup-users.sh
#
# ATTENTION : MOTS DE PASSE DE TEST pour la démo locale (aussi listés dans le README).
# En exploitation, les comptes viendraient de l'annuaire de l'entreprise (LDAP), sans mot de passe dans un fichier.

CAMUNDA=${CAMUNDA:-http://localhost:8080}
R=$CAMUNDA/engine-rest
J='Content-Type: application/json'

# code HTTP d'une requête GET
etat() { curl -s -o /dev/null -w '%{http_code}' "$1"; }
# Requête JSON (POST par défaut) ; affiche une erreur si le code n'est pas 2xx.
# Le corps passe par l'entrée standard : les accents restent en UTF-8 (sous Windows, un argument de curl serait mal converti).
poster() {
  code=$(printf '%s' "$2" | curl -s -o /tmp/setup-users.$$ -w '%{http_code}' -X "${3:-POST}" -H "$J" "$1" --data-binary @-)
  case $code in 2*) ;; *) echo "  ERREUR HTTP $code sur $1 : $(cat /tmp/setup-users.$$)"; ERREURS=$((ERREURS + 1));; esac
  rm -f /tmp/setup-users.$$
}
ERREURS=0

if [ "$(etat $R/engine)" != 200 ]; then
  echo "Camunda ne répond pas sur $R : lancer Tomcat d'abord." >&2
  exit 1
fi
# Les identifiants « agent.reception » contiennent un point, que Camunda refuse par défaut :
# conf/bpm-platform.xml doit autoriser le point (propriété userResourceWhitelistPattern, voir le README).

echo "== Groupes (un par département)"
while IFS=';' read -r id nom; do
  [ -z "$id" ] && continue
  if [ "$(etat $R/group/$id)" = 200 ]; then echo "  $id existe déjà"; continue; fi
  poster $R/group/create "{\"id\":\"$id\",\"name\":\"$nom\",\"type\":\"WORKFLOW\"}"
  echo "  $id créé ($nom)"
done <<'FIN'
approvisionnement;Approvisionnement agricole
qualite;Qualité & Laboratoire
production;Production (Huilerie)
commercial;Commercial & Export
logistique;Logistique & Conditionnement
finance;Finance & Comptabilité
FIN

echo "== Utilisateurs (un par rôle, mots de passe de test)"
while IFS=';' read -r id groupe prenom nom mdp; do
  [ -z "$id" ] && continue
  if [ "$(etat $R/user/$id/profile)" = 200 ]; then
    echo "  $id existe déjà"
  else
    poster $R/user/create "{\"profile\":{\"id\":\"$id\",\"firstName\":\"$prenom\",\"lastName\":\"$nom\",\"email\":\"$id@oleasahel.example\"},\"credentials\":{\"password\":\"$mdp\"}}"
    echo "  $id créé"
  fi
  # Appartenance au groupe du département, si elle manque
  if [ "$(curl -s "$R/user/count?id=$id&memberOfGroup=$groupe" | sed "s/[^0-9]//g")" = 0 ]; then
    poster $R/group/$groupe/members/$id "" PUT
  fi
done <<'FIN'
agent.reception;approvisionnement;Agent;de réception;B6vWbQTM-Olea
resp.appro;approvisionnement;Responsable;approvisionnement;8CZqOfMF-Olea
technicien.labo;qualite;Technicien;de laboratoire;Y7lmwrHF-Olea
resp.qualite;qualite;Responsable;qualité;0cmEKFUW-Olea
chef.production;production;Chef;de production;JFUcCHwT-Olea
charge.export;commercial;Chargé;de clientèle export;EVilnU2B-Olea
agent.logistique;logistique;Agent;logistique;MIupew9J-Olea
declarant.douane;logistique;Déclarant;en douane;Sw5OcSTA-Olea
comptable.fournisseurs;finance;Comptable;fournisseurs;tsXOdFTF-Olea
comptable.clients;finance;Comptable;clients;IKoeMW5u-Olea
admin.si;camunda-admin;Administrateur;du SI (Cockpit);dXtUVpwx-Olea
FIN

# Autorisation « GRANT » pour un groupe, créée seulement si elle n'existe pas encore.
# Types de ressource Camunda : 0 application, 5 filtre, 6 définition de processus, 8 instance de processus
autoriser() {
  groupe=$1; type=$2; ressource=$3; permissions=$4
  n=$(curl -s "$R/authorization/count?groupIdIn=$groupe&resourceType=$type&resourceId=$ressource" | sed 's/[^0-9]//g')
  if [ "${n:-0}" != 0 ]; then return; fi
  poster $R/authorization/create "{\"type\":1,\"groupId\":\"$groupe\",\"resourceType\":$type,\"resourceId\":\"$ressource\",\"permissions\":[$permissions]}"
}

echo "== Autorisations"
for g in approvisionnement qualite production commercial logistique finance; do
  # Accès à la Tasklist et lecture des deux processus (schéma affiché avec la tâche)
  autoriser $g 0 tasklist '"ACCESS"'
  # Démarrage : P1 par l'approvisionnement (arrivée d'un agriculteur), P2 par le commercial (commande reçue)
  if [ $g = approvisionnement ]; then p1='"READ","CREATE_INSTANCE"'; else p1='"READ"'; fi
  if [ $g = commercial ]; then p2='"READ","CREATE_INSTANCE"'; else p2='"READ"'; fi
  autoriser $g 6 p1-apports "$p1"
  autoriser $g 6 p2-commande "$p2"
done
autoriser approvisionnement 8 '*' '"CREATE"'
autoriser commercial 8 '*' '"CREATE"'
# Les tâches elles-mêmes : Camunda donne automatiquement les droits aux groupes candidats (candidateGroups)
echo "  accès Tasklist, lecture de P1 et P2, démarrage de P1 (approvisionnement) et de P2 (commercial)"

echo "== Filtre partagé « Tâches de mon département »"
FILTRE=$(curl -s "$R/filter?name=T%C3%A2ches%20de%20mon%20d%C3%A9partement" | sed -n 's/.*"id":"\([^"]*\)".*/\1/p' | head -1)
if [ -z "$FILTRE" ]; then
  FILTRE=$(printf '%s' '{
    "resourceType": "Task",
    "name": "Tâches de mon département",
    "query": { "candidateGroupsExpression": "${currentUserGroups()}", "includeAssignedTasks": true },
    "properties": { "description": "Tâches des groupes candidats de l utilisateur connecté", "priority": -10, "color": "#5d7a2e", "refresh": true }
  }' | curl -s -X POST -H "$J" $R/filter/create --data-binary @- | sed -n 's/.*"id":"\([^"]*\)".*/\1/p')
  echo "  filtre créé ($FILTRE)"
else
  echo "  filtre existe déjà ($FILTRE)"
fi
if [ -z "$FILTRE" ]; then
  echo "  ERREUR : le filtre n'a pas pu être créé"; ERREURS=$((ERREURS + 1))
else
  # Chaque département voit le filtre ; il n'affiche que les tâches de ses groupes
  for g in approvisionnement qualite production commercial logistique finance; do
    autoriser $g 5 "$FILTRE" '"READ"'
  done
fi

echo "== Contrôle"
for g in approvisionnement qualite production commercial logistique finance; do
  printf '  %-18s %s membre(s)\n' "$g" "$(curl -s "$R/user/count?memberOfGroup=$g" | sed 's/[^0-9]//g')"
done

if [ "$ERREURS" -gt 0 ]; then
  echo "$ERREURS erreur(s) : voir les messages ci-dessus." >&2
  exit 1
fi
echo "Terminé."
