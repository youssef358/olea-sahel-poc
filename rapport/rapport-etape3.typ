// =====================================================================================
// Oléa Sahel, projet d'urbanisation du SI : dossier de l'étape 3 (orchestration avec Camunda)
// Compilation : typst compile rapport/rapport-etape3.typ   (depuis la racine du dépôt)
// La mise en page reprend celle du dossier de l'étape 2 : police Libertinus Serif, titres de
// chapitre « N | Titre » avec la barre dorée, en-tête courant, légendes « Tableau x.y – ».
// =====================================================================================

// ---------- Couleurs de la charte (relevées dans le dossier de l'étape 2) ----------
#let olive-fonce = rgb("#2f3b1c")
#let olive = rgb("#4e6324")
#let dore = rgb("#c9a227")
#let vert-clair = rgb("#e2efda")
#let jaune-clair = rgb("#fbf3d5")
#let bleu-clair = rgb("#e3ecf5")
#let gris-clair = rgb("#f1f1ee")

// ---------- Texte et paragraphes ----------
#set document(title: [Projet d'urbanisation du SI – Étape 3], author: "Groupe 5")
#set text(font: "Libertinus Serif", size: 10.9pt, lang: "fr", region: "FR")
#set par(justify: true, leading: 0.65em, spacing: 0.65em, first-line-indent: (amount: 1.2em, all: true))
#set list(marker: [—], indent: 0.6em, body-indent: 0.6em)
#set enum(indent: 0.6em)
#show raw: set text(font: ("Cascadia Mono", "Consolas"))
#show raw.where(block: false): set text(size: 1.05em)

// ---------- Page : en-tête courant (absent des pages de début de chapitre) et numéro centré ----------
#set page(
  paper: "a4",
  margin: (x: 23mm, top: 25mm, bottom: 24mm),
  header: context {
    let p = here().page()
    let debut-chapitre = query(heading.where(level: 1)).any(h => h.location().page() == p)
    if p > 1 and not debut-chapitre {
      set text(size: 10pt, fill: olive)
      grid(columns: (1fr, auto), [Oléa Sahel – Urbanisation du SI], [Étape 3])
      v(-6pt)
      line(length: 100%, stroke: 0.4pt + olive)
    }
  },
  footer: context {
    if here().page() > 1 { align(center, counter(page).display()) }
  },
)

// ---------- Titres ----------
#set heading(numbering: "1.1")
#show heading.where(level: 1): it => {
  pagebreak(weak: true)
  // Les tableaux et figures sont numérotés par chapitre (Tableau 4.1, Figure 4.2...)
  counter(figure.where(kind: table)).update(0)
  counter(figure.where(kind: image)).update(0)
  v(6mm)
  block(below: 10mm, sticky: true, {
    set par(justify: false, first-line-indent: 0pt, leading: 0.5em)
    set text(size: 24.8pt, weight: "bold", fill: olive-fonce)
    if it.numbering != none {
      counter(heading).display("1")
      h(0.3em)
      text(fill: dore)[|]
      h(0.3em)
    }
    it.body
  })
}
#show heading.where(level: 2): it => block(above: 1.4em, below: 0.9em, sticky: true, {
  set par(justify: false, first-line-indent: 0pt)
  set text(size: 14.3pt, weight: "bold", fill: olive)
  if it.numbering != none { counter(heading).display("1.1"); h(1.1em) }
  it.body
})

// ---------- Figures et tableaux : numérotation par chapitre, légende « Tableau 4.1 – ... » ----------
#let num-chapitre(..n) = numbering("1.1", counter(heading).get().first(), ..n)
#set figure(numbering: num-chapitre, gap: 7pt)
#show figure.where(kind: table): set figure(supplement: [Tableau])
#show figure.where(kind: image): set figure(supplement: [Figure])
#set figure.caption(separator: [ – ])
#show figure.caption: it => context {
  set text(size: 10pt)
  set par(justify: false, first-line-indent: 0pt)
  text(fill: olive, weight: "bold")[#it.supplement #it.counter.display(it.numbering)]
  it.separator
  it.body
}
#show figure: set block(above: 12pt, below: 14pt)
#show figure: set par(first-line-indent: 0pt, justify: false)

// Tableaux : en-tête vert clair, filets en haut, sous l'en-tête et en bas, texte en 10 pt
#set table(stroke: none, inset: (x: 5pt, y: 3.6pt), align: left + top,
  fill: (x, y) => if y == 0 { vert-clair })
#show table: set text(size: 10pt)
#show table: set par(justify: false, first-line-indent: 0pt, leading: 0.5em)
#show table.cell.where(y: 0): set text(weight: "bold")
#show table.cell: set text(hyphenate: true)

// Les premières cellules (autant que de colonnes) forment l'en-tête du tableau
#let tableau(colonnes, ..cellules) = {
  let n = colonnes.len()
  let c = cellules.pos()
  table(
    columns: colonnes,
    table.hline(stroke: 0.5pt + olive),
    table.header(..c.slice(0, n)),
    table.hline(stroke: 0.8pt + olive-fonce),
    ..c.slice(n),
    table.hline(stroke: 0.8pt + olive-fonce),
  )
}

// Capture d'écran (1400 × 860 px par défaut) avec une bordure fine. « lignes » garde le haut de
// l'image, en pixels : l'image reçoit sa hauteur réelle, puis le cadre coupe ce qui dépasse.
// « flottant » : la capture va en haut de la page suivante si elle ne tient pas, et le texte qui suit
// remplit la page en cours.
#let capture(fichier, legende, lignes: none, px: (1400, 860), largeur: 152mm, bordure: true, flottant: false) = {
  let hauteur = largeur * px.at(1) / px.at(0)
  let visible = if lignes == none { hauteur } else { largeur * lignes / px.at(0) }
  figure(
    placement: if flottant { top } else { none },
    box(width: largeur, height: visible, clip: true,
      stroke: if bordure { 0.5pt + luma(170) } else { none },
      image(fichier, width: largeur, height: hauteur)),
    caption: legende,
  )
}

// Extrait de fichier texte (journal, CSV) présenté comme une figure
#let extrait(fichier, legende, taille: 7.4pt) = figure(kind: image,
  block(width: 100%, fill: luma(248), stroke: 0.5pt + luma(190), inset: 7pt, radius: 2pt, {
    set par(justify: false, first-line-indent: 0pt)
    set align(left)
    text(size: taille, raw(read(fichier), block: true))
  }),
  caption: legende,
)

// Page à l'italienne pour un schéma large : l'en-tête et le numéro de page tournés sur les côtés,
// comme dans le dossier de l'étape 2
// L'en-tête est composé à plat (178 mm de long), puis tourné d'un quart de tour autour de son centre,
// placé à 13 mm du bord droit ; le numéro de page est tourné de même à 13 mm du bord gauche.
#let page-paysage(contenu) = page(flipped: true, margin: (x: 21mm, y: 16mm), header: none, footer: none,
  background: context {
    let entete = box(width: 178mm, {
      set text(size: 10pt, fill: olive)
      grid(columns: (1fr, auto), [Oléa Sahel – Urbanisation du SI], [Étape 3])
      v(-6pt)
      line(length: 100%, stroke: 0.4pt + olive)
    })
    place(center + horizon, dx: 297mm / 2 - 14mm, rotate(90deg, entete))
    place(center + horizon, dx: -(297mm / 2 - 13mm), rotate(90deg, counter(page).display()))
  },
  align(center + horizon, contenu))

// =====================================================================================
// Page de titre
// =====================================================================================
#page(margin: (x: 30mm, top: 20mm, bottom: 24mm))[
  #set par(first-line-indent: 0pt, justify: false)
  #align(center)[
    #text(size: 10.5pt)[Institut National des Sciences Appliquées et de Technologie (INSAT)] \
    #text(size: 9.2pt)[Module : Urbanisation des Systèmes d'Information]
    #v(22mm)
    #image("figures/logo-olea-sahel.png", width: 108mm)
    #v(16mm)
    #line(length: 100%, stroke: 0.5pt + luma(150))
    #v(5mm)
    #text(size: 22pt, weight: "bold", fill: olive-fonce)[Projet d'urbanisation du SI]
    #v(1mm)
    #text(size: 15pt, fill: olive)[Étape 3 : orchestration des processus \ avec Camunda]
    #v(5mm)
    #line(length: 100%, stroke: 0.8pt + dore)
    #v(7mm)
    #text(size: 10.5pt, style: "italic")[« De l'olive à la bouteille, en toute traçabilité. »]
  ]
  #v(1fr)
  #align(center, grid(columns: 2, column-gutter: 12pt, row-gutter: 7pt, align: left,
    [Groupe :], emph[Groupe 5],
    [Année universitaire :], [2026 – 2027]))
  #v(18mm)
]

// =====================================================================================
// Tables
// =====================================================================================
#show outline.entry.where(level: 1): it => {
  set block(above: 0.85em)
  set text(weight: "bold")
  link(it.element.location(), it.indented(it.prefix(), [#it.body() #h(1fr) #it.page()]))
}
#outline(title: [Table des matières], depth: 2, indent: auto)

#[
  // Table des figures : numéro du chapitre et de la figure, comme à l'étape 2
  #show outline.entry: it => {
    let loc = it.element.location()
    let n = numbering("1.1", counter(heading).at(loc).first(), ..it.element.counter.at(loc))
    link(loc, it.indented(n, it.inner()))
  }
  #outline(title: [Table des figures], target: figure.where(kind: image))
]

#[
  #show outline.entry: it => {
    let loc = it.element.location()
    let n = numbering("1.1", counter(heading).at(loc).first(), ..it.element.counter.at(loc))
    link(loc, it.indented(n, it.inner()))
  }
  #outline(title: [Liste des tableaux], target: figure.where(kind: table))
]

// =====================================================================================
= Intro
// =====================================================================================

Le dossier de l'étape 2 a dessiné l'architecture cible d'Oléa Sahel et l'a validée en partie par une preuve de concept : deux ESB Mule et sept services, appelés par un script. Les processus P1 et P2 n'existaient que sous forme de vues (04 et 05). L'étape 3 les rend exécutables.

Le moteur de workflow Camunda 7 exécute maintenant les deux processus. Chaque tâche humaine arrive dans la liste de tâches du département concerné. Chaque tâche automatique appelle un service des ESB, toujours à travers la passerelle Kong. Les ESB passent de sept à neuf services avec Expéditions et Paiements, et les écritures arrivent dans Sage 100 par ses fichiers d'import habituels.

Les résultats attendus restent ceux de l'étape 2. Le tableau indique, pour chacun, ce que l'étape 3 permet de vérifier :

#figure(
  tableau((1.35fr, 0.8fr, 0.75fr, 2fr),
    [Objectif], [Aujourd'hui], [Cible], [Ce que l'étape 3 vérifie],
    [Historique complet d'un lot], [2 à 3 jours], [moins d'1 heure], [Durée de l'appel de traçabilité, à travers Kong],
    [Paiement d'un agriculteur], [21 jours], [7 jours], [Durée de P1, de l'arrivée au moulin au virement émis],
    [Traitement d'une commande export], [12 jours], [5 jours], [Durée de P2, de la commande à l'encaissement],
    [Double saisie agriculteurs, clients, lots], [3 à 4 copies], [aucune], [Chaque donnée saisie une seule fois, puis relue par les services],
    [Habitudes RH et Finance], [–], [préservées], [Sage reçoit ses fichiers d'import ; la paie ne change pas],
  ),
  caption: [Résultats attendus et vérification à l'étape 3],
)

Les deux processus ont été exécutés par tous leurs chemins : sept scénarios scriptés, puis un passage complet à la main dans la Tasklist par les utilisateurs des départements. Les étapes automatiques prennent moins d'une seconde par instance. La traçabilité d'une facture répond en 32 ms à travers Kong. Une panne de l'ESB amont devient un incident visible, repris sans perte.

Le chapitre 2 rappelle le point de départ. Les chapitres 3 à 8 décrivent ce qui a été construit : la plateforme, les deux processus, les règles métier, les ESB et la passerelle. Le chapitre 9 suit l'histoire de Salah et de l'importateur, le chapitre 10 donne les mesures. Le chapitre 11 présente la répartition du travail et le chapitre 12 les limites et la suite.

// =====================================================================================
= Point de départ
// =====================================================================================

L'étape 2 a laissé une preuve de concept qui fonctionne :

- deux ESB Mule, l'amont (port 8091) et l'aval (port 8092), chacun seul propriétaire de sa base ;
- sept services : Agriculteurs, Apports, Analyses et Lots côté amont ; Clients, Commandes et Factures côté aval ;
- un contrat RAML par ESB et un fichier de types partagés, `oleasahel-types.raml`, qui porte le vocabulaire commun ;
- un script, `demo.sh`, qui appelait directement les ports des ESB et remontait d'une facture aux trois agriculteurs d'un lot en un seul appel.

Il manquait le chef d'orchestre. Le script jouait le rôle de tous les départements, aucune tâche n'arrivait chez une personne et les services Expéditions et Paiements n'existaient pas. La passerelle API était conçue (vues 07 et 09) mais absente : quiconque connaissait le port d'un ESB pouvait l'appeler. La section « Suite du projet » de l'étape 2 fixait cinq travaux. Le tableau montre où en est chacun.

#figure(
  tableau((2.2fr, 2.6fr, 0.7fr),
    [Travail prévu à l'étape 2], [Réponse de l'étape 3], [Chapitres],
    [Modéliser P1 et P2 en BPMN dans Camunda], [Fait : deux processus exécutables dans une seule application Camunda 7], [3, 4, 5],
    [Faire appeler les services par les tâches du workflow, y compris Expéditions et Paiements], [Fait : quinze tâches de service, neuf services], [4, 5, 7],
    [Placer la passerelle API devant les deux ESB], [Fait : Kong, clé obligatoire, droits par groupe, journal des appels], [8],
    [Ajouter le broker de messages entre les deux domaines], [Reporté à l'étape 4 ; un message interne à Camunda relie P1 et P2 en attendant], [5, 12],
    [Mesurer les workflows par rapport aux cibles], [Fait pour la part du système ; la part humaine reste à mesurer en campagne], [10],
  ),
  caption: [Suite du projet prévue à l'étape 2 et réponse de l'étape 3],
)

Le cadre ne change pas. Les quatre principes de l'étape 2 sont cités par leur numéro :

+ une donnée, une seule source de référence ;
+ un vocabulaire métier commun à toute l'entreprise ;
+ les applications communiquent par services, jamais en lisant la base des autres ;
+ réutiliser l'existant avant de le remplacer.

Les contraintes restent les mêmes : garder Sage 100 et le logiciel de paie, tenir un budget limité (donc l'open source), et rester simple à exploiter pour une DSI de trois personnes.

// =====================================================================================
= La plateforme d'orchestration
// =====================================================================================

L'orchestration ajoute une couche au-dessus des ESB. Camunda décide de l'ordre des tâches et des conditions ; les ESB parlent le format des applications. C'est la répartition de l'étape 2 entre le « chef de chantier » et les « interprètes ».

== Pourquoi Camunda 7

La vue 09 plaçait déjà Camunda 7 sur un serveur Tomcat. Ce choix tient pour cinq raisons :

- il est open source (édition Community), ce qui respecte la contrainte de budget ;
- il tient dans un seul serveur Tomcat avec un fichier WAR : la DSI de trois personnes l'exploite comme les ESB. Camunda 8 demande une grappe de serveurs (Zeebe, Elasticsearch), trop lourde ici ;
- il exécute les normes BPMN 2.0 et DMN : les diagrammes des vues 04 et 05 deviennent exécutables sans changer de notation, et le métier relit les mêmes schémas ;
- il fournit les écrans : la Tasklist pour les tâches des personnes, Cockpit pour le suivi et les incidents, Admin pour les utilisateurs. Aucun écran n'est à développer ;
- c'est la plateforme du TP3, déjà pratiquée par l'équipe.

La version installée est Camunda 7.18 (Tomcat 9.0.58) sur Java 17. L'historique est réglé au niveau complet (`full`) : chaque activité garde sa date de début et de fin, ce qui sert aux mesures du chapitre 10.

== L'application de processus

Un seul projet Maven, `camunda/oleasahel-processus`, produit un seul fichier WAR. Il contient tout ce que Camunda exécute pour Oléa Sahel :

#figure(
  tableau((1.15fr, 1.9fr, 2.2fr),
    [Élément], [Fichier], [Rôle],
    [Processus P1], [`p1-apports.bpmn`], [Réception et paiement des apports (vue 04)],
    [Processus P2], [`p2-commande.bpmn`], [Traitement d'une commande export (vue 05)],
    [Table de décision], [`classer-echantillon.dmn`], [Classement de l'échantillon (chapitre 6)],
    [Formulaires], [13 fichiers `forms/*.html`], [Un par tâche humaine et par démarrage de processus],
    [Application], [`OleaSahelApplication`], [Déclare l'application et déploie les ressources],
    [Configuration], [`ConfigurationPasserelle`, `oleasahel.properties`], [Adresse de Kong, clé du consommateur, délai de relance de P2],
    [Événement], [`SignalerLotDisponible`], [Message « Lot disponible » de P1 vers P2 (section 5.3)],
    [Tests], [`ClasserEchantillonTest`, `DeploiementProcessusTest`], [13 tests automatiques, tous réussis (`mvnw test`)],
  ),
  caption: [Contenu de l'application de processus],
)

Le déploiement consiste à copier le WAR dans le dossier `webapps` de Tomcat. Camunda le détecte et déploie les deux processus et la table : Cockpit les affiche aussitôt. Une nouvelle version d'un processus est un nouveau WAR ; les instances déjà lancées finissent sur leur version.

L'adresse de Kong et la clé ne sont écrites dans aucun diagramme. Au démarrage de chaque instance, `ConfigurationPasserelle` lit `oleasahel.properties` et donne à l'instance deux variables, `apiBase` et `apiKey`. Une variable d'environnement les remplace sans reconstruire le WAR. Changer l'adresse de la passerelle revient donc à changer une ligne, pas quinze tâches.

== Les départements dans Camunda : groupes, utilisateurs et droits

Chaque département devient un groupe Camunda qui porte le nom de son couloir BPMN. Chaque rôle devient un utilisateur.

#figure(
  tableau((1.4fr, 1.55fr, 2.15fr, 0.85fr),
    [Groupe], [Couloir BPMN], [Utilisateurs (rôle)], [Démarre],
    [`approvisionnement`], [Approvisionnement agricole], [`agent.reception`, `resp.appro`], [P1],
    [`qualite`], [Qualité & Laboratoire], [`technicien.labo`, `resp.qualite`], [–],
    [`production`], [Production (Huilerie)], [`chef.production`], [–],
    [`commercial`], [Commercial & Export], [`charge.export`], [P2],
    [`logistique`], [Logistique & Conditionnement], [`agent.logistique`, `declarant.douane`], [–],
    [`finance`], [Finance & Comptabilité], [`comptable.fournisseurs`, `comptable.clients`], [–],
    [`camunda-admin`], [(administration du SI)], [`admin.si`], [Cockpit, Admin],
  ),
  caption: [Groupes et utilisateurs créés dans Camunda],
)

Une tâche est proposée à un groupe (`candidateGroups`), jamais à une personne fixe. En pleine campagne, n'importe quel agent du département peut la prendre, et une absence ne bloque rien. Les droits suivent les rôles : chaque département accède à la Tasklist et lit les deux processus ; seul l'Approvisionnement démarre P1 et seul le Commercial démarre P2. Un filtre partagé, « Tâches de mon département », montre à chacun les tâches de ses groupes (figures 4.2 et 9.1).

Le script `camunda/setup-users.sh` crée les groupes, les onze utilisateurs, les droits et le filtre par l'API REST de Camunda. On peut le relancer sans créer de doublon. Les mots de passe de test sont dans le README, marqués comme tels.

== La chaîne des appels

#figure(
  {
    // Schéma dessiné en Typst : une boîte par couche, de gauche à droite
    let boite(titre, corps, fond) = box(width: 100%, inset: (x: 4pt, y: 6pt), radius: 3pt,
      stroke: 0.6pt + olive, fill: fond, {
        set par(justify: false, first-line-indent: 0pt, leading: 0.42em)
        set text(size: 8.2pt)
        align(center)[#text(weight: "bold", size: 9pt)[#titre] \ #corps]
      })
    let fleche = text(size: 15pt, fill: olive, sym.arrow.r)
    let route(r) = stack(spacing: 2pt, text(size: 6.8pt, fill: olive, raw(r)), fleche)
    grid(
      columns: (1fr, auto, 1.1fr, auto, 1fr, auto, 1.35fr, auto, 1.05fr),
      column-gutter: 3pt, row-gutter: 10pt, align: center + horizon,
      grid.cell(rowspan: 2, boite([Navigateur], [Tasklist et Cockpit \ six départements], white)),
      grid.cell(rowspan: 2, fleche),
      grid.cell(rowspan: 2, boite([Camunda 7], [Tomcat, port 8080 \ P1, P2, table DMN \ 15 tâches de service], vert-clair)),
      grid.cell(rowspan: 2, fleche),
      grid.cell(rowspan: 2, boite([Kong], [port 8000 \ clé, groupe, limite de débit, journal], jaune-clair)),
      route("/api/amont"),
      boite([ESB amont], [port 8091 \ Agriculteurs, Apports, Analyses, Lots], bleu-clair),
      fleche,
      boite([Données amont], [base H2 \ formats PesagePro et LaboNote], gris-clair),
      route("/api/aval"),
      boite([ESB aval], [port 8092 \ Clients, Commandes, Factures, Expéditions, Paiements], bleu-clair),
      fleche,
      boite([Données aval], [base H2 \ fichiers d'import Sage 100], gris-clair),
    )
  },
  kind: image,
  caption: [Chaîne des appels de l'étape 3 : Camunda n'appelle les ESB qu'à travers Kong],
)

Camunda n'appelle jamais le port d'un ESB et ne lit aucune base (principe 3). Chaque tâche de service est un connecteur HTTP de Camunda dont l'adresse commence par `${apiBase}`, l'adresse de Kong, et qui porte la clé dans l'en-tête `apikey`. Kong vérifie la clé et le groupe, puis transmet à l'ESB du domaine, qui seul touche sa base ou l'application conservée.

Trois règles de fiabilité s'appliquent à toutes les tâches de service :

- elles sont asynchrones (`asyncBefore`) : la personne qui termine sa tâche n'attend pas l'appel suivant, et l'étape est enregistrée dans la base du moteur avant l'appel ;
- une réponse hors 2xx lève une erreur. Camunda fait trois essais à 10 s d'intervalle (`R3/PT10S`, la stratégie « 3 essais » de l'étape 2), puis ouvre un incident visible dans Cockpit. Une fois la cause réglée, « Retry » reprend l'instance là où elle s'était arrêtée (section 10.4) ;
- les réponses métier ne sont pas des erreurs. Un CIN inconnu (liste vide), l'absence de lot ou un certificat non conforme sont des réponses normales : une passerelle du processus choisit le chemin.

// =====================================================================================
= P1 exécutable : réception et paiement des apports
// =====================================================================================

== Le modèle BPMN

P1 reprend la vue 04 : quatre couloirs (Approvisionnement agricole, Qualité & Laboratoire, Production (Huilerie), Finance & Comptabilité), les mêmes tâches et les mêmes décisions. L'exécution ajoute trois choses. Chaque tâche humaine est suivie de la tâche de service qui enregistre son résultat dans l'ESB. Le classement de l'échantillon devient une tâche de règle métier (chapitre 6). Une passerelle parallèle lance en même temps l'affectation au lot et le paiement.

Le modèle compte 6 tâches humaines, 7 tâches de service, 1 règle DMN, 1 événement de message et 3 fins : apport refusé, apport affecté à un lot, agriculteur payé. La figure 4.1 le montre tel que Camunda l'exécute.


== Tâches, services et appels

Le tableau relie chaque élément du modèle à son couloir et au service qu'il appelle. Toutes les adresses commencent par celle de Kong (`http://localhost:8000/api`).

#figure(
  tableau((2.05fr, 1.15fr, 0.95fr, 2.75fr),
    [Élément de P1], [Couloir], [Type], [Service et appel à travers Kong],
    [Un agriculteur arrive au moulin], [Approvisionnement], [démarrage], [Formulaire : CIN de l'agriculteur],
    [Identifier l'agriculteur], [Approvisionnement], [service], [Agriculteurs : `GET /amont/agriculteurs?cin=`],
    [Enregistrer le nouvel agriculteur], [Approvisionnement], [humaine], [–],
    [Créer la fiche agriculteur], [Approvisionnement], [service], [Agriculteurs : `POST /amont/agriculteurs`],
    [Peser l'apport], [Approvisionnement], [humaine], [–],
    [Enregistrer la pesée (format PesagePro)], [Approvisionnement], [service], [Apports : `POST /amont/apports/import-pesagepro`],
    [Prélever et analyser un échantillon], [Qualité], [humaine], [–],
    [Classer l'échantillon], [Qualité], [règle DMN], [Table `classer-echantillon` (dans Camunda)],
    [Enregistrer le résultat d'analyse], [Qualité], [service], [Analyses : `PUT /amont/apports/{id}/analyse`],
    [Refuser l'apport et informer l'agriculteur], [Approvisionnement], [humaine], [–],
    [Consulter le lot d'affectation], [Production], [service], [Lots : `GET /amont/lots/{id}`],
    [Affecter l'apport à un lot], [Production], [humaine], [–],
    [Lot disponible signalé], [Production], [message], [Message `LotDisponible` vers P2 (dans Camunda)],
    [Calculer le montant dû (bon d'achat)], [Approvisionnement], [service], [Apports : `POST /amont/apports/{id}/bon-achat`],
    [Valider le bon d'achat], [Finance], [humaine], [–],
    [Payer l'agriculteur (virement, export Sage)], [Finance], [service], [Paiements : `POST /aval/paiements`],
  ),
  caption: [P1 : élément, couloir, type et service appelé],
)

#page-paysage(capture("figures/p1-bpmn.svg", px: (2788, 750), largeur: 255mm, bordure: false)[Processus P1 exécutable, réception et paiement des apports d'olives (`p1-apports.bpmn`)])

Toutes les tâches de service de P1 appellent l'ESB amont, sauf le paiement. Le virement relève de la Finance, donc du domaine aval : c'est le seul point où P1 touche l'aval, et il passe lui aussi par Kong.

== Les formulaires

Chaque tâche humaine a son formulaire HTML, intégré au WAR et affiché par la Tasklist. Une règle guide leur conception : un formulaire affiche en lecture seule ce qui est déjà connu et ne demande que la donnée nouvelle. Sur les 54 champs des formulaires de P1 et P2, 30 sont seulement affichés ; ils viennent des étapes précédentes ou des ESB.

#capture("figures/tl-p1-analyse.png", lignes: 580)[Tasklist : le technicien de laboratoire saisit l'acidité et les défauts ; l'apport est repris de la pesée]

Le CIN est tapé une seule fois, à l'arrivée. La fiche de l'agriculteur est remplie une seule fois dans sa vie : les apports suivants la retrouvent par le CIN. La pesée demande le numéro du bon et le poids net. L'analyse demande l'acidité et les défauts visibles (figure 4.2). Le bon d'achat montre le montant calculé par l'ESB : le comptable vérifie et autorise, il ne recalcule rien.

== Les décisions et la branche parallèle

#figure(
  tableau((1.45fr, 1.75fr, 2.6fr),
    [Décision de la vue 04], [Condition dans P1], [Suite],
    [L'agriculteur est-il connu ?], [`${agriculteurConnu}`, résultat de la recherche par CIN], [Oui : pesée. Non : enregistrement, puis création de la fiche, puis pesée],
    [Conforme, déclassé ou refusé ?], [`${statutAnalyse}`, résultat de la table DMN], [Conforme ou déclassé : affectation au lot et paiement, en parallèle. Refusé : avis à l'agriculteur, fin],
  ),
  caption: [Décisions de P1 et conditions exécutées],
)

Quand l'apport est accepté, deux branches partent en même temps. La Production consulte le lot proposé par l'ESB et confirme la cuve. L'Approvisionnement fait calculer le montant, puis la Finance valide le bon et déclenche le virement. Le paiement n'attend plus l'affectation au lot : c'est une des attentes qui faisaient les 21 jours.

Un apport déclassé rejoint un lot d'huile lampante et le prix du kilo de cette catégorie s'applique : 0,950 TND au lieu de 1,900 (extra vierge) ou 2,400 (extra vierge bio). À la fin de la branche Production, P1 envoie le message « Lot disponible », qui peut réveiller une commande en attente dans P2 (section 5.3).

// =====================================================================================
= P2 exécutable : traitement d'une commande export
// =====================================================================================

== Le modèle BPMN

P2 reprend la vue 05 avec ses cinq couloirs : Commercial & Export, Production (Huilerie), Qualité & Laboratoire, Logistique & Conditionnement, Finance & Comptabilité. Il compte 5 tâches humaines, 8 tâches de service, deux boucles, un minuteur et un message. La figure 5.1 le montre tel que Camunda l'exécute.


== Tâches, services et appels

#figure(
  tableau((2.05fr, 1.1fr, 0.95fr, 2.8fr),
    [Élément de P2], [Couloir], [Type], [Service et appel à travers Kong],
    [Commande reçue d'un client], [Commercial], [démarrage], [Formulaire ; liste des clients : `GET /aval/clients`],
    [Enregistrer et confirmer la commande], [Commercial], [service], [Commandes : `POST /aval/commandes?reserver=false`],
    [Réserver un lot d'huile disponible], [Production], [service], [Commandes, puis Lots de l'amont : `POST /aval/commandes/{id}/reservation`],
    [Planifier une production et informer le client du délai], [Production], [humaine], [–],
    [Délai de relance écoulé], [Production], [minuteur], [`${delaiRelance}` : P1D en exploitation, PT1M en démonstration],
    [Lot disponible (message de P1)], [Production], [message], [Message `LotDisponible` de P1, même catégorie d'huile],
    [Délivrer le certificat d'analyse du lot], [Qualité], [service], [Lots : `GET /amont/lots/{id}/certificat`],
    [Signer le certificat d'analyse], [Qualité], [humaine], [–],
    [Libérer le lot et l'exclure], [Production], [service], [Lots : `DELETE /amont/lots/{id}/reservation`],
    [Conditionner et préparer l'expédition], [Logistique], [humaine], [–],
    [Établir la liste de colisage], [Logistique], [service], [Expéditions : `POST /aval/expeditions`],
    [Accomplir les formalités douanières], [Logistique], [humaine], [–],
    [Enregistrer la déclaration d'exportation], [Logistique], [service], [Expéditions : `PUT /aval/expeditions/{id}/declaration`],
    [Émettre la facture (export Sage)], [Finance], [service], [Factures : `POST /aval/factures`],
    [Encaisser le paiement], [Finance], [humaine], [–],
    [Enregistrer l'encaissement (export Sage)], [Finance], [service], [Paiements : `POST /aval/paiements`],
  ),
  caption: [P2 : élément, couloir, type et service appelé],
)

#page-paysage(capture("figures/p2-bpmn.svg", px: (2488, 965), largeur: 255mm, bordure: false)[Processus P2 exécutable, traitement d'une commande export (`p2-commande.bpmn`)])

La commande est d'abord enregistrée sans lot (`reserver=false`), puis la réservation est demandée à part. Les boucles peuvent ainsi retenter la réservation sans créer une seconde commande. Les lots déjà refusés sont passés dans la demande de réservation pour que l'aval ne les propose plus.

La commande suit un cycle de statuts dans l'ESB aval : ENREGISTREE, puis CONFIRMEE quand un lot est réservé (ou EN_ATTENTE_PRODUCTION), EXPEDIEE après la déclaration d'exportation, FACTUREE, puis PAYEE.

== Les deux boucles et le minuteur

*Pas de lot disponible.* Si aucun lot de la catégorie ne couvre la quantité, la commande passe en attente de production dans l'ESB aval et la Production reçoit la tâche « Planifier une production et informer le client du délai ». Le processus attend ensuite à une passerelle à base d'événements, et le premier des deux événements l'emporte :

- le minuteur « Délai de relance écoulé » : un jour en exploitation, une minute en démonstration (`oleasahel.properties`) ;
- le message « Lot disponible », envoyé par P1 quand un apport rejoint un lot de la même catégorie. La classe `SignalerLotDisponible` réveille toutes les commandes en attente de cette catégorie.

Dans les deux cas, la réservation est retentée. Une commande en attente n'est ni perdue ni oubliée : c'est le moteur qui s'en souvient, plus une personne. Dans le scénario 6, le minuteur a relancé la réservation sans succès, puis un apport bio de Salma Jemli dans P1 a réveillé la commande : elle a réservé le nouveau lot `LOT-2026-EEE6` et a suivi le reste du parcours jusqu'au paiement.

*Certificat non conforme.* L'ESB amont établit le certificat du lot : l'acidité maximale de ses apports, comparée à la limite de sa catégorie (0,8 pour l'extra vierge et le bio, 3,3 pour la lampante). Le responsable qualité lit l'avis et signe, ou refuse (figure 5.2). En cas de refus, « Libérer le lot et l'exclure » rend le lot au stock et l'ajoute aux lots exclus, puis la réservation repart sans lui. Dans le scénario 5, le lot `LOT-2026-003` a été refusé (acidité 0,95 au-dessus de 0,8), le lot `LOT-2026-002` (0,6) a été réservé, signé, expédié et payé.

Ces deux boucles justifiaient un moteur de workflow dès l'étape 2. Une commande peut rester ouverte plusieurs jours ; il faut se souvenir de l'endroit où elle en est et la relancer au bon moment, ce qu'un simple enchaînement d'appels ne sait pas faire.

== Les formulaires

Le formulaire de démarrage propose la liste des clients lue dans l'ESB aval à travers Kong : le chargé de clientèle choisit un client, il ne le ressaisit pas (principe 1). Il ajoute la catégorie d'huile et la quantité.

#capture("figures/tl-p2-certificat.png", lignes: 765, flottant: true)[Tasklist : le responsable qualité lit le certificat calculé par l'ESB amont, puis signe ou refuse]

Les autres formulaires suivent la même règle que ceux de P1. Le certificat affiche le lot, le nombre d'apports, l'acidité maximale, la limite et l'avis de l'ESB ; seule la décision est à choisir. Le conditionnement demande le type d'emballage, le nombre de colis et le poids brut. La douane demande le numéro de déclaration donné par le portail. L'encaissement affiche la facture, le montant et la devise, et demande la référence de l'avis de la banque et le montant reçu.

// =====================================================================================
// Les captures flottantes du chapitre précédent sont placées avant de changer de chapitre
#place.flush()
= Règles métier en DMN
// =====================================================================================

== La table « Classer l'échantillon »

Avant, le classement d'un échantillon était dans la tête du technicien et sur le bulletin papier. La table de décision `classer-echantillon.dmn` l'écrit noir sur blanc. Elle prend deux entrées, l'acidité libre (en % d'acide oléique) et la présence de défauts visibles, et rend deux sorties : le statut de l'apport et le motif à communiquer.

#figure(
  tableau((0.35fr, 1.3fr, 0.85fr, 0.95fr, 2.75fr),
    [N°], [Acidité], [Défauts visibles], [Statut], [Motif],
    [1], [> 3,3], [–], [REFUSE], [Acidité supérieure à 3,3 % : olives impropres à la trituration],
    [2], [de 0,8 exclu à 3,3], [oui], [REFUSE], [Défauts visibles et acidité supérieure à 0,8 %],
    [3], [de 0,8 exclu à 3,3], [non], [DECLASSE], [Acidité entre 0,8 % et 3,3 % : huile lampante, prix réduit],
    [4], [≤ 0,8], [oui], [DECLASSE], [Défauts visibles (olives abîmées) : huile lampante, prix réduit],
    [5], [≤ 0,8], [non], [CONFORME], [Acidité d'au plus 0,8 % sans défaut : extra vierge],
  ),
  caption: [Règles de la table « Classer l'échantillon » (politique UNIQUE)],
)

La politique UNIQUE impose qu'une seule règle s'applique à chaque échantillon : aucun cas n'est oublié, aucun n'est ambigu. Le seuil de 0,8 est la limite de l'huile extra vierge. Au-delà de 3,3, l'huile ne pourrait pas être raffinée à un coût acceptable. Chaque règle porte une annotation qui explique son pourquoi, lisible par le responsable qualité dans Cockpit (figure 6.1).

== Le lien avec P1 et les tests

Dans P1, la tâche de règle métier « Classer l'échantillon » appelle la table avec les deux valeurs saisies par le technicien. Elle range le résultat dans `statutAnalyse` et `motifAnalyse`, que la passerelle suivante et le formulaire de refus utilisent. Changer un seuil revient à modifier la table, sans toucher au processus.

#capture("figures/cockpit-dmn.png", flottant: true)[Cockpit : la table « Classer l'échantillon » et ses 11 évaluations par les instances de P1]

La table est testée à deux niveaux. Le test `ClasserEchantillonTest` vérifie neuf cas qui couvrent les cinq règles et leurs bornes (0,8 ; 0,81 ; 3,3 ; 3,31), ainsi que la présence d'un motif. Les scénarios de démonstration l'ont ensuite fait tourner dans P1 : CONFORME pour Salah, DECLASSE pour Hedi Karray, REFUSE pour Fatma Trabelsi. Cockpit garde la trace de chaque évaluation, avec ses entrées et sa sortie.

// =====================================================================================
// Les captures flottantes du chapitre précédent sont placées avant de changer de chapitre
#place.flush()
= Évolutions des ESB
// =====================================================================================

Les deux processus ont demandé neuf nouvelles opérations et deux nouveaux paramètres. Les ESB passent de sept à neuf services et de 19 à 28 opérations.

#figure(
  tableau((1fr, 0.6fr, 2.6fr, 1.6fr),
    [Service], [ESB], [Opérations], [Étape],
    [Agriculteurs], [amont], [lister (filtre par CIN), créer, lire], [2 ; filtre par CIN à l'étape 3],
    [Apports], [amont], [créer, importer au format PesagePro, lire, bon d'achat], [2 ; bon d'achat à l'étape 3],
    [Analyses], [amont], [enregistrer le résultat et affecter l'apport à un lot], [2],
    [Lots], [amont], [lister, lire, réserver, libérer, certificat, traçabilité], [2 ; libération et certificat à l'étape 3],
    [Clients], [aval], [lister, créer, lire], [2],
    [Commandes], [aval], [enregistrer (avec ou sans lot), lire, réserver un lot], [2 ; réservation séparée à l'étape 3],
    [Factures], [aval], [émettre et exporter vers Sage, lire, traçabilité], [2 ; rejouable à l'étape 3],
    [*Expéditions*], [aval], [liste de colisage, lire, déclaration d'exportation], [*nouveau*],
    [*Paiements*], [aval], [virement à un agriculteur, encaissement d'un client, lire], [*nouveau*],
  ),
  caption: [Les neuf services de l'étape 3],
)

Le contrat passe d'abord. Chaque changement commence par le RAML de l'ESB (`amont.raml`, `aval.raml`), puis par le fichier de types partagés `oleasahel-types.raml`. Ce fichier existe dans les deux projets et reste identique dans les deux, ce qui a été vérifié en les comparant. Les nouveaux types gardent le vocabulaire commun (principe 2) : BonAchat, Certificat, Expedition, DeclarationExport, Paiement et leurs variantes.

== ESB amont : agriculteurs, bon d'achat, certificat, libération

#figure(
  tableau((2.1fr, 1.3fr, 2.8fr),
    [Opération], [Utilisée par], [Règle],
    [`GET /agriculteurs?cin=`], [P1, Identifier l'agriculteur], [Liste vide si le CIN est inconnu : réponse métier, pas une erreur],
    [`POST /apports/{id}/bon-achat`], [P1, Calculer le montant dû], [Montant = poids × prix du kilo de la catégorie du lot. Un seul bon par apport : 201, puis 200 et le même bon si la demande est rejouée. 409 si l'apport est refusé ou pas encore analysé],
    [`GET /lots/{id}/certificat`], [P2, Délivrer le certificat], [Acidité maximale des apports du lot, comparée à la limite de sa catégorie. 404 si le lot est inconnu],
    [`DELETE /lots/{id}/reservation`], [P2, Libérer le lot], [Le lot revient en stock ; rejouable. 409 si le lot est déjà expédié],
  ),
  caption: [Opérations ajoutées à l'ESB amont],
)

Les prix du kilo (2,400 TND pour l'extra vierge bio, 1,900 pour l'extra vierge, 0,950 pour la lampante) et les limites d'acidité des certificats sont dans le fichier de configuration de l'ESB, pas dans le code. Un changement de prix en cours de campagne ne demande aucun redéploiement des processus.

== ESB aval : commandes et expéditions

#figure(
  tableau((1.95fr, 1.3fr, 2.85fr),
    [Opération], [Utilisée par], [Règle],
    [`POST /commandes?reserver=false`], [P2, Enregistrer la commande], [La commande est enregistrée sans lot ; la réservation suit],
    [`POST /commandes/{id}/reservation`], [P2, Réserver un lot], [L'aval cherche un lot dans l'amont, sans les lots exclus, et le réserve. Sans lot : EN_ATTENTE_PRODUCTION. 503 si l'amont ne répond pas],
    [`POST /expeditions`], [P2, Liste de colisage], [Emballage, nombre de colis, poids brut, lot. Une expédition par commande (rejouable). 409 si la commande n'est pas confirmée],
    [`PUT /expeditions/{id}/declaration`], [P2, Déclaration d'exportation], [Le numéro du portail de la douane passe l'expédition à DEDOUANEE et la commande à EXPEDIEE. 409 si un autre numéro est déjà enregistré],
  ),
  caption: [Opérations ajoutées à l'ESB aval pour les commandes et les expéditions],
)

Le service Expéditions remplace l'échange actuel entre le CRM Export, la logistique et GestExpé, qui passait par e-mail et téléphone. Le numéro de lot voyage avec la liste de colisage : la chaîne d'identifiants de la vue 10 continue jusqu'au conteneur.

== ESB aval : paiements et exports vers Sage

Le service Paiements enregistre deux types de mouvements : le virement à un agriculteur, dont la référence est le bon d'achat, et l'encaissement d'un client, dont la référence est la facture. Pour un encaissement, l'aval vérifie la facture et le client, puis la commande passe à PAYEE.

Trois règles protègent l'argent :

- un paiement est rejouable sur le couple (type, référence) : un nouvel essai de Camunda ne paie jamais deux fois ;
- une référence déjà payée à un autre tiers est refusée (409) ;
- l'enregistrement, le changement de statut et le fichier pour Sage se font dans une même transaction : tout ou rien.

La facture suit les mêmes principes. Une commande confirmée ou expédiée est facturable ; une commande déjà facturée renvoie sa facture (200) sans second export. Sage 100 n'est pas modifié (contrainte) : l'aval dépose un fichier CSV au format d'import des écritures, que les comptables importent comme avant.

#figure(
  tableau((1.6fr, 1fr, 1.6fr, 1.6fr),
    [Opération], [Journal], [Débit], [Crédit],
    [Facture d'un client], [VTE], [411000 Clients], [706000 Ventes],
    [Achat d'olives à un agriculteur], [ACH], [601000 Achats], [401000 Fournisseurs],
    [Virement à l'agriculteur], [BQ], [401000 Fournisseurs], [512000 Banque],
    [Encaissement d'un client], [BQ], [512000 Banque], [411000 Clients],
  ),
  caption: [Écritures exportées vers Sage 100],
)

#extrait("figures/sage-virement-salah.csv", taille: 8.2pt)[Fichier d'import Sage du paiement de Salah : achat de 2~000~kg d'olives bio, puis virement de 4~800~TND]

// =====================================================================================
= La passerelle Kong
// =====================================================================================

Kong 3.9 (open source) est la porte unique des deux ESB, comme prévu dans les vues 07 et 09. Il tourne sans base de données : toute sa configuration est dans un seul fichier, `gateway/kong.yml`, versionné avec le reste et relu à chaque démarrage du conteneur. Pour une DSI de trois personnes, c'est un fichier à relire, pas un serveur de plus à administrer.

== Routes et consommateurs

#figure(
  tableau((1fr, 1.25fr, 3.1fr),
    [Route], [Cible], [Politiques],
    [`/api/amont/*`], [ESB amont (8091)], [Clé obligatoire ; groupe `interne` seulement : le domaine amont n'est pas exposé à l'extérieur],
    [`/api/aval/*`], [ESB aval (8092)], [Clé obligatoire ; groupes `interne`, `importateurs`, `formulaires` ; 10 appels par minute pour l'importateur ; CORS pour les formulaires de la Tasklist],
  ),
  caption: [Routes de Kong et politiques appliquées],
)

#figure(
  tableau((1.4fr, 1fr, 3fr),
    [Consommateur], [Groupe], [Usage],
    [`camunda`], [interne], [Toutes les tâches de service de P1 et P2],
    [`importateur-nordique`], [importateurs], [Exemple d'importateur qui lit le domaine aval],
    [`formulaires-tasklist`], [formulaires], [Liste des clients dans le formulaire de démarrage de P2],
  ),
  caption: [Consommateurs déclarés dans Kong],
)

Chaque consommateur a sa clé. Les clés du dépôt sont des clés de test, marquées comme telles ; en exploitation, elles viendraient d'un coffre de secrets.

== Ce que Kong refuse

Le script `demo.sh` vérifie chaque politique à travers Kong. Les réponses obtenues sont celles attendues :

#figure(
  tableau((2.3fr, 0.6fr, 2.4fr),
    [Appel], [Réponse], [Raison],
    [`GET /api/amont/lots` sans clé], [401], [Aucune clé : l'appel n'atteint pas l'ESB],
    [`GET /api/amont/lots`, clé de l'importateur], [403], [Le groupe `importateurs` n'a pas accès au domaine amont],
    [`GET /api/amont/lots`, clé de Camunda], [200], [Groupe `interne`],
    [Onze et douzième appels de l'importateur dans la même minute], [429], [Limite de 10 appels par minute],
    [Tout appel pendant l'arrêt de l'ESB amont], [502], [L'ESB ne répond pas ; Camunda réessaie, puis ouvre un incident],
  ),
  caption: [Réponses de Kong vérifiées par les scripts],
)

Les formulaires de la Tasklist lisent la liste des clients depuis le navigateur. Deux réglages le permettent : le plugin CORS de Kong accepte l'origine de Camunda, et la politique de sécurité des pages de Camunda autorise l'appel vers Kong. Ce second réglage est fait dans le serveur Tomcat, hors du dépôt ; le README le décrit.

== Le journal des appels

Le plugin `file-log` écrit chaque appel sur la sortie standard du conteneur : consommateur, méthode, adresse, statut et latences. La commande `docker logs oleasahel-kong` donne ainsi le journal de tous les échanges, utile comme preuve d'audit pour l'ISO 22000.

#extrait("figures/journal-kong.txt", taille: 7pt)[Extrait du journal de Kong : passage à la main de P1 puis de P2, panne de l'ESB amont (502), contrôles d'accès et limite de débit]

Le journal montre aussi le coût de la passerelle. Kong lui-même ajoute en moyenne 0,6 ms par appel ; le reste du temps est celui de l'ESB (section 10.3).

// =====================================================================================
= Le parcours de bout en bout
// =====================================================================================

L'étape 2 racontait une histoire imaginaire : Salah apporte ses olives, un importateur du nord de l'Europe commande de l'huile bio, et un auditeur remonte un an plus tard de la facture à Salah. À l'étape 3, cette histoire a été jouée pour de vrai : à la main dans la Tasklist, par les utilisateurs des départements, puis par le script `demo-camunda.sh`.

== Décembre : Salah apporte ses olives

Salah Mabrouk arrive au moulin avec 2~000~kg d'olives. L'agent de réception démarre P1 et tape son CIN. Le service Agriculteurs ne le connaît pas : la Tasklist propose « Enregistrer le nouvel agriculteur ». La fiche est créée une fois pour toutes dans le référentiel de l'amont (figure 9.1).

#capture("figures/tl-p1-enregistrer-agriculteur.png", lignes: 712)[Tasklist : le CIN inconnu mène à l'enregistrement de Salah, une seule fois]

L'agent pèse l'apport ; la pesée part vers l'ESB amont au format PesagePro, qui la traduit en Apport. Le technicien de laboratoire saisit 0,35 d'acidité sans défaut (figure 4.2) : la table DMN répond CONFORME. Deux branches partent alors en parallèle. Le chef de production confirme l'affectation au lot bio `LOT-2026-001` et la cuve. Le comptable fournisseurs trouve le bon d'achat déjà calculé : 2~000~kg à 2,400 TND, soit 4~800~TND (figure 9.2). Il valide : le virement est enregistré et le fichier d'import Sage est déposé (figure 7.1).

#capture("figures/tl-p1-bon-achat.png", lignes: 700, flottant: true)[Tasklist : le comptable fournisseurs valide le bon d'achat calculé par l'ESB amont]

Au lieu de passer par Excel, le papier et un fichier mensuel ressaisi dans Sage, le paiement de Salah suit l'analyse sans attente entre les départements.

== Quelques semaines plus tard : la commande de l'importateur

Nordisk Olivhandel AB, un importateur suédois, commande 500 litres d'extra vierge bio. Le chargé de clientèle export démarre P2 et choisit le client dans la liste lue à travers Kong (figure 9.3).

#capture("figures/tl-p2-commande.png", lignes: 470)[Tasklist : démarrage de P2 ; la liste des clients vient de l'ESB aval à travers Kong]

La commande est enregistrée, puis l'ESB aval réserve le lot `LOT-2026-001` auprès de l'amont : celui où se trouve l'apport de Salah, avec ceux de deux autres agriculteurs. L'ESB amont établit le certificat (acidité maximale 0,4, dans la limite de 0,8) et le responsable qualité le signe (figure 5.2). La logistique saisit le conditionnement et le numéro de la déclaration d'exportation. La facture de 6~000~EUR part vers Sage. À réception de l'avis de la banque, la comptable clients enregistre l'encaissement (figure 9.4) : la commande passe à PAYEE.

#capture("figures/tl-p2-encaissement.png", lignes: 690)[Tasklist : le comptable clients enregistre l'encaissement de la facture]

== Un an après : l'audit

Un auditeur Bio demande d'où vient l'huile de la facture. Un seul appel, `GET /aval/factures/{id}/tracabilite`, remonte de la facture à la commande, au lot, aux apports et aux trois agriculteurs : Mohamed Ben Salah, Salma Jemli et Salah Mabrouk. À travers Kong, il répond en 32 ms (médiane de 20 appels). Ce qui prenait deux à trois jours en croisant trois applications prend moins d'un dixième de seconde.

== Tous les chemins exécutés

L'histoire de Salah suit le chemin le plus simple. Le script `demo-camunda.sh` joue aussi tous les autres, sur des données remises à neuf, et vérifie chaque résultat dans les ESB, à travers Kong.

#figure(
  tableau((0.35fr, 2.2fr, 3.1fr),
    [N°], [Scénario et chemin], [Résultat vérifié],
    [1], [P1 : Salah, nouvel agriculteur bio, apport conforme], [Fiche créée ; apport dans `LOT-2026-001` ; 4~800~TND ; virement et fichier Sage],
    [2], [P1 : Hedi Karray, agriculteur connu, apport déclassé], [Aucune nouvelle fiche ; lot LAMPANTE ; 1~800~kg × 0,950 = 1~710~TND],
    [3], [P1 : Fatma Trabelsi, apport refusé], [Motif de la table DMN ; fin « apport refusé » ; apport REFUSE, sans lot],
    [4], [P2 : 500 L de bio, lot disponible], [Lot `LOT-2026-001` ; expédition DEDOUANEE ; facture 6~000~EUR ; PAYEE ; Salah dans la traçabilité],
    [5], [P2 : 1~000~L, certificat non conforme], [`LOT-2026-003` refusé et rendu au stock ; `LOT-2026-002` réservé ; PAYEE],
    [6], [P2 : 400 L de bio, pas de lot, minuteur, puis lot signalé par P1], [EN_ATTENTE_PRODUCTION ; relance sans succès ; une commande réveillée par le message ; nouveau lot ; PAYEE],
    [7], [P1 : ESB amont arrêté pendant l'identification], [Trois essais, incident dans Cockpit, relance de l'ESB, « Retry » : apport repris sans perte],
  ),
  caption: [Scénarios exécutés de bout en bout par `demo-camunda.sh`],
)

Les trois chemins de P1 (connu ou inconnu ; conforme, déclassé ou refusé) et les trois chemins de P2 (lot disponible ; pas de lot ; certificat non conforme) ont donc tous été exécutés. Les résultats ont été contrôlés dans les données des ESB, dans les fichiers Sage et dans Cockpit. Le script `demo.sh` de l'étape 2, prolongé, appelle en plus chaque nouveau service directement à travers Kong.

// =====================================================================================
// Les captures flottantes du chapitre précédent sont placées avant de changer de chapitre
#place.flush()
= Mesures et comparaison aux cibles
// =====================================================================================

== Méthode

Le script `mesures.sh` lit l'historique de Camunda par son API REST (instances et activités) pour la démonstration du 6 décembre 2026, lancée à 21:41:52. Dans cette démonstration, le script fait les tâches humaines aussitôt qu'elles apparaissent : les durées mesurées sont donc la part du système. Les temps de réponse sont mesurés avec `curl`, sur 20 appels après un appel de chauffe.

== Durées des processus et des tâches

#figure(
  tableau((1.2fr, 2fr, 0.9fr, 2.3fr),
    [Processus], [Instance], [Durée], [Remarque],
    [P1], [APPORT-SALAH], [4,1 s], [Nouvel agriculteur, conforme],
    [P1], [APPORT-KARRAY], [3,3 s], [Agriculteur connu, déclassé],
    [P1], [APPORT-TRABELSI], [2,3 s], [Refusé],
    [P1], [APPORT-JEMLI], [3,2 s], [Apport qui réveille la commande du scénario 6],
    [P2], [COMMANDE-NORDISK-500], [6,9 s], [Lot disponible],
    [P2], [COMMANDE-GOLDEN-1000], [8,9 s], [Deux certificats, deux réservations],
    [P2], [COMMANDE-NORTHERN-400], [85,3 s], [Comprend l'attente voulue du minuteur (1 min en démonstration)],
  ),
  caption: [Durée des instances, tâches humaines faites aussitôt],
)

Pour APPORT-SALAH, les cinq tâches humaines totalisent 4~207~ms, le temps que le script les prenne. Les huit étapes automatiques totalisent 497 ms. Chaque passage d'un département à l'autre, qui prenait des jours avec le papier et l'e-mail, prend moins de deux dixièmes de seconde.

#figure(
  tableau((3fr, 0.7fr, 0.95fr, 0.8fr),
    [Tâche (appel Camunda → Kong → ESB, script compris)], [Fois], [Moyenne], [Max],
    [Identifier l'agriculteur], [4], [57 ms], [70 ms],
    [Créer la fiche agriculteur], [1], [96 ms], [96 ms],
    [Enregistrer la pesée (format PesagePro)], [4], [52 ms], [71 ms],
    [Classer l'échantillon (table DMN)], [4], [6 ms], [7 ms],
    [Enregistrer le résultat d'analyse], [4], [60 ms], [86 ms],
    [Consulter le lot d'affectation], [3], [35 ms], [39 ms],
    [Calculer le montant dû (bon d'achat)], [3], [66 ms], [80 ms],
    [Payer l'agriculteur (virement, export Sage)], [3], [56 ms], [60 ms],
    [Enregistrer et confirmer la commande], [3], [56 ms], [72 ms],
    [Réserver un lot d'huile disponible], [6], [97 ms], [164 ms],
    [Délivrer le certificat d'analyse du lot], [4], [77 ms], [116 ms],
    [Libérer le lot et l'exclure], [1], [45 ms], [45 ms],
    [Établir la liste de colisage], [3], [67 ms], [75 ms],
    [Enregistrer la déclaration d'exportation], [3], [59 ms], [78 ms],
    [Émettre la facture (export Sage)], [3], [76 ms], [90 ms],
    [Enregistrer l'encaissement (export Sage)], [3], [68 ms], [75 ms],
    [Lot disponible signalé (message vers P2)], [3], [5 ms], [8 ms],
  ),
  caption: [Durée des tâches automatiques de P1 et P2],
)

La réservation est la plus lente (164 ms au plus) parce qu'elle traverse les deux ESB : l'aval cherche puis réserve un lot dans l'amont. Toutes les autres restent sous 120 ms.

== Traçabilité et coût de la passerelle

L'appel de traçabilité, de la facture `FAC-742B0B` jusqu'aux trois agriculteurs du lot `LOT-2026-001`, a été chronométré 20 fois à travers Kong : 29,8 ms au mieux, 31,7 ms en médiane, 34,0 ms au pire.

Pour isoler le coût de Kong, la même lecture (`GET /lots` de l'ESB amont) a été chronométrée 20 fois en direct et 20 fois à travers Kong. La médiane passe de 10,6 ms à 14,3 ms : Kong ajoute 3,7 ms par appel, contrôle de la clé, du groupe et journal compris. Le journal de Kong attribue 0,6 ms à Kong lui-même ; le reste vient du passage par le réseau du conteneur Docker. Ce coût est négligeable devant les cibles.

== Fiabilité : panne de l'ESB amont

Le scénario 7 arrête l'ESB amont, puis démarre P1. La tâche « Identifier l'agriculteur » reçoit 502 de Kong.

#figure(
  tableau((1.3fr, 3fr),
    [Moment], [Ce qui se passe],
    [21:40:09], [Premier essai : Kong répond 502, l'ESB amont est arrêté],
    [21:40:24, 21:40:39], [Deuxième et troisième essais, toujours 502 (10 s d'attente, plus la prise en charge par le moteur)],
    [21:40:39], [Incident ouvert dans Cockpit, 30,2 s après le premier essai (figure 10.1)],
    [21:41:04], [ESB relancé, « Retry » demandé : l'incident est fermé après 24,7 s],
    [\+ 10,4 s], [Le moteur reprend le travail à sa prochaine échéance ; la tâche réussit],
    [Fin], [Instance terminée normalement : pesée, analyse, lot et paiement, aucun apport perdu],
  ),
  caption: [Chronologie de l'incident du scénario 7],
)

#capture("figures/cockpit-incident.png")[Cockpit : l'instance de P1 arrêtée sur « Identifier l'agriculteur », avec son incident et le bouton de relance]

Sans moteur de workflow, cet apport aurait été perdu ou ressaisi. Avec Camunda, l'instance s'arrête à l'étape en échec, l'incident est visible par l'administrateur du SI et la reprise se fait d'un clic, sans double saisie et sans double paiement (les opérations sont rejouables, chapitre 7).

== Comparaison aux cibles

#figure(
  tableau((1.3fr, 0.8fr, 0.75fr, 1.6fr, 2fr),
    [Indicateur], [Avant], [Cible], [Mesuré (part du système)], [Ce qui reste],
    [Historique d'un lot], [2 à 3 jours], [< 1 heure], [32 ms (médiane)], [Rien : cible atteinte],
    [Paiement d'un agriculteur], [21 jours], [7 jours], [4,1 s de l'arrivée au virement émis], [Temps des personnes (pesée, analyse, validation) et délai de la banque],
    [Commande export], [12 jours], [5 jours], [6,9 s de la commande à l'encaissement], [Conditionnement, transport, douane, paiement du client],
    [Double saisie], [3 à 4 copies], [aucune], [Chaque donnée saisie une fois], [Rien dans le périmètre de P1 et P2],
  ),
  caption: [Mesures comparées aux cibles de l'étape 2],
)

Ce que la démonstration prouve : la traçabilité est atteinte avec une très large marge ; les passages entre départements, qui faisaient l'essentiel des 21 et 12 jours, ne coûtent plus que quelques dizaines de millisecondes ; aucune donnée n'est ressaisie ; une panne ne fait rien perdre.

Ce qu'elle ne prouve pas : les cibles de 7 et 5 jours. Elles dépendent maintenant des tâches humaines et physiques (analyser, conditionner, transporter, dédouaner) et des délais de la banque et du client, qu'une démonstration ne mesure pas. Pour les vérifier, il faudra relever les durées réelles dans l'historique de Camunda pendant la prochaine campagne : Cockpit donne la durée de chaque tâche, donc l'endroit exact où le temps se perd.

// =====================================================================================
= Répartition du travail
// =====================================================================================

Le travail de l'étape 3 est réparti à parts égales entre les treize membres du groupe. Chacun porte le même poids : un lot de travail technique, la partie du rapport qui le décrit et un créneau égal dans la présentation de 15 minutes. Les lots sont numérotés dans l'ordre de la présentation : la plateforme, puis P1, P2, la passerelle et la démonstration.

== Lots de travail

#show table.cell.where(x: 0): set text(hyphenate: false)
#show table.cell.where(x: 1): set text(hyphenate: false)
#figure(
  tableau((1.55fr, 1.55fr, 2.35fr, 0.85fr),
    [Membre], [Lot], [Livrables], [Partie du rapport],
    [Youssef Fadhloun], [L1 Plateforme Camunda], [`camunda/oleasahel-processus` : socle du WAR, déploiement, configuration partagée (adresse de Kong et clé)], [3.1, 3.2, 3.4],
    [Ahmed Jammoussi], [L2 Utilisateurs et droits], [`camunda/setup-users.sh` ; guide d'installation du README], [3.3],
    [Mariem El Fouzi], [L3 Modélisation de P1], [`p1-apports.bpmn` : couloirs, décisions, parallélisme, événements], [4.1, 4.4],
    [Maryem Dammak], [L4 Règles métier DMN], [`classer-echantillon.dmn` et ses tests], [6],
    [Racem Kchaou], [L5 Implémentation de P1], [Formulaires et connecteurs de P1 ; message « Lot disponible »], [4.2, 4.3],
    [Mahdi Kacem], [L6 Évolutions de l'ESB amont], [`esb-amont` : recherche par CIN, bon d'achat, certificat, libération, contrat RAML], [7.1],
    [Amine Jerbi], [L7 Modélisation de P2], [`p2-commande.bpmn` : boucles « pas de lot » et « certificat non conforme », minuteur], [5.1, 5.3],
    [Mohamed Achref Hemissi], [L8 Implémentation de P2], [Formulaires et connecteurs de P2], [5.2, 5.4],
    [Tarek Gritli], [L9 ESB aval : commandes et expéditions], [`esb-aval` : réservation relancée, service Expéditions, contrat RAML], [7.2],
    [Emna Gharbi], [L10 ESB aval : paiements et Sage], [`esb-aval` : service Paiements, factures, exports au format d'import de Sage], [7.3],
    [Ithar Hadj Amor], [L11 Passerelle API Kong], [`gateway/` : configuration déclarative, routes, clés, limite de débit, journal], [8],
    [Khalil Ghimaji], [L12 Démonstration de bout en bout], [`demo-camunda.sh` ; passage complet dans la Tasklist ; captures], [9],
    [Youssef Khalifa], [L13 Mesures et fiabilité], [`mesures.sh` ; reprises et incidents ; comparaison aux cibles], [10],
  ),
  caption: [Répartition égale du travail : un lot, ses livrables et sa partie du rapport par membre],
)

Les lots L9 et L10 modifient tous deux `esb-aval`, mais sur des services distincts. Leurs changements de contrat et de flux sont rangés dans des blocs séparés et commentés, pour que chaque partie puisse être présentée seule.

L'intégration des lots, les tests de bout en bout et la relecture du rapport ont été faits ensemble, par tout le groupe ; les chapitres 1, 2, 11 et 12 ont été rédigés en commun.

== Plan de la présentation

La présentation dure 15 minutes et suit l'histoire de la démonstration. Chaque membre a un créneau d'environ une minute, dans l'ordre des lots.

#figure(
  tableau((0.5fr, 1.55fr, 3.9fr),
    [Début], [Membre], [Sujet et ce qui est montré],
    [0:00], [Youssef Fadhloun], [Le but de l'étape ; Camunda 7, le WAR et la chaîne Camunda → Kong → ESB ; Cockpit avec les processus déployés],
    [1:10], [Ahmed Jammoussi], [Les départements dans Camunda : connexion de l'agent de réception, filtre « Tâches de mon département »],
    [2:20], [Mariem El Fouzi], [P1 en BPMN : couloirs, décisions, branches parallèles],
    [3:25], [Maryem Dammak], [La table DMN : l'échantillon de Salah classé CONFORME, les évaluations dans Cockpit],
    [4:35], [Racem Kchaou], [Salah arrive : les formulaires de P1, de l'identification au bon d'achat],
    [5:45], [Mahdi Kacem], [Ce que répond l'ESB amont : recherche par CIN, bon d'achat de 4~800~TND, certificat],
    [6:55], [Amine Jerbi], [P2 en BPMN : les deux boucles et le minuteur],
    [8:00], [Mohamed Achref Hemissi], [La commande de l'importateur : liste des clients, signature du certificat],
    [9:10], [Tarek Gritli], [Le lot de Salah réservé, la liste de colisage, la déclaration d'exportation],
    [10:20], [Emna Gharbi], [La facture, l'encaissement et les fichiers d'import Sage],
    [11:25], [Ithar Hadj Amor], [Kong : 401, 403, 429 et le journal des appels],
    [12:35], [Khalil Ghimaji], [Le parcours complet par script : les sept scénarios, la traçabilité jusqu'à Salah],
    [13:45], [Youssef Khalifa], [La panne de l'ESB amont, l'incident et la reprise ; les mesures comparées aux cibles (fin à 15:00)],
  ),
  caption: [Plan de la présentation : treize créneaux d'environ une minute],
)

// =====================================================================================
= Limites connues et étape 4
// =====================================================================================

Comme à l'étape 2, les limites ci-dessous sont assumées. Chacune a sa suite prévue.

#figure(
  tableau((1.35fr, 2.5fr, 2.3fr),
    [Limite], [Situation actuelle], [Suite prévue],
    [Pas de broker entre les domaines], [Le message « Lot disponible » reste interne à Camunda ; les ESB communiquent par appels REST], [Étape 4 : événements `ApportAnalyse` et `LotReserve` publiés sur un broker],
    [SCADA non raccordé], [Les volumes triturés ne remontent pas encore], [Étape 4 : adaptateur fichier dans l'ESB amont],
    [Bases H2 en mémoire], [Un redémarrage d'ESB remet ses données à zéro], [Étape 4 : MySQL, un schéma par domaine (vue 09)],
    [Statut du lot après expédition], [À l'amont, le lot expédié reste RESERVE : le statut EXPEDIE n'est pas encore transmis], [Événement « lot expédié » par le broker à l'étape 4],
    [Clés de test], [Dans `kong.yml`, dans la configuration du WAR et dans le formulaire de démarrage de P2, lu par le navigateur], [Coffre de secrets ; liste des clients servie par le serveur ou jeton OAuth],
    [Réglages hors du dépôt], [Politique de sécurité des pages de Camunda et liste des noms d'utilisateur autorisés, faites dans Tomcat], [Décrits dans le README ; à intégrer dans une image du serveur],
    [Redéploiements à chaud de Mule], [Après plusieurs redéploiements, le runtime manque de mémoire et doit être relancé], [En exploitation, déploiement au démarrage du runtime],
    [Une seule instance de Kong], [Point de défaillance unique], [Plusieurs instances derrière un répartiteur (étape 2)],
    [Cibles de 7 et 5 jours], [Seule la part du système est mesurée], [Mesure en campagne réelle, par l'historique de Camunda],
    [Modèle ArchiMate], [L'export Open Exchange `oleasahel-modele.xml` n'est pas encore dans le dépôt], [À déposer avec les livrables du projet],
  ),
  caption: [Limites connues de l'étape 3 et suite prévue],
)

L'étape 4 suit le TP4, l'intégration du BPM et des ESB. Elle reprend les travaux que l'étape 3 n'a pas faits : le broker de messages entre les deux domaines, avec les événements `ApportAnalyse` et `LotReserve` ; l'adaptateur du SCADA ; les bases MySQL à la place de H2. Elle devra aussi remplacer les clés de test par une vraie gestion des secrets et mesurer les processus pendant une campagne, pour vérifier les cibles de 7 et 5 jours sur des tâches humaines réelles.
