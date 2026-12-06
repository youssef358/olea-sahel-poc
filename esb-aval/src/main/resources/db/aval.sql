-- Base aval (MySQL 8 ou H2)
DROP TABLE IF EXISTS paiement;
DROP TABLE IF EXISTS expedition;
DROP TABLE IF EXISTS facture;
DROP TABLE IF EXISTS commande;
DROP TABLE IF EXISTS client;

CREATE TABLE client (
  id             VARCHAR(20)  PRIMARY KEY,
  raison_sociale VARCHAR(100) NOT NULL,
  pays           VARCHAR(50)  NOT NULL,
  email          VARCHAR(100)
);

CREATE TABLE commande (
  id            VARCHAR(30)   PRIMARY KEY,
  client_id     VARCHAR(20)   NOT NULL,
  categorie     VARCHAR(30)   NOT NULL,
  quantite_l    DECIMAL(10,2) NOT NULL,
  lot_id        VARCHAR(30),
  statut        VARCHAR(30)   NOT NULL,
  date_commande TIMESTAMP     NOT NULL,
  FOREIGN KEY (client_id) REFERENCES client(id)
);

CREATE TABLE facture (
  id           VARCHAR(30)   PRIMARY KEY,
  commande_id  VARCHAR(30)   NOT NULL,
  montant      DECIMAL(12,2) NOT NULL,
  devise       VARCHAR(3)    NOT NULL,
  date_facture TIMESTAMP     NOT NULL,
  FOREIGN KEY (commande_id) REFERENCES commande(id)
);

-- Étape 3, L9 : expéditions (liste de colisage et déclaration d'exportation)
CREATE TABLE expedition (
  id                 VARCHAR(30)   PRIMARY KEY,
  commande_id        VARCHAR(30)   NOT NULL UNIQUE,
  lot_id             VARCHAR(30)   NOT NULL,
  conditionnement    VARCHAR(100)  NOT NULL,
  nombre_colis       INT           NOT NULL,
  poids_brut_kg      DECIMAL(10,2) NOT NULL,
  statut             VARCHAR(20)   NOT NULL,
  numero_declaration VARCHAR(40),
  date_expedition    TIMESTAMP     NOT NULL,
  date_declaration   TIMESTAMP,
  FOREIGN KEY (commande_id) REFERENCES commande(id)
);

-- Étape 3, L10 : paiements (références et montants seulement, pas de copie des données de l'amont)
CREATE TABLE paiement (
  id                 VARCHAR(30)   PRIMARY KEY,
  type_paiement      VARCHAR(30)   NOT NULL,
  reference          VARCHAR(30)   NOT NULL,
  tiers_id           VARCHAR(20)   NOT NULL,
  montant            DECIMAL(12,3) NOT NULL,
  devise             VARCHAR(3)    NOT NULL,
  libelle            VARCHAR(200),
  reference_bancaire VARCHAR(60),
  date_paiement      TIMESTAMP     NOT NULL,
  fichier_sage       VARCHAR(100)  NOT NULL,
  UNIQUE (type_paiement, reference)
);

-- Données de test
INSERT INTO client VALUES ('CLI-001', 'Huilerie du Midi Import', 'France', 'achats@exemple-midi.test');
INSERT INTO client VALUES ('CLI-002', 'Northern Olive Traders', 'Canada', 'orders@exemple-north.test');
INSERT INTO client VALUES ('CLI-003', 'Golden Drop Foods', 'États-Unis', 'buy@exemple-golden.test');
-- Étape 3 : l'importateur d'Europe du Nord du scénario de démonstration
INSERT INTO client VALUES ('CLI-004', 'Nordisk Olivhandel AB', 'Suède', 'inkop@exemple-nordisk.test');
