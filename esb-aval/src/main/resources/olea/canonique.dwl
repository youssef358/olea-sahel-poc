%dw 2.0
// Conversion des lignes de la base vers les types de l'API
fun norm(row) = row mapObject ((v, k) -> { (lower(k as String)): v })

fun bool(v) = (v as String default "") match {
    case "true" -> true
    case "1" -> true
    else -> false
}

fun ts(v) = if (v == null) null else (v as String {format: "yyyy-MM-dd'T'HH:mm:ss"})

fun newId(prefix: String) = prefix ++ "-" ++ upper((uuid() replace "-" with "")[0 to 5])

fun agriculteur(row) = do {
    var r = norm(row)
    ---
    { id: r.id, nom: r.nom, cin: r.cin, region: r.region, telephone: r.telephone, bio: bool(r.bio) }
}

fun apport(row) = do {
    var r = norm(row)
    ---
    { id: r.id, agriculteurId: r.agriculteur_id, dateApport: ts(r.date_apport), poidsKg: r.poids_kg,
      statut: r.statut, acidite: r.acidite, lotId: r.lot_id }
}

fun lot(row) = do {
    var r = norm(row)
    ---
    { id: r.id, categorie: r.categorie, volumeL: r.volume_l, statut: r.statut,
      commandeId: r.commande_id, dateCreation: ts(r.date_creation) }
}

fun client(row) = do {
    var r = norm(row)
    ---
    { id: r.id, raisonSociale: r.raison_sociale, pays: r.pays, email: r.email }
}

fun commande(row) = do {
    var r = norm(row)
    ---
    { id: r.id, clientId: r.client_id, categorie: r.categorie, quantiteL: r.quantite_l,
      lotId: r.lot_id, statut: r.statut, dateCommande: ts(r.date_commande) }
}

fun facture(row) = do {
    var r = norm(row)
    ---
    { id: r.id, commandeId: r.commande_id, montant: r.montant, devise: r.devise,
      dateFacture: ts(r.date_facture) }
}

// Étape 3 : bon d'achat (amont), expédition et paiement (aval)
fun bonAchat(row) = do {
    var r = norm(row)
    ---
    { id: r.id, apportId: r.apport_id, agriculteurId: r.agriculteur_id, categorie: r.categorie,
      poidsKg: r.poids_kg, prixKg: r.prix_kg, montant: r.montant, devise: r.devise, dateBon: ts(r.date_bon) }
}

fun expedition(row) = do {
    var r = norm(row)
    ---
    { id: r.id, commandeId: r.commande_id, clientId: r.client_id, lotId: r.lot_id, categorie: r.categorie,
      quantiteL: r.quantite_l, conditionnement: r.conditionnement, nombreColis: r.nombre_colis,
      poidsBrutKg: r.poids_brut_kg, statut: r.statut, numeroDeclaration: r.numero_declaration,
      dateExpedition: ts(r.date_expedition), dateDeclaration: ts(r.date_declaration) }
}

fun paiement(row) = do {
    var r = norm(row)
    ---
    { id: r.id, "type": r.type_paiement, reference: r.reference, tiersId: r.tiers_id, montant: r.montant,
      devise: r.devise, libelle: r.libelle, referenceBancaire: r.reference_bancaire,
      datePaiement: ts(r.date_paiement), fichierSage: r.fichier_sage }
}
