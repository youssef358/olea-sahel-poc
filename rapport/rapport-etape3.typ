// =====================================================================================
// Oléa Sahel, projet d'urbanisation du SI : dossier de l'étape 3 (orchestration avec Camunda)
// Compilation : typst compile rapport/rapport-etape3.typ   (depuis la racine du dépôt)
// La mise en page reprend celle du dossier de l'étape 2 : police Libertinus Serif, titres de
// chapitre « N | Titre » avec la barre dorée, en-tête courant, légendes « Tableau x.y – ».
// Le texte vise des lecteurs non spécialistes : chaque terme technique est expliqué à sa première
// apparition et dans le lexique (annexe A) ; le détail technique est regroupé dans l'annexe B.
// =====================================================================================

// ---------- Couleurs de la charte (relevées dans le dossier de l'étape 2) ----------
#let olive-fonce = rgb("#2f3b1c")
#let olive = rgb("#4e6324")
#let dore = rgb("#c9a227")
#let vert-clair = rgb("#e2efda")
#let jaune-clair = rgb("#fbf3d5")
#let bleu-clair = rgb("#e3ecf5")
#let gris-clair = rgb("#f1f1ee")

// Une couleur pâle par département, reprise dans les schémas des processus
#let couleur-dep = (
  appro: rgb("#e2efda"), qualite: rgb("#e3ecf5"), production: rgb("#fbf3d5"),
  finance: rgb("#f6e5da"), commercial: rgb("#ece6f4"), logistique: rgb("#dcefeb"),
)
#let nom-dep = (
  appro: "Approvisionnement agricole", qualite: "Qualité & Laboratoire",
  production: "Production (Huilerie)", finance: "Finance & Comptabilité",
  commercial: "Commercial & Export", logistique: "Logistique & Conditionnement",
)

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
// « motif » vaut "1.1" pour les chapitres et "A.1" pour les annexes : il sert aussi aux numéros
// des figures, des tableaux et des renvois.
#let motif = state("motif", "1.1")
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
      counter(heading).display(it.numbering)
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
  if it.numbering != none { counter(heading).display(it.numbering); h(1.1em) }
  it.body
})

// ---------- Figures et tableaux : numérotation par chapitre, légende « Tableau 4.1 – ... » ----------
#let num-chapitre(..n) = numbering(motif.get(), counter(heading).get().first(), ..n)
#let num-a(element) = {
  let loc = element.location()
  numbering(motif.at(loc), counter(heading).at(loc).first(), ..element.counter.at(loc))
}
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

// Renvois : « figure 4.2 », « tableau 7.1 », « chapitre 6 », « section 5.3 », « annexe B.3 ».
// « @etiquette[] » ne garde que le numéro (pour « figures 4.2 et 4.3 »).
#show ref: it => {
  let el = it.element
  if el == none { it } else {
    let loc = el.location()
    let annexe = motif.at(loc) == "A.1"
    let (mot, n) = if el.func() == figure {
      (if el.kind == table [tableau] else [figure], num-a(el))
    } else if el.func() == heading {
      (if annexe [annexe] else if el.level == 1 [chapitre] else [section],
        numbering(el.numbering, ..counter(heading).at(loc)))
    } else { (none, none) }
    if n == none { it }
    else if it.supplement == auto { link(loc)[#mot~#n] }
    else { link(loc, n) }
  }
}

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
// Ligne de groupe dans un tableau (sur toute la largeur, fond gris)
#let groupe(n, texte) = table.cell(colspan: n, fill: gris-clair, text(style: "italic", texte))

// Encadré « En bref » en tête de chapitre : ce que montre le chapitre et pourquoi
#let en-bref(corps) = block(width: 100%, fill: jaune-clair, stroke: (left: 2.5pt + dore),
  inset: (left: 10pt, right: 9pt, y: 7pt), below: 1.2em, {
    set par(first-line-indent: 0pt, justify: false)
    text(weight: "bold", fill: olive-fonce)[En bref. ]
    corps
  })

// Repère numéroté (rond olive cerclé d'or), posé sur une image ou dans une légende
#let repere(n, taille: 0.8em) = box(baseline: 22%, {
  let d = taille * 1.7
  box(width: d, height: d, radius: d / 2, fill: olive-fonce, stroke: 0.8pt + dore,
    align(center + horizon, text(size: taille, weight: "bold", fill: white, str(n))))
})
// Le même repère dans une phrase : posé dans une boîte basse, il n'écarte pas les lignes
#let etape-n(n) = box(width: 1.2em, height: 0.72em,
  place(center + horizon, repere(n, taille: 0.66em)))

// Partie d'une image : « zone » (x0, y0, x1, y1) en pixels de l'image, affichée à « echelle »
// (longueur par pixel). L'image entière est posée, décalée, dans un cadre qui coupe le reste.
// « reperes » : (numéro, x, y) en pixels de l'image, centre du rond.
#let partie(fichier, taille, zone, echelle, reperes: (), cadre: none, taille-repere: 7.6pt) = {
  let (x0, y0, x1, y1) = zone
  let r = taille-repere * 1.7 / 2
  box(width: (x1 - x0) * echelle, height: (y1 - y0) * echelle, clip: true, stroke: cadre, {
    place(top + left, dx: -x0 * echelle, dy: -y0 * echelle,
      image(fichier, width: taille.at(0) * echelle, height: taille.at(1) * echelle))
    for (n, x, y) in reperes {
      place(top + left, dx: (x - x0) * echelle - r, dy: (y - y0) * echelle - r,
        repere(n, taille: taille-repere))
    }
  })
}

// Capture d'écran (1400 × 860 px) recadrée sur « zone », avec des repères et leur explication
#let ecran(fichier, legende, zone: (0, 0, 1400, 860), largeur: 140mm, reperes: (), notes: ()) = {
  let echelle = largeur / (zone.at(2) - zone.at(0))
  figure(kind: image, {
    partie(fichier, (1400, 860), zone, echelle, reperes: reperes, cadre: 0.5pt + luma(160))
    if notes.len() > 0 {
      v(5pt)
      block(width: largeur, {
        set align(left)
        set text(size: 9.6pt)
        set par(justify: false, first-line-indent: 0pt, leading: 0.5em)
        grid(columns: (auto, 1fr), column-gutter: 6pt, row-gutter: 5pt,
          ..notes.enumerate().map(((i, t)) => (repere(i + 1, taille: 7.6pt), t)).flatten())
      })
    }
  }, caption: legende)
}

// Diagrammes BPMN exportés de Camunda Modeler (origine du dessin : x 155, y 75)
#let svg-p1 = (fichier: "figures/p1-bpmn.svg", taille: (2788, 750))
#let svg-p2 = (fichier: "figures/p2-bpmn.svg", taille: (2488, 965))
#let partie-bpmn(svg, zone, echelle, reperes: ()) = partie(svg.fichier, svg.taille,
  (zone.at(0) - 155, zone.at(1) - 75, zone.at(2) - 155, zone.at(3) - 75), echelle,
  reperes: reperes.map(((n, x, y)) => (n, x - 155, y - 75)))

// Page à l'italienne pour un schéma large : l'en-tête et le numéro de page tournés sur les côtés,
// comme dans le dossier de l'étape 2. L'en-tête est composé à plat (178 mm de long), puis tourné
// d'un quart de tour, à 13 mm du bord droit ; le numéro de page est tourné de même à gauche.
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

// ---------- Schémas simplifiés des processus : une boîte par étape, couleur du département ----------
#let etape(n, titre, dep, lignes, service: none) = block(width: 100%, breakable: false,
  fill: couleur-dep.at(dep), stroke: 0.6pt + olive, radius: 3pt, inset: (x: 7pt, y: 6pt), {
    set par(first-line-indent: 0pt, justify: false, leading: 0.48em, spacing: 0.5em)
    set align(left)
    set text(size: 9.2pt)
    grid(columns: (auto, 1fr), column-gutter: 6pt, align: horizon,
      repere(n, taille: 8.4pt),
      [#text(weight: "bold", size: 10.2pt, titre) \ #text(size: 8.4pt, fill: olive, style: "italic",
        if service == none { nom-dep.at(dep) } else { service })])
    v(3pt)
    grid(columns: (auto, 1fr), column-gutter: 5pt, row-gutter: 4pt, align: left + top,
      ..lignes.map(((qui, quoi)) => (text(weight: "bold", fill: olive-fonce, qui), quoi)).flatten())
  })
#let fleche-bas(note: none) = block(above: 0pt, below: 0pt, width: 100%, align(center, {
  text(size: 14pt, fill: olive, sym.arrow.b)
  if note != none { h(5pt); text(size: 8.8pt, style: "italic", fill: olive-fonce, note) }
}))
#let fleche-cote(haut, bas, signe: sym.arrow.r) = align(center + horizon, stack(spacing: 2pt,
  text(size: 7.8pt, style: "italic", fill: olive-fonce, haut),
  text(size: 15pt, fill: olive, signe),
  text(size: 7.8pt, style: "italic", fill: olive-fonce, bas)))

// Légende des symboles BPMN, découpés dans les diagrammes eux-mêmes
#let legende-bpmn = {
  let s(svg, zone) = partie-bpmn(svg, zone, 0.15mm)
  let couloir = box(width: 15mm, height: 8mm, stroke: 0.6pt + black,
    place(left, line(start: (2.6mm, 0mm), end: (2.6mm, 8mm), stroke: 0.6pt)))
  let items = (
    (s(svg-p1, (677, 227, 783, 313)), [*Tâche humaine* (silhouette) : faite par une personne, elle arrive dans la Tasklist du département.]),
    (s(svg-p1, (377, 122, 483, 208)), [*Étape automatique* (engrenage) : Camunda appelle un service des ESB, à travers Kong.]),
    (s(svg-p1, (1577, 382, 1683, 468)), [*Décision automatique* (tableau) : la table de décision du chapitre 6 classe l'échantillon.]),
    (s(svg-p1, (552, 137, 608, 193)), [*Aiguillage* (×) : un seul chemin est pris, selon une condition.]),
    (s(svg-p1, (2202, 397, 2258, 453)), [*Départ en parallèle* (+) : les chemins partent en même temps.]),
    (s(svg-p2, (739, 420, 795, 476)), [*Attente* (pentagone) : le premier des événements qui arrive l'emporte.]),
    (s(svg-p1, (259, 144, 301, 186)), [*Début* du processus (cercle fin).]),
    (s(svg-p1, (2809, 724, 2851, 766)), [*Fin* du processus (cercle épais).]),
    (s(svg-p2, (649, 427, 691, 469)), [*Minuteur* : attente d'un délai.]),
    (s(svg-p2, (649, 507, 691, 549)), [*Message attendu* (enveloppe blanche) : ici, « lot disponible » envoyé par P1.]),
    (s(svg-p1, (2659, 574, 2701, 616)), [*Message envoyé* (enveloppe noire) : P1 prévient P2.]),
    (couloir, [*Couloir* : une bande par département ; ses tâches sont proposées à ce département.]),
  )
  block(width: 250mm, stroke: 0.5pt + luma(170), radius: 2pt, inset: 8pt, {
    set align(left)
    set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
    set text(size: 8.8pt)
    text(weight: "bold", fill: olive, size: 9.6pt)[Comment lire les diagrammes]
    v(2pt)
    grid(columns: (17mm, 1fr, 17mm, 1fr, 17mm, 1fr), column-gutter: 5pt, row-gutter: 6pt, align: (center + horizon, left + horizon),
      ..items.flatten())
  })
}

// Chiffre clé de la synthèse
#let chiffre(valeur, texte) = block(width: 100%, height: 22mm, fill: vert-clair, radius: 3pt, inset: (x: 6pt, y: 5pt), {
  set par(first-line-indent: 0pt, justify: false, leading: 0.42em)
  set align(center + horizon)
  text(size: 18pt, weight: "bold", fill: olive-fonce, valeur)
  linebreak()
  text(size: 9pt, texte)
})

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
// L'essentiel : la synthèse en une page, avant la table des matières
// =====================================================================================
#heading(numbering: none)[L'essentiel]

#en-bref[À l'étape 3, les deux processus clés d'Oléa Sahel tournent dans un moteur de workflow. Chaque département reçoit ses tâches à l'écran, et le moteur appelle lui-même les applications : plus de papier ni de ressaisie entre les services.]

*Ce qui a été construit.*

- *Les deux processus fonctionnent.* P1 (réception et paiement des apports d'olives) et P2 (traitement d'une commande export) sont exécutés par Camunda 7. Leurs 11 tâches humaines arrivent dans la liste de tâches des six départements ; leurs 15 étapes automatiques appellent les services.
- *Les règles de classement sont écrites.* Le classement d'un échantillon (conforme, déclassé ou refusé) est dans une table de décision que le responsable qualité peut relire.
- *Les deux bus de services (ESB) sont complétés.* Ils passent de sept à neuf services, avec Expéditions et Paiements. La comptabilité reçoit ses écritures dans Sage 100 par fichier, comme aujourd'hui.
- *La passerelle Kong est en place.* Elle est la porte unique des ESB : clé obligatoire, droits par groupe, journal de chaque appel.

#v(2mm)
*Les chiffres clés.*
#v(1mm)
#grid(columns: (1fr, 1fr, 1fr), gutter: 6pt,
  chiffre[7 sur 7][scénarios joués de bout en bout, résultats vérifiés],
  chiffre[32 ms][pour remonter d'une facture aux agriculteurs, contre 2 à 3 jours],
  chiffre[< 0,2 s][pour passer d'un département à l'autre, contre plusieurs jours],
  chiffre[0][apport perdu pendant la panne d'un ESB],
  chiffre[1 seule][saisie par donnée : plus de double saisie],
  chiffre[3,7 ms][ajoutées par Kong à chaque appel],
)
#v(1mm)

*Ce qui est atteint, ce qui reste à prouver.* La cible de traçabilité (moins d'une heure) est atteinte avec une très large marge. La double saisie disparaît dans P1 et P2. Une panne ne fait rien perdre. Les cibles de 7 jours (payer un agriculteur) et de 5 jours (traiter une commande) ne sont pas encore prouvées : le système ne prend plus que quelques secondes, et le reste du délai dépend maintenant des personnes, du transport et de la banque. Il faudra le mesurer pendant la prochaine campagne.

*La suite (étape 4).* Relier les deux domaines par un broker de messages, raccorder le SCADA de l'huilerie, passer à de vraies bases de données et gérer les clés d'accès dans un coffre.

*Comment lire ce dossier.* Les chapitres 1 et 2 rappellent les objectifs et le point de départ. Le chapitre 3 présente la plateforme et le schéma « qui appelle qui ». Les chapitres 4 et 5 décrivent P1 et P2, d'abord en quelques étapes, puis tels que Camunda les exécute. Les chapitres 6 à 8 couvrent les règles de décision, les services des ESB et la passerelle Kong. Le chapitre 9 raconte la démonstration, le chapitre 10 donne les mesures et le chapitre 11 les limites. Chaque chapitre s'ouvre sur un encadré « En bref ». L'annexe A explique les termes techniques ; l'annexe B réunit le détail technique (adresses des services, identifiants, réglages).

// =====================================================================================
// Tables
// =====================================================================================
#show outline.entry.where(level: 2): set block(above: 0.5em)
#show outline.entry.where(level: 1): it => {
  set block(above: 0.8em)
  set text(weight: "bold")
  link(it.element.location(), it.indented(it.prefix(), [#it.body() #h(1fr) #it.page()]))
}
#outline(title: [Table des matières], depth: 2, indent: auto)

#[
  // Table des figures : numéro du chapitre et de la figure, comme à l'étape 2
  #show outline.entry: it => link(it.element.location(), it.indented(num-a(it.element), it.inner()))
  #outline(title: [Table des figures], target: figure.where(kind: image))
]

#[
  #show outline.entry: it => link(it.element.location(), it.indented(num-a(it.element), it.inner()))
  #outline(title: [Liste des tableaux], target: figure.where(kind: table))
]

// =====================================================================================
= Introduction
// =====================================================================================

#en-bref[Ce chapitre présente les deux processus d'Oléa Sahel, P1 et P2, et rappelle les résultats attendus de l'étape 2. Le chapitre 10 compare ces résultats aux mesures.]

Oléa Sahel produit et exporte de l'huile d'olive. Deux processus font l'essentiel de son activité :

- *P1, la réception et le paiement des apports d'olives* : un agriculteur apporte ses olives au moulin ; elles sont pesées, analysées et affectées à un lot, puis l'agriculteur est payé ;
- *P2, le traitement d'une commande export* : un importateur commande de l'huile ; un lot est réservé, certifié, conditionné et dédouané, puis la commande est facturée et encaissée.

Le dossier de l'étape 2 a dessiné l'architecture cible et l'a validée en partie par une preuve de concept. P1 et P2 n'y existaient que sous forme de schémas : les vues 04 et 05 (les « vues » sont les schémas numérotés de ce dossier). L'étape 3 les rend exécutables. Un logiciel, le moteur de workflow Camunda, fait avancer chaque apport et chaque commande, envoie chaque tâche au bon département et appelle lui-même les applications.

Les résultats attendus restent ceux de l'étape 2. Le tableau indique, pour chacun, ce que l'étape 3 permet de vérifier ; le chapitre 10 donne les mesures.

#figure(
  tableau((1.35fr, 0.8fr, 0.75fr, 2fr),
    [Objectif], [Aujourd'hui], [Cible], [Ce que l'étape 3 vérifie],
    [Historique complet d'un lot], [2 à 3 jours], [moins d'1 heure], [Durée de la recherche, de la facture jusqu'aux agriculteurs],
    [Paiement d'un agriculteur], [21 jours], [7 jours], [Durée de P1, de l'arrivée au moulin au virement émis],
    [Traitement d'une commande export], [12 jours], [5 jours], [Durée de P2, de la commande à l'encaissement],
    [Double saisie agriculteurs, clients, lots], [3 à 4 copies], [aucune], [Chaque donnée saisie une seule fois, puis relue par les services],
    [Habitudes RH et Finance], [–], [préservées], [Sage reçoit ses fichiers d'import ; la paie ne change pas],
  ),
  caption: [Résultats attendus et vérification à l'étape 3],
) <tab-objectifs>

// =====================================================================================
= Point de départ
// =====================================================================================

#en-bref[L'étape 2 avait livré deux bus de services et sept services, appelés par un script. Il manquait le moteur qui distribue le travail aux départements et la passerelle qui protège les services. Ce chapitre rappelle cet état et les cinq travaux prévus pour la suite.]

L'étape 2 a laissé une preuve de concept qui fonctionne :

- deux bus de services, ou ESB, des logiciels qui traduisent les échanges entre les applications. L'ESB amont gère les agriculteurs, les apports et les lots ; l'ESB aval gère les clients, les commandes et les factures. Chacun est seul propriétaire de ses données ;
- sept services : Agriculteurs, Apports, Analyses et Lots côté amont ; Clients, Commandes et Factures côté aval ;
- un contrat par ESB, qui fixe ses opérations et le vocabulaire commun aux deux domaines ;
- un script qui appelait les ESB et remontait d'une facture aux trois agriculteurs d'un lot en un seul appel.

Il manquait le chef d'orchestre. Le script jouait le rôle de tous les départements, aucune tâche n'arrivait chez une personne, et les services Expéditions et Paiements n'existaient pas. La passerelle API était dessinée (vues 07 et 09) mais absente : quiconque connaissait l'adresse d'un ESB pouvait l'appeler. L'étape 2 fixait cinq travaux pour la suite ; le tableau montre où en est chacun.

#figure(
  tableau((2.2fr, 2.6fr, 0.7fr),
    [Travail prévu à l'étape 2], [Réponse de l'étape 3], [Chapitres],
    [Rendre P1 et P2 exécutables dans Camunda], [Fait : les deux processus tournent dans Camunda 7], [3, 4, 5],
    [Faire appeler les services par les processus, y compris Expéditions et Paiements], [Fait : quinze étapes automatiques, neuf services], [4, 5, 7],
    [Placer une passerelle devant les deux ESB], [Fait : Kong, clé obligatoire, droits par groupe, journal des appels], [8],
    [Ajouter un broker de messages entre les deux domaines (un logiciel qui transmet les messages sans que les applications s'appellent)], [Reporté à l'étape 4 ; en attendant, un message interne à Camunda relie P1 et P2], [5, 11],
    [Mesurer les processus par rapport aux cibles], [Fait pour la part du système ; la part humaine reste à mesurer en campagne], [10],
  ),
  caption: [Travaux prévus à l'étape 2 et réponse de l'étape 3],
) <tab-suite>

Le cadre ne change pas. Les quatre principes de l'étape 2 sont cités par leur numéro :

+ une donnée, une seule source de référence ;
+ un vocabulaire métier commun à toute l'entreprise ;
+ les applications communiquent par services, jamais en lisant la base des autres ;
+ réutiliser l'existant avant de le remplacer.

Les contraintes restent les mêmes : garder Sage 100 et le logiciel de paie, tenir un budget limité (donc l'open source), et rester simple à exploiter pour une DSI de trois personnes.

// =====================================================================================
= La plateforme d'orchestration
// =====================================================================================

#en-bref[Camunda 7 est le chef d'orchestre : il distribue les tâches aux personnes et appelle les services à leur place. Il ne parle aux ESB qu'à travers la passerelle Kong. Ce chapitre explique ce choix, la place des départements et le schéma « qui appelle qui » (@fig-chaine).]

== Pourquoi Camunda 7

La vue 09 de l'étape 2 plaçait déjà Camunda 7 sur un serveur. Ce choix tient pour cinq raisons :

- il est open source et gratuit (édition Community), ce qui respecte la contrainte de budget ;
- il tient sur un seul serveur, avec une seule application à installer : la DSI de trois personnes l'exploite comme les ESB. Camunda 8, la version suivante, demande plusieurs serveurs : trop lourd ici ;
- il lit directement les schémas de processus dessinés au standard BPMN et les tables de décision au standard DMN. Les schémas de l'étape 2 deviennent exécutables sans changer de notation, et le métier relit les mêmes schémas ;
- il fournit les écrans : la *Tasklist*, où chaque employé trouve ses tâches ; *Cockpit*, pour suivre les dossiers et les pannes ; *Admin*, pour les utilisateurs et les droits. Aucun écran n'est à développer ;
- c'est la plateforme du TP3, déjà pratiquée par l'équipe.

La version installée est Camunda 7.18, sur Java 17. Camunda garde l'historique complet : la date de début et de fin de chaque étape, ce qui sert aux mesures du chapitre 10.

== L'application de processus

Chaque apport d'olives et chaque commande deviennent un *dossier* suivi par Camunda (dans le vocabulaire de Camunda, une instance du processus). Pour cela, tout ce que Camunda exécute pour Oléa Sahel tient dans une seule application : les deux processus, la table de décision, les 13 formulaires des tâches humaines et 13 tests automatiques, tous réussis.

L'application se livre sous la forme d'un seul fichier, que l'on copie dans le serveur. Camunda le détecte et met les processus en service ; Cockpit les affiche aussitôt. Une nouvelle version d'un processus est un nouveau fichier ; les dossiers déjà en cours finissent sur l'ancienne version.

L'adresse de Kong et la clé d'accès ne sont écrites dans aucun schéma. Elles sont dans un fichier de configuration, lu au démarrage de chaque dossier. Changer l'adresse de la passerelle revient donc à changer une ligne, pas quinze étapes. Le contenu détaillé de l'application est en @ann-application.

== Les départements dans Camunda

Chaque département devient un groupe dans Camunda, qui porte le nom de son couloir dans les schémas des processus. Chaque rôle devient un utilisateur.

#figure(
  tableau((1.6fr, 2.6fr, 1.1fr),
    [Département (groupe)], [Rôles (un utilisateur chacun)], [Peut démarrer],
    [Approvisionnement agricole], [agent de réception, responsable approvisionnement], [P1],
    [Qualité & Laboratoire], [technicien de laboratoire, responsable qualité], [–],
    [Production (Huilerie)], [chef de production], [–],
    [Commercial & Export], [chargé de clientèle export], [P2],
    [Logistique & Conditionnement], [agent logistique, déclarant en douane], [–],
    [Finance & Comptabilité], [comptable fournisseurs, comptable clients], [–],
    [Administration du SI], [administrateur du SI], [suivi (Cockpit), utilisateurs (Admin)],
  ),
  caption: [Départements et rôles créés dans Camunda],
) <tab-departements>

Une tâche est proposée à tout un département, jamais à une personne fixe. En pleine campagne, n'importe quel agent du département peut la prendre, et une absence ne bloque rien. Les droits suivent les rôles : chaque département accède à la Tasklist et voit les deux processus ; seul l'Approvisionnement démarre P1 et seul le Commercial démarre P2. Un filtre commun, « Tâches de mon département », montre à chacun les tâches de son groupe (@fig-tasklist).

Un script crée les groupes, les onze utilisateurs, leurs droits et le filtre. On peut le relancer sans créer de doublon. Les identifiants techniques sont en @ann-utilisateurs ; les mots de passe de test sont dans le README du dépôt, marqués comme tels.

== Qui appelle qui

#figure(
  {
    // Schéma en couches, de haut en bas : à gauche la couche, à droite son rôle ; entre deux
    // couches, la flèche dit ce qui passe de l'une à l'autre.
    let boite(titre, sous-titre, corps, fond) = block(width: 100%, inset: (x: 6pt, y: 6pt), radius: 3pt,
      stroke: 0.6pt + olive, fill: fond, {
        set par(justify: false, first-line-indent: 0pt, leading: 0.42em)
        set text(size: 8.6pt)
        align(center)[#text(weight: "bold", size: 10pt)[#titre] \ #text(style: "italic", fill: olive)[#sous-titre] \ #corps]
      })
    let role(corps) = block(width: 100%, inset: (left: 4pt), {
      set par(justify: false, first-line-indent: 0pt, leading: 0.5em)
      set align(left)
      set text(size: 9.4pt)
      corps
    })
    let passage(texte) = grid.cell(colspan: 2, align(left, pad(left: 27mm, {
      text(size: 13pt, fill: olive, sym.arrow.b)
      h(6pt)
      text(size: 8.8pt, style: "italic", fill: olive-fonce, texte)
    })))
    grid(columns: (68mm, 1fr), column-gutter: 8pt, row-gutter: 4pt, align: horizon,
      boite([Les employés], [dans leur navigateur], [Tasklist et Cockpit], white),
      role[Chaque employé ouvre la Tasklist, voit les tâches de son département et remplit le formulaire. L'administrateur suit les dossiers dans Cockpit.],
      passage[termine une tâche],
      boite([Camunda 7], [le chef d'orchestre], [P1, P2 et la table de décision \ serveur Tomcat, port 8080], vert-clair),
      role[Enregistre l'étape, choisit la suite selon les règles du processus et lance l'étape automatique suivante.],
      passage[appelle un service, avec sa clé d'accès],
      boite([Kong], [le portier], [passerelle API, port 8000], jaune-clair),
      role[Vérifie la clé et les droits du groupe, limite le nombre d'appels, note chaque appel dans son journal, puis transmet à l'ESB du domaine.],
      passage[transmet la demande au bon ESB],
      grid(columns: (1fr, 1fr), column-gutter: 4pt,
        boite([ESB amont], [interprète], [port 8091], bleu-clair),
        boite([ESB aval], [interprète], [port 8092], bleu-clair)),
      role[Traduisent la demande dans le format de chaque application. L'amont gère agriculteurs, apports, analyses et lots ; l'aval gère clients, commandes, factures, expéditions et paiements.],
      passage[lit et écrit ses propres données],
      grid(columns: (1fr, 1fr), column-gutter: 4pt,
        boite([Données amont], [agriculteurs, lots], [formats de PesagePro et LaboNote], gris-clair),
        boite([Données aval], [clients, commandes], [fichiers d'import pour Sage 100], gris-clair)),
      role[Chaque ESB est seul à toucher ses données (principe 1) et parle le format des applications conservées (principe 4).],
    )
  },
  kind: image,
  caption: [Qui appelle qui : Camunda n'appelle les ESB qu'à travers Kong],
) <fig-chaine>

Camunda n'appelle jamais un ESB directement et ne lit aucune base de données (principe 3). Chaque étape automatique passe par Kong et présente la clé d'accès de Camunda. Kong vérifie la clé et le groupe, puis transmet à l'ESB du domaine, qui seul touche ses données ou l'application conservée.

Trois règles de fiabilité s'appliquent à toutes les étapes automatiques :

- *Camunda enregistre l'étape avant d'appeler le service.* La personne qui termine sa tâche n'attend pas la suite, et une panne ne fait rien perdre : le dossier reprend à l'étape enregistrée.
- *Trois essais, puis un incident.* Si le service répond par une erreur ou ne répond pas, Camunda fait trois essais à 10 secondes d'intervalle (la règle « 3 essais » de l'étape 2). Après le troisième échec, il ouvre un incident, visible dans Cockpit. Une fois la cause réglée, un clic sur « Retry » (relancer) reprend le dossier là où il s'était arrêté (@sec-incident).
- *Une réponse métier n'est pas une erreur.* Un agriculteur inconnu, l'absence de lot ou un certificat non conforme sont des réponses normales : le processus prend simplement un autre chemin.

// =====================================================================================
= P1 : réception et paiement des apports
// =====================================================================================

#en-bref[P1 suit un apport d'olives, de l'arrivée de l'agriculteur au moulin jusqu'à son paiement. Le processus est d'abord présenté en six étapes (@fig-p1-etapes), puis tel que Camunda l'exécute. Le principal changement : le paiement part dès l'analyse, en même temps que l'affectation au lot.]

== Le parcours en six étapes

#figure(
  grid(columns: (1fr, 13mm, 1fr), align: horizon, row-gutter: 3pt,
    etape(1, [Accueil et identification], "appro", (
      ([Personne], [tape le numéro de CIN de l'agriculteur. S'il est nouveau, saisit sa fiche, une seule fois.]),
      ([Système], [cherche l'agriculteur dans le référentiel ; crée sa fiche s'il est nouveau.]))),
    [], [],
    fleche-bas(), [], [],
    etape(2, [Pesée], "appro", (
      ([Personne], [saisit le numéro du bon de pesée et le poids net.]),
      ([Système], [enregistre la pesée, au format du logiciel de pesage PesagePro.]))),
    [], [],
    fleche-bas(), [], [],
    etape(3, [Analyse et classement], "qualite", (
      ([Personne], [saisit l'acidité et les défauts visibles de l'échantillon.]),
      ([Système], [la table de décision classe l'apport : conforme, déclassé ou refusé.]))),
    fleche-cote([refusé], []),
    etape(4, [Refus de l'apport], "appro", (
      ([Personne], [informe l'agriculteur, avec le motif donné par la table.]),
      ([Système], [clôt le dossier : l'apport n'entre dans aucun lot.]))),
    grid.cell(colspan: 3, align(center, text(size: 8.8pt, style: "italic", fill: olive-fonce)[conforme ou déclassé : les deux branches partent en même temps])),
    fleche-bas(), [], fleche-bas(),
    etape(5, [Affectation au lot], "production", (
      ([Système], [propose le lot de la catégorie de l'apport.]),
      ([Personne], [confirme le lot et la cuve.]),
      ([Système], [signale « lot disponible » à P2.]))),
    align(center + horizon, text(size: 9pt, style: "italic", fill: olive-fonce)[en même \ temps]),
    etape(6, [Bon d'achat et virement], "finance", service: [Approvisionnement, puis Finance & Comptabilité], (
      ([Système], [calcule le montant : poids × prix du kilo.]),
      ([Personne], [vérifie le bon d'achat et autorise le virement.]),
      ([Système], [enregistre le virement et dépose le fichier pour Sage.]))),
  ),
  kind: image,
  caption: [P1 en six étapes : qui fait quoi (couleur du département)],
) <fig-p1-etapes>

P1 reprend la vue 04 de l'étape 2 : les mêmes départements, les mêmes tâches et les mêmes décisions. L'exécution ajoute trois choses. Après chaque tâche humaine, une étape automatique enregistre le résultat dans l'ESB. Le classement de l'échantillon #etape-n(3) est fait par la table de décision du chapitre 6. Enfin, l'affectation au lot #etape-n(5) et le paiement #etape-n(6) partent en même temps : le paiement n'attend plus la Production, alors que cette attente faisait partie des 21 jours.

Un apport déclassé rejoint un lot d'huile lampante, payée moins cher : 0,950 TND le kilo d'olives, au lieu de 1,900 TND pour l'extra vierge et 2,400 TND pour l'extra vierge bio. À la fin de l'étape #etape-n(5), P1 envoie le message « Lot disponible », qui peut réveiller une commande en attente dans P2 (@sec-boucles).

== Les formulaires

Chaque tâche humaine a son formulaire, affiché dans la Tasklist. La @fig-tasklist montre l'écran tel que le voit le technicien de laboratoire. Les libellés de Camunda sont en anglais, sa langue par défaut (« My Tasks », « Complete ») ; les formulaires d'Oléa Sahel sont en français.

#ecran("figures/tl-p1-analyse.png", zone: (0, 0, 1400, 575), largeur: 164mm,
  reperes: ((1, 165, 163), (2, 545, 168), (3, 1012, 197), (4, 668, 349), (5, 832, 427), (6, 1213, 547)),
  notes: (
    [Le filtre « Tâches de mon département » : chaque employé ne voit que les tâches de son groupe.],
    [La tâche en attente, avec le processus auquel elle appartient (P1).],
    [Le département qui reçoit la tâche (Qualité & Laboratoire) ; le technicien l'a prise à son nom.],
    [Une donnée reprise de l'étape précédente, en lecture seule : le numéro de l'apport.],
    [Les deux seules données à saisir : l'acidité et la case « défauts visibles ».],
    [« Complete » (terminer) : Camunda passe aussitôt à l'étape suivante.],
  ))[La Tasklist vue par le technicien de laboratoire, à l'étape d'analyse] <fig-tasklist>

Une règle guide les formulaires : afficher ce qui est déjà connu, en lecture seule, et ne demander que la donnée nouvelle. Sur les 54 champs des formulaires de P1 et P2, 30 sont seulement affichés ; ils viennent des étapes précédentes ou des ESB.

Le CIN est tapé une seule fois, à l'arrivée. La fiche de l'agriculteur est remplie une seule fois dans sa vie : les apports suivants la retrouvent par le CIN. La pesée demande le numéro du bon et le poids net. L'analyse demande l'acidité et les défauts visibles. Le bon d'achat montre le montant calculé par l'ESB : le comptable vérifie et autorise, il ne recalcule rien.

== Le modèle exécuté par Camunda

Le modèle compte 6 tâches humaines, 7 étapes automatiques, 1 décision automatique, 1 envoi de message et 3 fins possibles : apport refusé, apport affecté à un lot, agriculteur payé. Il est réparti sur quatre couloirs, un par département.

Les figures @fig-p1-bpmn-1[] et @fig-p1-bpmn-2[] le montrent en deux parties, tel que Camunda l'exécute. Les ronds numérotés renvoient aux étapes de la @fig-p1-etapes ; l'encadré sous la @fig-p1-bpmn-1 explique les symboles. Toutes les étapes automatiques de P1 appellent l'ESB amont, sauf le virement : il relève de la Finance, donc du domaine aval, et passe lui aussi par Kong. La liste des éléments, avec le service que chacun appelle, est en @ann-p1.

#page-paysage[
  #figure(kind: image, {
    partie-bpmn(svg-p1, (188, 75, 1560, 525), 250mm / 1372,
      reperes: ((1, 380, 109), (2, 1130, 109), (3, 1430, 369)))
    v(6mm)
    legende-bpmn
  }, caption: [P1 tel que Camunda l'exécute, partie 1 : de l'arrivée de l'agriculteur au prélèvement de l'échantillon]) <fig-p1-bpmn-1>
]

#page-paysage[
  #figure(kind: image, {
    let e = 247mm / 1432
    grid(columns: 2, column-gutter: 3mm,
      partie-bpmn(svg-p1, (188, 75, 222, 825), e),
      partie-bpmn(svg-p1, (1545, 75, 2943, 825), e,
        reperes: ((3, 1580, 369), (4, 1880, 214), (5, 2330, 539), (6, 2330, 109), (6, 2480, 689))))
  }, caption: [P1 tel que Camunda l'exécute, partie 2 : du classement de l'échantillon au paiement]) <fig-p1-bpmn-2>
]

// =====================================================================================
= P2 : traitement des commandes export
// =====================================================================================

#en-bref[P2 suit une commande export, de la commande du client jusqu'à l'encaissement. Deux situations obligent à attendre ou à recommencer : aucun lot n'est disponible, ou le certificat d'analyse est refusé. C'est le moteur qui s'en souvient, plus une personne.]

== Le parcours en sept étapes

#figure(
  grid(columns: (1fr, 16mm, 1fr), align: horizon, row-gutter: 3pt,
    etape(1, [Commande reçue], "commercial", (
      ([Personne], [choisit le client dans la liste, la catégorie d'huile et la quantité.]),
      ([Système], [enregistre la commande.]))),
    [], [],
    fleche-bas(), [], [],
    etape(2, [Réservation d'un lot], "production", (
      ([Système], [cherche un lot de la bonne catégorie qui couvre la quantité, sans les lots déjà refusés, et le réserve.]),)),
    fleche-cote([aucun lot], [retour], signe: sym.arrows.rl),
    etape(3, [Pas de lot disponible], "production", (
      ([Personne], [planifie une production et informe le client du délai.]),
      ([Système], [attend un jour, ou le message « lot disponible » de P1, puis revient à l'étape 2.]))),
    fleche-bas(note: [lot réservé]), [], [],
    etape(4, [Certificat d'analyse], "qualite", (
      ([Système], [compare l'acidité maximale des apports du lot à la limite de sa catégorie.]),
      ([Personne], [signe le certificat ou le refuse.]))),
    fleche-cote([refusé], [retour], signe: sym.arrows.rl),
    etape(5, [Certificat refusé], "production", (
      ([Système], [rend le lot au stock, l'exclut pour cette commande, puis revient à l'étape 2.]),)),
    fleche-bas(note: [certificat signé]), [], [],
    etape(6, [Conditionnement et douane], "logistique", (
      ([Personne], [saisit l'emballage, le nombre de colis et le poids, puis le numéro de la déclaration d'exportation.]),
      ([Système], [établit la liste de colisage avec le numéro de lot, puis enregistre la déclaration.]))),
    [], [],
    fleche-bas(), [], [],
    etape(7, [Facture et encaissement], "finance", (
      ([Système], [émet la facture et dépose le fichier pour Sage.]),
      ([Personne], [saisit l'avis de paiement reçu de la banque.]),
      ([Système], [enregistre l'encaissement : la commande est payée.]))),
    [], [],
  ),
  kind: image,
  caption: [P2 en sept étapes : le chemin principal à gauche, les deux boucles à droite],
) <fig-p2-etapes>

P2 reprend la vue 05 de l'étape 2, avec ses cinq départements : Commercial & Export, Production, Qualité & Laboratoire, Logistique & Conditionnement, Finance & Comptabilité. La commande est d'abord enregistrée sans lot #etape-n(1), puis la réservation est demandée à part #etape-n(2). Les deux boucles peuvent ainsi retenter la réservation sans créer une seconde commande.

Dans l'ESB aval, la commande change de statut à chaque étape : ENREGISTREE, puis CONFIRMEE quand un lot est réservé (ou EN_ATTENTE_PRODUCTION s'il n'y en a pas), EXPEDIEE après la déclaration d'exportation, FACTUREE, et enfin PAYEE.

== Les deux boucles et le minuteur <sec-boucles>

*Pas de lot disponible.* Si aucun lot de la catégorie ne couvre la quantité, la commande passe en attente de production dans l'ESB aval. La Production reçoit la tâche « Planifier une production et informer le client du délai » #etape-n(3). Le processus attend ensuite le premier de deux événements :

- le minuteur « Délai de relance écoulé » : un jour en exploitation, une minute en démonstration ;
- le message « Lot disponible », envoyé par P1 quand un apport rejoint un lot de la même catégorie. Toutes les commandes en attente de cette catégorie sont alors réveillées.

Dans les deux cas, la réservation est retentée. Une commande en attente n'est ni perdue ni oubliée : c'est le moteur qui s'en souvient, plus une personne. Dans le scénario 6 (@tab-scenarios), le minuteur a relancé la réservation sans succès, puis un apport bio de Salma Jemli dans P1 a réveillé la commande. Elle a réservé le nouveau lot LOT-2026-EEE6 et a suivi le reste du parcours jusqu'au paiement.

*Certificat non conforme.* L'ESB amont établit le certificat du lot : l'acidité maximale de ses apports, comparée à la limite de sa catégorie (0,8 % pour l'extra vierge et le bio, 3,3 % pour la lampante). Le responsable qualité lit l'avis, puis signe ou refuse #etape-n(4). En cas de refus, le lot est rendu au stock et exclu pour cette commande, puis la réservation repart sans lui #etape-n(5). Dans le scénario 5, le lot LOT-2026-003 a été refusé (acidité de 0,95 %, au-dessus de 0,8 %) ; le lot LOT-2026-002 (0,6 %) a été réservé, signé, expédié et payé.

Ces deux boucles justifiaient un moteur de workflow dès l'étape 2. Une commande peut rester ouverte plusieurs jours : il faut se souvenir de l'endroit où elle en est et la relancer au bon moment, ce qu'un simple enchaînement d'appels ne sait pas faire.

== Les formulaires

Le formulaire de démarrage propose la liste des clients, lue dans l'ESB aval à travers Kong : le chargé de clientèle choisit un client, il ne le ressaisit pas (principe 1). Il ajoute la catégorie d'huile et la quantité (@fig-commande).

Les autres formulaires suivent la même règle que ceux de P1. Le certificat affiche le lot, le nombre d'apports, l'acidité maximale, la limite et l'avis de l'ESB ; seule la décision est à choisir (@fig-certificat). Le conditionnement demande le type d'emballage, le nombre de colis et le poids brut. La douane demande le numéro de déclaration donné par le portail de la douane. L'encaissement affiche la facture, le montant et la devise, et demande la référence de l'avis de la banque et le montant reçu.

#ecran("figures/tl-p2-certificat.png", zone: (586, 85, 1400, 760), largeur: 138mm,
  reperes: ((1, 690, 349), (2, 874, 427), (3, 748, 574), (4, 826, 653), (5, 1222, 738)),
  notes: (
    [Le lot réservé pour la commande.],
    [Le nombre d'apports du lot (3), leur acidité maximale (0,4 %) et la limite de la catégorie (0,8 %).],
    [L'avis calculé par l'ESB amont.],
    [La seule décision à prendre : signer, ou refuser (le lot est alors libéré et un autre est réservé).],
    [« Complete » (terminer).],
  ))[Formulaire du responsable qualité : le certificat est calculé, seule la décision est à prendre] <fig-certificat>

== Le modèle exécuté par Camunda

Le modèle compte 5 tâches humaines, 8 étapes automatiques, un minuteur, une attente de message et deux boucles. Les figures @fig-p2-bpmn-1[] et @fig-p2-bpmn-2[] le montrent en deux parties ; les ronds numérotés renvoient aux étapes de la @fig-p2-etapes, et les symboles sont expliqués sous la @fig-p1-bpmn-1. La liste des éléments, avec le service que chacun appelle, est en @ann-p2.

#page-paysage[
  #figure(kind: image,
    partie-bpmn(svg-p2, (155, 75, 1440, 745), 250mm / 1285,
      reperes: ((1, 380, 99), (2, 680, 282), (3, 822, 392), (4, 980, 599), (5, 1280, 282))),
    caption: [P2 tel que Camunda l'exécute, partie 1 : de la commande à la signature du certificat, avec les deux boucles]) <fig-p2-bpmn-1>
]

#page-paysage[
  #figure(kind: image, {
    let e = 247mm / 1282
    grid(columns: 2, column-gutter: 3mm,
      partie-bpmn(svg-p2, (188, 575, 222, 1040), e),
      partie-bpmn(svg-p2, (1395, 575, 2643, 1040), e,
        reperes: ((6, 1430, 754), (7, 2030, 904))))
  }, caption: [P2 tel que Camunda l'exécute, partie 2 : du conditionnement à l'encaissement (trois derniers couloirs)]) <fig-p2-bpmn-2>
]

// =====================================================================================
= Les règles de décision <chap-dmn>
// =====================================================================================

#en-bref[Le classement d'un échantillon (conforme, déclassé ou refusé) était dans la tête du technicien. Il est maintenant écrit dans une table de décision, que le responsable qualité peut relire et que P1 applique à chaque apport.]

== La table « Classer l'échantillon »

Avant, le classement d'un échantillon était dans la tête du technicien et sur le bulletin papier. La table de décision l'écrit noir sur blanc. Elle suit le standard DMN, que Camunda exécute. Elle prend deux entrées, l'acidité (en % d'acide oléique) et la présence de défauts visibles, et rend deux résultats : le statut de l'apport et le motif à communiquer à l'agriculteur.

#figure(
  tableau((0.35fr, 1.3fr, 0.85fr, 0.95fr, 2.75fr),
    [N°], [Acidité (%)], [Défauts visibles], [Statut], [Motif],
    [1], [plus de 3,3], [–], [REFUSE], [Acidité supérieure à 3,3 % : olives impropres à la trituration],
    [2], [plus de 0,8, jusqu'à 3,3], [oui], [REFUSE], [Défauts visibles et acidité supérieure à 0,8 %],
    [3], [plus de 0,8, jusqu'à 3,3], [non], [DECLASSE], [Acidité entre 0,8 % et 3,3 % : huile lampante, prix réduit],
    [4], [0,8 ou moins], [oui], [DECLASSE], [Défauts visibles (olives abîmées) : huile lampante, prix réduit],
    [5], [0,8 ou moins], [non], [CONFORME], [Acidité d'au plus 0,8 % sans défaut : extra vierge],
  ),
  caption: [Les cinq règles de la table « Classer l'échantillon »],
) <tab-dmn>

Une seule règle peut s'appliquer à chaque échantillon (la politique « Unique » du standard DMN) : aucun cas n'est oublié, aucun n'est ambigu. Le seuil de 0,8 % est la limite de l'huile extra vierge. Au-delà de 3,3 %, l'huile ne pourrait pas être raffinée à un coût acceptable. Chaque règle porte une note qui explique son pourquoi, lisible par le responsable qualité dans Cockpit (@fig-cockpit-dmn).

== Le lien avec P1 et les tests

Dans P1, l'étape #etape-n(3) envoie à la table les deux valeurs saisies par le technicien. Le statut choisit le chemin suivant ; le motif s'affiche dans le formulaire de refus. Changer un seuil revient à modifier la table, sans toucher au processus.

La table est testée à deux niveaux. Un test automatique vérifie neuf cas qui couvrent les cinq règles et leurs limites (0,8 ; 0,81 ; 3,3 ; 3,31), ainsi que la présence d'un motif. La démonstration a ensuite fait tourner la table dans P1 : CONFORME pour Salah, DECLASSE pour Hedi Karray, REFUSE pour Fatma Trabelsi. Cockpit garde la trace de chaque évaluation, avec ses entrées et son résultat.

#ecran("figures/cockpit-dmn.png", zone: (282, 85, 1342, 835), largeur: 160mm,
  reperes: ((1, 662, 133), (2, 420, 176), (3, 818, 176), (4, 1275, 176), (5, 482, 513)),
  notes: (
    [« Hit Policy: Unique » : une seule règle s'applique à chaque échantillon.],
    [Les entrées (« When », « And ») : l'acidité et les défauts visibles.],
    [Les résultats (« Then », « And ») : le statut et le motif.],
    [La note qui explique chaque règle.],
    [« Decision Instances » : les 11 évaluations faites par les dossiers de P1, avec leur date.],
  ))[Cockpit : la table « Classer l'échantillon » et ses évaluations] <fig-cockpit-dmn>

// =====================================================================================
= Les évolutions des ESB
// =====================================================================================

#en-bref[Les ESB sont les interprètes entre Camunda et les applications. Pour les deux processus, ils gagnent deux services, Expéditions et Paiements, et quelques opérations. Les écritures comptables arrivent dans Sage 100 par fichier, sans modifier Sage.]

Les deux processus ont demandé neuf nouvelles opérations aux ESB. Les ESB passent de sept à neuf services, et de 19 à 28 opérations.

#figure(
  tableau((1fr, 0.6fr, 2.6fr, 1.6fr),
    [Service], [ESB], [Ce qu'il fait], [Nouveau à l'étape 3],
    [Agriculteurs], [amont], [lister, créer, lire une fiche], [recherche par CIN],
    [Apports], [amont], [enregistrer un apport, importer une pesée, lire], [bon d'achat],
    [Analyses], [amont], [enregistrer le résultat, affecter l'apport à un lot], [–],
    [Lots], [amont], [lister, lire, réserver, libérer, certificat, traçabilité], [libération, certificat],
    [Clients], [aval], [lister, créer, lire], [–],
    [Commandes], [aval], [enregistrer (avec ou sans lot), lire, réserver un lot], [réservation à part],
    [Factures], [aval], [émettre et exporter vers Sage, lire, traçabilité], [protection contre les doublons],
    [*Expéditions*], [aval], [liste de colisage, lire, déclaration d'exportation], [*service nouveau*],
    [*Paiements*], [aval], [virement à un agriculteur, encaissement d'un client, lire], [*service nouveau*],
  ),
  caption: [Les neuf services de l'étape 3],
) <tab-services>

*Le contrat d'abord.* Chaque changement commence par le contrat de l'ESB, écrit en RAML : la liste de ses opérations et le format des données échangées. Les types de données communs aux deux ESB sont dans un fichier partagé, identique dans les deux projets, ce qui a été vérifié en les comparant. Les nouveaux types gardent le vocabulaire commun (principe 2) : bon d'achat, certificat, expédition, déclaration d'export, paiement.

*Pas de doublon.* Après une panne, Camunda peut envoyer deux fois la même demande. Les ESB le prévoient : la seconde demande rend le résultat déjà enregistré au lieu d'en créer un autre. Il y a donc un seul bon d'achat par apport, une seule expédition et une seule facture par commande, et un seul paiement par référence.

== ESB amont : agriculteurs, bon d'achat, certificat, libération

- *Recherche d'un agriculteur par son CIN* (P1, étape #etape-n(1)). Un CIN inconnu donne une liste vide : c'est une réponse normale, qui mène à l'enregistrement de la fiche.
- *Bon d'achat* (P1, étape #etape-n(6)). Le montant est le poids multiplié par le prix du kilo de la catégorie du lot. Le bon est refusé si l'apport est refusé ou pas encore analysé.
- *Certificat d'analyse d'un lot* (P2, étape #etape-n(4)). L'ESB compare l'acidité maximale des apports du lot à la limite de sa catégorie.
- *Libération d'un lot* (P2, étape #etape-n(5)). Le lot revient en stock ; c'est impossible s'il est déjà expédié.

Les prix du kilo (2,400 TND pour l'extra vierge bio, 1,900 pour l'extra vierge, 0,950 pour la lampante) et les limites d'acidité des certificats sont dans le fichier de configuration de l'ESB, pas dans son code. Un changement de prix en cours de campagne ne demande aucune modification des processus. Les adresses et les réponses de ces opérations sont en @ann-esb.

== ESB aval : commandes et expéditions

- *Commande enregistrée sans lot, puis réservation à part* (P2, étapes #etape-n(1) et #etape-n(2)). Pour réserver, l'aval cherche un lot dans l'amont, sans les lots déjà refusés pour cette commande. S'il n'en trouve pas, la commande passe en attente de production. Si l'amont ne répond pas, l'aval renvoie une erreur et Camunda réessaie.
- *Liste de colisage* (P2, étape #etape-n(6)) : emballage, nombre de colis, poids brut et numéro de lot. Elle n'est possible que pour une commande confirmée.
- *Déclaration d'exportation* (P2, étape #etape-n(6)) : le numéro donné par le portail de la douane passe l'expédition à DEDOUANEE et la commande à EXPEDIEE.

Le service Expéditions remplace l'échange actuel entre le CRM Export, la logistique et GestExpé, qui passait par e-mail et par téléphone. Le numéro de lot voyage avec la liste de colisage : la chaîne d'identifiants de la vue 10 de l'étape 2 continue jusqu'au conteneur.

== ESB aval : paiements et exports vers Sage

Le service Paiements enregistre deux sortes de mouvements : le virement à un agriculteur, dont la référence est le bon d'achat, et l'encaissement d'un client, dont la référence est la facture. Pour un encaissement, l'aval vérifie la facture et le client, puis la commande passe à PAYEE. Trois règles protègent l'argent :

- un même paiement envoyé deux fois n'est enregistré qu'une fois : un nouvel essai de Camunda ne paie jamais deux fois ;
- une référence déjà payée à un autre bénéficiaire est refusée ;
- l'enregistrement, le changement de statut et le fichier pour Sage se font ensemble : tout ou rien.

Sage 100 n'est pas modifié (contrainte de l'étape 2). L'aval dépose un fichier au format d'import des écritures de Sage, que les comptables importent comme avant. Le tableau indique les écritures produites.

#figure(
  tableau((1.6fr, 1fr, 1.6fr, 1.6fr),
    [Opération], [Journal], [Débit], [Crédit],
    [Facture d'un client], [VTE (ventes)], [411000 Clients], [706000 Ventes],
    [Achat d'olives à un agriculteur], [ACH (achats)], [601000 Achats], [401000 Fournisseurs],
    [Virement à l'agriculteur], [BQ (banque)], [401000 Fournisseurs], [512000 Banque],
    [Encaissement d'un client], [BQ (banque)], [512000 Banque], [411000 Clients],
  ),
  caption: [Écritures exportées vers Sage 100],
) <tab-ecritures>

Après le paiement de Salah, l'ESB aval a déposé le fichier ci-dessous. Il se lit ainsi : deux lignes pour l'achat de ses 2 000 kg d'olives (journal ACH), puis deux lignes pour le virement de 4 800 TND (journal BQ). Les colonnes sont celles du format d'import de Sage.

#figure(
  {
    show table: set text(size: 8.4pt, hyphenate: false)
    show table.cell: set text(hyphenate: false)
    let lignes = csv("figures/sage-virement-salah.csv", delimiter: ";")
    tableau((0.75fr, 0.9fr, 1.05fr, 1.3fr, 1.15fr, 2.2fr, 0.6fr, 0.65fr), ..lignes.flatten())
  },
  caption: [Contenu exact du fichier déposé pour Sage après le paiement de Salah],
) <tab-sage-salah>

// =====================================================================================
= La passerelle Kong
// =====================================================================================

#en-bref[Kong est la porte unique des deux ESB. Il vérifie qui appelle, applique les droits de chacun et note chaque appel dans un journal. Il ajoute moins de 4 ms à chaque appel.]

Kong 3.9 (open source) est la passerelle API prévue dans les vues 07 et 09 de l'étape 2. Il tourne sans base de données : toute sa configuration tient dans un seul fichier, rangé avec le reste du projet et relu à chaque démarrage. Pour une DSI de trois personnes, c'est un fichier à relire, pas un serveur de plus à administrer.

== Qui peut appeler quoi

Chaque application qui appelle Kong y est déclarée comme *consommateur*, avec sa propre clé d'accès et un groupe. Le groupe décide des domaines ouverts.

#figure(
  tableau((1.25fr, 1.65fr, 1.45fr, 1.55fr),
    [Consommateur], [Usage], [Domaine amont \ (agriculteurs, apports, lots)], [Domaine aval \ (clients, commandes, factures...)],
    [Camunda], [toutes les étapes automatiques de P1 et P2], [oui], [oui],
    [Importateur nordique], [exemple de client externe], [non : l'amont n'est pas ouvert à l'extérieur], [oui, au plus 10 appels par minute],
    [Formulaires de la Tasklist], [liste des clients au démarrage de P2], [non], [oui],
  ),
  caption: [Droits de chaque consommateur déclaré dans Kong],
) <tab-acces>

Sans clé, aucun appel ne passe. Les clés du dépôt sont des clés de test, marquées comme telles ; en exploitation, elles viendraient d'un coffre de secrets.

Les formulaires de la Tasklist lisent la liste des clients depuis le navigateur de l'employé. Deux réglages le permettent : Kong accepte les appels venant des pages de Camunda (le réglage CORS), et les pages de Camunda ont le droit d'appeler Kong. Ce second réglage est fait dans le serveur de Camunda, hors du dépôt ; le README le décrit.

== Le journal des appels

Kong note chaque appel : l'heure, qui appelle, la demande, la réponse et le temps passé. Ce journal de tous les échanges sert de preuve d'audit pour l'ISO 22000. Le tableau en montre un extrait, avec ce que chaque ligne veut dire. Chaque réponse porte un code : 200 ou 201 si la demande est acceptée, un autre nombre si elle est refusée ou si l'ESB ne répond pas (le lexique, en @ann-lexique, les explique tous).

#[
#show figure.where(kind: table): set block(breakable: true)
#figure(
  tableau((0.75fr, 1.3fr, 1.65fr, 0.55fr, 2.4fr),
    [Heure], [Qui appelle], [Demande], [Code], [Ce que cela veut dire],
    groupe(5)[Passage à la main de P1 puis de P2],
    [21:57:37], [Camunda], [chercher un agriculteur (amont)], [200], [Accepté : P1 cherche l'agriculteur par son CIN],
    [21:58:14], [Camunda], [créer un agriculteur (amont)], [201], [Accepté : la fiche du nouvel agriculteur est créée],
    [22:00:22], [Camunda], [enregistrer un paiement (aval)], [201], [Accepté : le virement à l'agriculteur est enregistré],
    [22:04:07], [Formulaires], [lire les clients (aval)], [200], [Accepté : le formulaire de P2 affiche la liste des clients],
    [22:06:46], [Camunda], [émettre une facture (aval)], [201], [Accepté : la facture de la commande est émise],
    groupe(5)[Panne de l'ESB amont (scénario 7)],
    [21:40:09], [Camunda], [chercher un agriculteur (amont)], [502], [ESB injoignable : premier essai en échec],
    [21:40:24], [Camunda], [même demande], [502], [Deuxième essai, toujours en échec],
    [21:40:39], [Camunda], [même demande], [502], [Troisième essai : Camunda ouvre un incident],
    groupe(5)[Contrôles d'accès et doublons],
    [21:55:24], [(personne)], [lire les lots (amont)], [401], [Refusé : appel sans clé ; l'ESB n'est pas appelé],
    [21:55:24], [Importateur], [lire les lots (amont)], [403], [Refusé : l'importateur n'a pas accès au domaine amont],
    [21:55:24], [Camunda], [lire les lots (amont)], [200], [Accepté : la même demande, avec la clé de Camunda],
    [21:55:24], [Camunda], [bon d'achat, deux fois], [201 \ 200], [Le bon est créé, puis le même bon est rendu : pas de doublon],
    [21:55:29], [Importateur], [lire les clients (aval)], [429], [Refusé : plus de 10 appels dans la minute],
  ),
  caption: [Extrait du journal de Kong, avec la signification de chaque ligne],
) <tab-journal>
]

Les demandes refusées n'atteignent jamais l'ESB. Le journal montre aussi le coût de la passerelle : Kong lui-même compte en moyenne 0,6 ms par appel ; le reste du temps est celui de l'ESB (@sec-cout-kong). Le journal brut complet est dans le fichier `rapport/figures/journal-kong.txt`.

// =====================================================================================
= Le parcours de bout en bout
// =====================================================================================

#en-bref[L'histoire de l'étape 2 (Salah, l'importateur, l'auditeur) a été jouée dans le système, à la main puis par script. Sept scénarios couvrent tous les chemins des deux processus ; tous ont donné le résultat attendu.]

L'étape 2 racontait une histoire : Salah apporte ses olives, un importateur du nord de l'Europe commande de l'huile bio, et un auditeur remonte un an plus tard de la facture à Salah. À l'étape 3, cette histoire a été jouée pour de vrai : d'abord à la main dans la Tasklist, avec les utilisateurs des départements, puis par un script de démonstration.

== Décembre : Salah apporte ses olives

Salah Mabrouk arrive au moulin avec 2 000 kg d'olives. L'agent de réception démarre P1 et tape son CIN. Le service Agriculteurs ne le connaît pas : la Tasklist propose « Enregistrer le nouvel agriculteur ». La fiche est créée une fois pour toutes (@fig-salah-fiche).

#ecran("figures/tl-p1-enregistrer-agriculteur.png", zone: (586, 85, 1400, 705), largeur: 132mm,
  reperes: ((1, 628, 328), (2, 718, 407), (3, 836, 644), (4, 1222, 685)),
  notes: (
    [Le CIN, tapé à l'arrivée, est repris en lecture seule.],
    [La fiche (nom, région, téléphone) est saisie une seule fois ; les apports suivants la retrouvent par le CIN.],
    [L'exploitation bio : elle décide du lot et du prix du kilo.],
    [« Complete » (terminer) : la fiche est créée dans le référentiel de l'ESB amont.],
  ))[Formulaire de l'agent de réception : Salah est inconnu, sa fiche est créée] <fig-salah-fiche>

L'agent pèse l'apport ; la pesée est envoyée à l'ESB amont au format du logiciel de pesage, et l'ESB la traduit dans le vocabulaire commun. Le technicien de laboratoire saisit une acidité de 0,35 % sans défaut (@fig-tasklist) : la table de décision répond CONFORME. Deux branches partent alors en même temps. Le chef de production confirme l'affectation au lot bio LOT-2026-001 et la cuve. Le comptable fournisseurs trouve le bon d'achat déjà calculé : 2 000 kg à 2,400 TND, soit 4 800 TND (@fig-bon-achat). Il valide : le virement est enregistré et le fichier pour Sage est déposé (@tab-sage-salah).

#ecran("figures/tl-p1-bon-achat.png", zone: (586, 85, 1400, 695), largeur: 132mm,
  reperes: ((1, 788, 328), (2, 869, 440), (3, 733, 553), (4, 871, 633)),
  notes: (
    [Les références du bon d'achat et de l'agriculteur.],
    [La catégorie du lot et le prix du kilo : 2,4 TND pour l'extra vierge bio.],
    [Le montant dû, calculé par l'ESB amont : 4 800 TND.],
    [La seule action du comptable : cocher pour autoriser le virement.],
  ))[Formulaire du comptable fournisseurs : le bon d'achat est déjà calculé] <fig-bon-achat>

Au lieu de passer par Excel, le papier et un fichier mensuel ressaisi dans Sage, le paiement de Salah suit l'analyse sans attente entre les départements.

== Quelques semaines plus tard : la commande de l'importateur

Nordisk Olivhandel AB, un importateur suédois, commande 500 litres d'extra vierge bio. Le chargé de clientèle export démarre P2 et choisit le client dans la liste lue à travers Kong (@fig-commande). La commande est enregistrée, puis l'ESB aval réserve le lot LOT-2026-001 auprès de l'amont : celui où se trouve l'apport de Salah, avec ceux de deux autres agriculteurs. L'ESB amont établit le certificat (acidité maximale de 0,4 %, sous la limite de 0,8 %) et le responsable qualité le signe (@fig-certificat). La logistique saisit le conditionnement, puis le numéro de la déclaration d'exportation. La facture de 6 000 EUR part vers Sage. À réception de l'avis de la banque, le comptable clients enregistre l'encaissement (@fig-encaissement) : la commande passe à PAYEE.

#ecran("figures/tl-p2-commande.png", zone: (250, 30, 1150, 460), largeur: 118mm,
  reperes: ((1, 333, 152), (2, 404, 231), (3, 397, 309), (4, 1101, 395)),
  notes: (
    [La liste des clients, lue dans l'ESB aval à travers Kong : le client est choisi, pas ressaisi.],
    [La catégorie d'huile commandée.],
    [La quantité, en litres.],
    [« Start » (démarrer) : la commande est enregistrée et P2 commence.],
  ))[Démarrage de P2 par le chargé de clientèle export] <fig-commande>

#ecran("figures/tl-p2-encaissement.png", zone: (586, 85, 1400, 680), largeur: 118mm,
  reperes: ((1, 793, 349), (2, 827, 495), (3, 704, 574), (4, 1222, 660)),
  notes: (
    [La facture, son montant et sa devise, repris de l'étape de facturation.],
    [La référence de l'avis de paiement reçu de la banque.],
    [Le montant effectivement reçu.],
    [« Complete » (terminer) : l'encaissement part vers Sage et la commande passe à PAYEE.],
  ))[Formulaire du comptable clients : l'encaissement de la facture] <fig-encaissement>

== Un an après : l'audit

Un auditeur bio demande d'où vient l'huile de la facture. Un seul appel au service Factures remonte de la facture à la commande, au lot, aux apports et aux trois agriculteurs : Mohamed Ben Salah, Salma Jemli et Salah Mabrouk. À travers Kong, la réponse arrive en 32 ms (médiane de 20 appels). Ce qui prenait deux à trois jours, en croisant trois applications, prend moins d'un dixième de seconde.

== Tous les chemins joués

L'histoire de Salah suit le chemin le plus simple. Le script de démonstration joue aussi tous les autres, sur des données remises à neuf, et vérifie chaque résultat dans les ESB, à travers Kong.

#figure(
  tableau((0.35fr, 2.2fr, 3.1fr),
    [N°], [Scénario et chemin], [Résultat vérifié],
    [1], [P1 : Salah, nouvel agriculteur bio, apport conforme], [Fiche créée ; apport dans le lot LOT-2026-001 ; 4 800 TND ; virement et fichier pour Sage],
    [2], [P1 : Hedi Karray, agriculteur connu, apport déclassé], [Aucune nouvelle fiche ; lot d'huile lampante ; 1 800 kg × 0,950 = 1 710 TND],
    [3], [P1 : Fatma Trabelsi, apport refusé], [Motif donné par la table ; fin « apport refusé » ; apport sans lot],
    [4], [P2 : 500 L de bio, lot disponible], [Lot LOT-2026-001 ; expédition dédouanée ; facture de 6 000 EUR ; commande payée ; Salah retrouvé par la traçabilité],
    [5], [P2 : 1 000 L, certificat non conforme], [LOT-2026-003 refusé et rendu au stock ; LOT-2026-002 réservé ; commande payée],
    [6], [P2 : 400 L de bio, pas de lot, minuteur, puis lot signalé par P1], [Commande en attente de production ; relance sans succès ; commande réveillée par le message de P1 ; nouveau lot ; commande payée],
    [7], [P1 : ESB amont arrêté pendant l'identification], [Trois essais, incident dans Cockpit, ESB relancé, « Retry » : apport repris sans perte],
  ),
  caption: [Les sept scénarios joués de bout en bout par le script de démonstration],
) <tab-scenarios>

Les trois chemins de P1 (agriculteur connu ou inconnu ; apport conforme, déclassé ou refusé) et les trois chemins de P2 (lot disponible ; pas de lot ; certificat non conforme) ont donc tous été joués. Les résultats ont été contrôlés dans les données des ESB, dans les fichiers pour Sage et dans Cockpit. Le script de l'étape 2, prolongé, appelle en plus chaque nouveau service directement à travers Kong.

// =====================================================================================
= Mesures et comparaison aux cibles
// =====================================================================================

#en-bref[Le système ne prend plus que quelques secondes par dossier ; la traçabilité d'une facture répond en 32 ms ; une panne ne fait rien perdre. Les cibles de 7 et 5 jours dépendent maintenant du travail des personnes : elles restent à mesurer pendant une campagne réelle.]

== Méthode

Un script lit l'historique de Camunda pour la démonstration du 6 décembre 2026, lancée à 21:41:52. Dans cette démonstration, le script fait les tâches humaines dès qu'elles apparaissent : les durées mesurées sont donc la part du système seul, sans le temps de travail des personnes. Les temps de réponse sont mesurés sur 20 appels, après un premier appel de mise en route ; on retient la médiane, la valeur du milieu de la série.

== Durée des dossiers et des étapes

#figure(
  tableau((1fr, 2fr, 0.8fr, 2.6fr),
    [Processus], [Dossier], [Durée], [Chemin suivi],
    [P1], [APPORT-SALAH], [4,1 s], [Nouvel agriculteur, apport conforme],
    [P1], [APPORT-KARRAY], [3,3 s], [Agriculteur connu, apport déclassé],
    [P1], [APPORT-TRABELSI], [2,3 s], [Apport refusé],
    [P1], [APPORT-JEMLI], [3,2 s], [Apport qui réveille la commande du scénario 6],
    [P2], [COMMANDE-NORDISK-500], [6,9 s], [Lot disponible],
    [P2], [COMMANDE-GOLDEN-1000], [8,9 s], [Deux certificats, deux réservations],
    [P2], [COMMANDE-NORTHERN-400], [85,3 s], [Comprend l'attente voulue du minuteur (1 minute en démonstration)],
  ),
  caption: [Durée de chaque dossier, tâches humaines faites aussitôt],
) <tab-durees>

Pour le dossier de Salah, les cinq tâches humaines totalisent 4,2 s : le temps que le script les prenne. Les huit étapes automatiques totalisent 0,5 s. Chaque passage d'un département à l'autre, qui prenait des jours avec le papier et l'e-mail, prend moins de deux dixièmes de seconde.

Prise une à une, une étape automatique dure entre 35 et 97 ms en moyenne, appel à travers Kong compris ; la table de décision et l'envoi du message, internes à Camunda, prennent 5 à 6 ms. La plus lente est la réservation d'un lot (164 ms au plus), parce qu'elle traverse les deux ESB : l'aval cherche puis réserve un lot dans l'amont. Toutes les autres restent sous 120 ms. Le détail des 17 étapes est en @ann-durees.

== Traçabilité et coût de la passerelle <sec-cout-kong>

La recherche de traçabilité, de la facture de l'importateur jusqu'aux trois agriculteurs du lot LOT-2026-001, a été chronométrée 20 fois à travers Kong : 29,8 ms au mieux, 31,7 ms en médiane, 34,0 ms au pire.

Pour isoler le coût de Kong, une même lecture (la liste des lots de l'ESB amont) a été chronométrée 20 fois en direct et 20 fois à travers Kong. La médiane passe de 10,6 ms à 14,3 ms : Kong ajoute 3,7 ms par appel, contrôle de la clé, des droits et journal compris. Le journal attribue 0,6 ms à Kong lui-même ; le reste vient du passage par le réseau de son conteneur. Ce coût est négligeable devant les cibles.

== Fiabilité : panne de l'ESB amont <sec-incident>

Le scénario 7 arrête l'ESB amont, puis démarre P1. L'étape « Identifier l'agriculteur » reçoit de Kong le code 502 : l'ESB ne répond pas.

#figure(
  tableau((1.3fr, 3fr),
    [Moment], [Ce qui se passe],
    [21:40:09], [Premier essai : Kong répond que l'ESB amont est injoignable],
    [21:40:24, 21:40:39], [Deuxième et troisième essais, toujours en échec (10 s d'attente, plus la prise en charge par le moteur)],
    [21:40:39], [Incident ouvert dans Cockpit, 30,2 s après le premier essai (@fig-incident)],
    [21:41:04], [ESB relancé, « Retry » demandé : l'incident est fermé après 24,7 s],
    [10,4 s plus tard], [Le moteur reprend le travail à sa prochaine échéance ; l'étape réussit],
    [Fin], [Dossier terminé normalement : pesée, analyse, lot et paiement ; aucun apport perdu],
  ),
  caption: [Chronologie de l'incident du scénario 7],
) <tab-incident>

#ecran("figures/cockpit-incident.png", zone: (282, 85, 1342, 665), largeur: 160mm,
  reperes: ((1, 395, 215), (2, 475, 511), (3, 450, 598), (4, 1255, 645)),
  notes: (
    [Le dossier est arrêté sur « Identifier l'agriculteur » ; le rond rouge signale l'incident.],
    [L'onglet « Incidents » du dossier.],
    [La cause : l'appel à l'ESB amont a échoué (Kong a répondu 502).],
    [Le bouton de relance (« Retry ») : un clic, une fois l'ESB redémarré, et le dossier reprend.],
  ))[Cockpit : le dossier de P1 arrêté par la panne, avec son incident et le bouton de relance] <fig-incident>

Sans moteur de workflow, cet apport aurait été perdu ou ressaisi. Avec Camunda, le dossier s'arrête à l'étape en échec, l'incident est visible par l'administrateur du SI et la reprise se fait d'un clic, sans double saisie et sans double paiement (les ESB ignorent les demandes en double, chapitre 7).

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
) <tab-cibles>

*Ce que la démonstration prouve.* La traçabilité est atteinte avec une très large marge. Les passages entre départements, qui faisaient l'essentiel des 21 et 12 jours, ne coûtent plus que quelques dizaines de millisecondes. Aucune donnée n'est ressaisie. Une panne ne fait rien perdre.

*Ce qu'elle ne prouve pas.* Les cibles de 7 et 5 jours. Elles dépendent maintenant des tâches humaines et physiques (analyser, conditionner, transporter, dédouaner) et des délais de la banque et du client, qu'une démonstration ne mesure pas. Pour les vérifier, il faudra relever les durées réelles dans l'historique de Camunda pendant la prochaine campagne : Cockpit donne la durée de chaque tâche, donc l'endroit exact où le temps se perd.

// =====================================================================================
= Limites connues et étape 4
// =====================================================================================

#en-bref[Les limites ci-dessous sont connues et assumées. Chacune a sa suite prévue, la plupart à l'étape 4.]

#figure(
  tableau((1.35fr, 2.5fr, 2.3fr),
    [Limite], [Situation actuelle], [Suite prévue],
    [Pas de broker entre les domaines], [Le message « Lot disponible » reste interne à Camunda ; les ESB s'appellent directement], [Étape 4 : les événements « apport analysé » et « lot réservé » publiés sur un broker de messages],
    [SCADA non raccordé], [Les volumes triturés ne remontent pas encore], [Étape 4 : lecture des fichiers du SCADA par l'ESB amont],
    [Bases de démonstration], [Les ESB gardent leurs données en mémoire : un redémarrage les remet à zéro], [Étape 4 : MySQL, une base par domaine (vue 09)],
    [Statut du lot après expédition], [À l'amont, un lot expédié reste « réservé » : l'information « expédié » n'est pas encore transmise], [Événement « lot expédié » par le broker, à l'étape 4],
    [Clés de test], [Écrites dans la configuration de Kong, dans celle de l'application Camunda et dans le formulaire de démarrage de P2, que lit le navigateur], [Coffre de secrets ; liste des clients fournie par le serveur, ou jeton d'accès OAuth],
    [Réglages hors du dépôt], [Deux réglages de sécurité du serveur de Camunda : l'appel de Kong depuis ses pages, les noms d'utilisateur autorisés], [Décrits dans le README ; à intégrer dans une image du serveur],
    [Mises à jour à chaud de Mule], [Après plusieurs mises à jour sans arrêt, Mule manque de mémoire et doit être redémarré], [En exploitation, installation des ESB au démarrage de Mule],
    [Une seule instance de Kong], [Si elle s'arrête, plus aucun appel ne passe], [Plusieurs instances derrière un répartiteur de charge (étape 2)],
    [Cibles de 7 et 5 jours], [Seule la part du système est mesurée], [Mesure en campagne réelle, par l'historique de Camunda],
    [Modèle ArchiMate], [L'export du modèle d'architecture n'est pas encore dans le dépôt], [À déposer avec les livrables du projet],
  ),
  caption: [Limites connues de l'étape 3 et suite prévue],
) <tab-limites>

L'étape 4 suit le TP4, l'intégration du BPM et des ESB. Elle reprend les travaux que l'étape 3 n'a pas faits : le broker de messages entre les deux domaines, avec les événements « apport analysé » et « lot réservé » ; le raccordement du SCADA ; des bases MySQL à la place des bases de démonstration. Elle devra aussi remplacer les clés de test par une vraie gestion des secrets, et mesurer les processus pendant une campagne pour vérifier les cibles de 7 et 5 jours sur des tâches humaines réelles.

// =====================================================================================
// Annexes : numérotation A, B ; figures et tableaux « Tableau B.1 »
// =====================================================================================
#set heading(numbering: "A.1")
#counter(heading).update(0)
#motif.update("A.1")

= Lexique <ann-lexique>

Les termes sont rangés par ordre alphabétique. Les mots en gras dans une explication renvoient à une autre entrée.

#[
  #set text(size: 10pt)
  #tableau((1.3fr, 4fr),
    [Terme], [Explication],
    [Aiguillage], [Point d'un processus où un seul chemin est pris selon une condition, ou d'où plusieurs chemins partent en même temps. Le standard BPMN l'appelle « passerelle » ; ce dossier garde le mot « passerelle » pour *Kong*.],
    [API], [Interface qui permet à une application d'en appeler une autre par le réseau.],
    [BPMN], [Standard de dessin des processus (tâches, aiguillages, couloirs). Camunda exécute directement ces schémas.],
    [Broker de messages], [Logiciel qui transmet des messages entre applications, sans qu'elles s'appellent directement. Prévu à l'étape 4.],
    [Camunda 7], [Moteur de workflow open source qui exécute P1 et P2. Ses écrans sont la *Tasklist*, *Cockpit* et Admin.],
    [Clé d'accès], [Code secret propre à chaque application qui appelle *Kong*. Sans clé, l'appel est refusé.],
    [Cockpit], [Écran de Camunda pour suivre les dossiers, les décisions et les *incidents*.],
    [Code de réponse], [Nombre renvoyé avec chaque réponse. 200 et 201 : accepté (201 : créé). 401 : pas de clé. 403 : accès interdit à ce groupe. 404 : introuvable. 409 : demande en conflit avec l'état des données (par exemple un bon d'achat pour un apport refusé). 429 : trop d'appels. 502 et 503 : service injoignable.],
    [Consommateur], [Application déclarée dans Kong, avec sa *clé d'accès* et son groupe.],
    [CORS], [Réglage qui autorise une page web à appeler un autre serveur : ici, les formulaires de Camunda appellent Kong.],
    [Couloir], [Bande horizontale d'un schéma BPMN, une par département.],
    [DMN], [Standard des tables de décision. Camunda les exécute (chapitre 6).],
    [Domaines amont et aval], [Les deux parties du SI. Amont : agriculteurs, apports, analyses, lots. Aval : clients, commandes, expéditions, factures, paiements.],
    [Dossier (instance)], [Une exécution d'un processus : un apport pour P1, une commande pour P2.],
    [ESB], [Bus de services : logiciel qui traduit les échanges entre applications. Oléa Sahel en a deux, amont et aval, construits avec *Mule*.],
    [Étape automatique], [Étape faite par le système, qui appelle un service à travers Kong. BPMN l'appelle « tâche de service ».],
    [H2], [Base de données de démonstration, gardée en mémoire.],
    [Incident], [Arrêt d'un dossier après trois essais en échec. Il s'affiche dans *Cockpit* et attend une relance (« Retry »).],
    [Journal des appels], [Liste de tous les appels reçus par Kong : heure, appelant, demande, réponse, durée.],
    [Kong], [Passerelle API open source : porte d'entrée unique des ESB. Elle vérifie la clé, les droits et le nombre d'appels, et note chaque appel.],
    [Limite de débit], [Nombre maximal d'appels par minute accordé à un consommateur.],
    [Médiane], [Valeur du milieu d'une série de mesures ; moins sensible qu'une moyenne aux valeurs extrêmes.],
    [Minuteur], [Attente d'un délai dans un processus.],
    [ms], [Milliseconde : un millième de seconde.],
    [Mule], [Logiciel open source qui fait tourner les deux ESB.],
    [PesagePro, LaboNote], [Logiciels de pesage et de laboratoire déjà en place ; l'ESB amont parle leur format (principe 4).],
    [RAML], [Langage qui décrit le contrat d'un ESB : ses opérations et le format des données.],
    [Sage 100], [Logiciel de comptabilité d'Oléa Sahel, conservé. Il reçoit des fichiers d'import.],
    [Service], [Ensemble d'opérations d'un ESB sur un objet métier : Agriculteurs, Lots, Paiements...],
    [Tâche humaine], [Étape faite par une personne, dans la *Tasklist*.],
    [Tasklist], [Écran de Camunda où chaque employé trouve et remplit les tâches de son département.],
    [Tomcat], [Serveur qui fait tourner Camunda.],
    [Vue], [Schéma numéroté du dossier de l'étape 2 (par exemple la vue 04 pour P1).],
    [WAR], [Fichier unique qui contient une application web en Java ; on l'installe en le copiant dans le serveur.],
  )
]

= Détail technique

Cette annexe réunit les noms de fichiers, les adresses des services et les réglages, pour l'équipe technique. Les chemins sont relatifs à la racine du dépôt.

== L'application de processus et ses réglages <ann-application>

L'application est un projet Maven, `camunda/oleasahel-processus`, qui produit un seul fichier WAR.

#figure(
  tableau((1.15fr, 1.9fr, 2.2fr),
    [Élément], [Fichier], [Rôle],
    [Processus P1], [`p1-apports.bpmn`], [Réception et paiement des apports (vue 04)],
    [Processus P2], [`p2-commande.bpmn`], [Traitement d'une commande export (vue 05)],
    [Table de décision], [`classer-echantillon.dmn`], [Classement de l'échantillon (chapitre 6)],
    [Formulaires], [13 fichiers `forms/*.html`], [Un par tâche humaine et par démarrage de processus],
    [Application], [`OleaSahelApplication`], [Déclare l'application et déploie les ressources],
    [Configuration], [`ConfigurationPasserelle`, `oleasahel.properties`], [Adresse de Kong, clé du consommateur, délai de relance de P2],
    [Événement], [`SignalerLotDisponible`], [Message « Lot disponible » de P1 vers P2],
    [Tests], [`ClasserEchantillonTest`, `DeploiementProcessusTest`], [13 tests automatiques, tous réussis (`mvnw test`)],
  ),
  caption: [Contenu de l'application de processus],
) <tab-application>

*Configuration.* Au démarrage de chaque dossier, `ConfigurationPasserelle` lit `oleasahel.properties` et donne au dossier deux variables, `apiBase` (l'adresse de Kong) et `apiKey` (la clé de Camunda). Une variable d'environnement les remplace sans reconstruire le WAR.

*Étapes automatiques.* Chacune est un connecteur HTTP de Camunda dont l'adresse commence par `${apiBase}` et qui porte la clé dans l'en-tête `apikey`. Réglages communs : `camunda:asyncBefore="true"` (l'étape est enregistrée avant l'appel) ; `failedJobRetryTimeCycle` à `R3/PT10S` (trois essais à 10 s d'intervalle) ; un script qui lève une erreur si le code de réponse n'est pas de la famille 2xx, ce qui déclenche les essais puis l'incident.

*Autres fichiers.* `camunda/setup-users.sh` crée groupes, utilisateurs, droits et filtre par l'API REST de Camunda. `demo-camunda.sh` joue les sept scénarios ; `demo.sh` appelle chaque service à travers Kong ; `mesures.sh` lit l'historique de Camunda et chronomètre les appels. Les ESB sont dans `esb-amont` et `esb-aval`, la configuration de Kong dans `gateway/kong.yml`.

== Groupes et utilisateurs <ann-utilisateurs>

#figure(
  tableau((1.4fr, 1.55fr, 2.15fr, 0.85fr),
    [Groupe], [Couloir BPMN], [Utilisateurs], [Démarre],
    [`approvisionnement`], [Approvisionnement agricole], [`agent.reception`, `resp.appro`], [P1],
    [`qualite`], [Qualité & Laboratoire], [`technicien.labo`, `resp.qualite`], [–],
    [`production`], [Production (Huilerie)], [`chef.production`], [–],
    [`commercial`], [Commercial & Export], [`charge.export`], [P2],
    [`logistique`], [Logistique & Conditionnement], [`agent.logistique`, `declarant.douane`], [–],
    [`finance`], [Finance & Comptabilité], [`comptable.fournisseurs`, `comptable.clients`], [–],
    [`camunda-admin`], [(administration du SI)], [`admin.si`], [Cockpit, Admin],
  ),
  caption: [Groupes et utilisateurs créés dans Camunda],
) <tab-groupes>

Une tâche est proposée à un groupe par l'attribut `candidateGroups`, jamais à une personne fixe. Le filtre partagé « Tâches de mon département » sélectionne les tâches des groupes de l'utilisateur connecté.

== P1 : éléments et appels <ann-p1>

Toutes les adresses commencent par celle de Kong (`http://localhost:8000/api`).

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
) <tab-p1>

Conditions des aiguillages : `${agriculteurConnu}` (résultat de la recherche par CIN) ; `${statutAnalyse == ...}` (résultat de la table DMN : CONFORME, DECLASSE ou REFUSE). L'aiguillage parallèle lance ensemble la branche Production et la branche du bon d'achat.

== P2 : éléments et appels <ann-p2>

#figure(
  tableau((2.05fr, 1.1fr, 0.95fr, 2.8fr),
    [Élément de P2], [Couloir], [Type], [Service et appel à travers Kong],
    [Commande reçue d'un client], [Commercial], [démarrage], [Formulaire ; liste des clients : `GET /aval/clients`],
    [Enregistrer et confirmer la commande], [Commercial], [service], [Commandes : `POST /aval/commandes?reserver=false`],
    [Réserver un lot d'huile disponible], [Production], [service], [Commandes, puis Lots de l'amont : `POST /aval/commandes/{id}/reservation`],
    [Planifier une production et informer le client du délai], [Production], [humaine], [–],
    [Délai de relance écoulé], [Production], [minuteur], [`${delaiRelance}` : `P1D` (un jour) en exploitation, `PT1M` (une minute) en démonstration],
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
) <tab-p2>

Conditions des aiguillages : `${lotId != null}` (un lot est réservé) ; `${certificatValide}` (le certificat est signé). Les lots déjà refusés sont passés dans la demande de réservation pour que l'aval ne les propose plus. Le délai `delaiRelance` est lu dans `oleasahel.properties`.

== Opérations ajoutées aux ESB <ann-esb>

#figure(
  tableau((2.1fr, 1.3fr, 2.8fr),
    [Opération], [Utilisée par], [Règle et réponses],
    [`GET /agriculteurs?cin=`], [P1, Identifier l'agriculteur], [Liste vide si le CIN est inconnu : réponse métier, pas une erreur],
    [`POST /apports/{id}/bon-achat`], [P1, Calculer le montant dû], [Montant = poids × prix du kilo de la catégorie du lot. Un seul bon par apport : 201, puis 200 et le même bon si la demande est rejouée. 409 si l'apport est refusé ou pas encore analysé],
    [`GET /lots/{id}/certificat`], [P2, Délivrer le certificat], [Acidité maximale des apports du lot, comparée à la limite de sa catégorie. 404 si le lot est inconnu],
    [`DELETE /lots/{id}/reservation`], [P2, Libérer le lot], [Le lot revient en stock ; rejouable. 409 si le lot est déjà expédié],
  ),
  caption: [Opérations ajoutées à l'ESB amont],
) <tab-ops-amont>

#figure(
  tableau((1.95fr, 1.3fr, 2.85fr),
    [Opération], [Utilisée par], [Règle et réponses],
    [`POST /commandes?reserver=false`], [P2, Enregistrer la commande], [La commande est enregistrée sans lot ; la réservation suit],
    [`POST /commandes/{id}/reservation`], [P2, Réserver un lot], [L'aval cherche un lot dans l'amont, sans les lots exclus, et le réserve. Sans lot : EN_ATTENTE_PRODUCTION. 503 si l'amont ne répond pas],
    [`POST /expeditions`], [P2, Liste de colisage], [Emballage, nombre de colis, poids brut, lot. Une expédition par commande (rejouable). 409 si la commande n'est pas confirmée],
    [`PUT /expeditions/{id}/declaration`], [P2, Déclaration d'exportation], [Le numéro du portail de la douane passe l'expédition à DEDOUANEE et la commande à EXPEDIEE. 409 si un autre numéro est déjà enregistré],
    [`POST /factures`], [P2, Émettre la facture], [Commande confirmée ou expédiée. Une commande déjà facturée renvoie sa facture (200) sans second export],
    [`POST /paiements`], [P1 et P2], [Virement (référence : bon d'achat) ou encaissement (référence : facture). Rejouable sur le couple (type, référence) ; 409 si la référence est déjà payée à un autre tiers. Enregistrement, statut et fichier Sage dans une même transaction],
  ),
  caption: [Opérations ajoutées ou modifiées dans l'ESB aval],
) <tab-ops-aval>

Les contrats sont dans `esb-amont/src/main/resources/api/amont.raml` et `esb-aval/src/main/resources/api/aval.raml` ; le fichier de types partagés `oleasahel-types.raml` est identique dans les deux projets. Les prix du kilo et les limites d'acidité sont dans le `config.properties` de chaque ESB.

== Configuration de Kong <ann-kong>

Kong 3.9 tourne sans base de données, dans le conteneur `oleasahel-kong` ; sa configuration déclarative est `gateway/kong.yml`.

#figure(
  tableau((1fr, 1.25fr, 3.1fr),
    [Route], [Cible], [Plugins et politiques],
    [`/api/amont/*`], [ESB amont (8091)], [`key-auth` (clé obligatoire) ; `acl` : groupe `interne` seulement],
    [`/api/aval/*`], [ESB aval (8092)], [`key-auth` ; `acl` : groupes `interne`, `importateurs`, `formulaires` ; `rate-limiting` à 10 appels par minute pour `importateur-nordique` ; `cors` pour l'origine de Camunda],
  ),
  caption: [Routes de Kong et plugins appliqués],
) <tab-routes>

Consommateurs : `camunda` (groupe `interne`), `importateur-nordique` (groupe `importateurs`), `formulaires-tasklist` (groupe `formulaires`). Le plugin `file-log` écrit chaque appel sur la sortie du conteneur : `docker logs oleasahel-kong` donne le journal complet.

== Durée des étapes automatiques <ann-durees>

#figure(
  tableau((3fr, 0.7fr, 0.95fr, 0.8fr),
    [Étape (appel Camunda → Kong → ESB, script compris)], [Fois], [Moyenne], [Max],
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
  caption: [Durée des étapes automatiques de P1 et P2],
) <tab-etapes>
