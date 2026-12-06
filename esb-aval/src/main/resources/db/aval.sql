-- Base aval (MySQL 8 ou H2)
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

-- Données de test
INSERT INTO client VALUES ('CLI-001', 'Huilerie du Midi Import', 'France', 'achats@exemple-midi.test');
INSERT INTO client VALUES ('CLI-002', 'Northern Olive Traders', 'Canada', 'orders@exemple-north.test');
INSERT INTO client VALUES ('CLI-003', 'Golden Drop Foods', 'États-Unis', 'buy@exemple-golden.test');
