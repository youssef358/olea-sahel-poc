-- Base amont (MySQL 8 ou H2)
DROP TABLE IF EXISTS bon_achat;
DROP TABLE IF EXISTS apport;
DROP TABLE IF EXISTS lot;
DROP TABLE IF EXISTS agriculteur;

CREATE TABLE agriculteur (
  id         VARCHAR(20)  PRIMARY KEY,
  nom        VARCHAR(100) NOT NULL,
  cin        VARCHAR(8)   NOT NULL UNIQUE,
  region     VARCHAR(50),
  telephone  VARCHAR(20),
  bio        BOOLEAN      NOT NULL DEFAULT FALSE
);

CREATE TABLE lot (
  id            VARCHAR(30)   PRIMARY KEY,
  categorie     VARCHAR(30)   NOT NULL,
  volume_l      DECIMAL(10,2) NOT NULL DEFAULT 0,
  statut        VARCHAR(20)   NOT NULL,
  commande_id   VARCHAR(30),
  date_creation TIMESTAMP     NOT NULL
);

CREATE TABLE apport (
  id             VARCHAR(30)   PRIMARY KEY,
  agriculteur_id VARCHAR(20)   NOT NULL,
  date_apport    TIMESTAMP     NOT NULL,
  poids_kg       DECIMAL(10,2) NOT NULL,
  statut         VARCHAR(20)   NOT NULL,
  acidite        DECIMAL(5,2),
  lot_id         VARCHAR(30),
  FOREIGN KEY (agriculteur_id) REFERENCES agriculteur(id),
  FOREIGN KEY (lot_id) REFERENCES lot(id)
);

-- Étape 3 : bon d'achat d'un apport accepté (un seul par apport)
CREATE TABLE bon_achat (
  id             VARCHAR(30)   PRIMARY KEY,
  apport_id      VARCHAR(30)   NOT NULL UNIQUE,
  agriculteur_id VARCHAR(20)   NOT NULL,
  categorie      VARCHAR(30)   NOT NULL,
  poids_kg       DECIMAL(10,2) NOT NULL,
  prix_kg        DECIMAL(8,3)  NOT NULL,
  montant        DECIMAL(12,3) NOT NULL,
  devise         VARCHAR(3)    NOT NULL,
  date_bon       TIMESTAMP     NOT NULL,
  FOREIGN KEY (apport_id) REFERENCES apport(id),
  FOREIGN KEY (agriculteur_id) REFERENCES agriculteur(id)
);

-- Données de test
INSERT INTO agriculteur VALUES ('AGR-001', 'Mohamed Ben Salah', '04512345', 'Sfax', '+216 98 111 222', TRUE);
INSERT INTO agriculteur VALUES ('AGR-002', 'Fatma Trabelsi', '04598761', 'Sfax', '+216 97 333 444', FALSE);
INSERT INTO agriculteur VALUES ('AGR-003', 'Hedi Karray', '05123456', 'Mahdia', '+216 22 555 666', FALSE);
INSERT INTO agriculteur VALUES ('AGR-004', 'Salma Jemli', '05234567', 'Sidi Bouzid', '+216 55 777 888', TRUE);

INSERT INTO lot VALUES ('LOT-2026-001', 'EXTRA_VIERGE_BIO', 1200.00, 'EN_STOCK', NULL, '2026-11-10 09:00:00');
INSERT INTO lot VALUES ('LOT-2026-002', 'EXTRA_VIERGE', 3000.00, 'EN_STOCK', NULL, '2026-11-12 09:00:00');
-- Étape 3 : lot plus ancien que LOT-2026-002, donc proposé en premier, mais dont le certificat
-- n'est pas conforme (APP-0005, analysé à la main avant la table DMN, dépasse 0,8 %)
INSERT INTO lot VALUES ('LOT-2026-003', 'EXTRA_VIERGE', 1500.00, 'EN_STOCK', NULL, '2026-11-08 09:00:00');

INSERT INTO apport VALUES ('APP-0001', 'AGR-001', '2026-11-10 07:45:00', 3200.00, 'CONFORME', 0.30, 'LOT-2026-001');
INSERT INTO apport VALUES ('APP-0002', 'AGR-004', '2026-11-10 08:20:00', 2800.00, 'CONFORME', 0.40, 'LOT-2026-001');
INSERT INTO apport VALUES ('APP-0003', 'AGR-002', '2026-11-12 07:30:00', 8000.00, 'CONFORME', 0.50, 'LOT-2026-002');
INSERT INTO apport VALUES ('APP-0004', 'AGR-003', '2026-11-12 08:05:00', 7000.00, 'CONFORME', 0.60, 'LOT-2026-002');
INSERT INTO apport VALUES ('APP-0005', 'AGR-002', '2026-11-08 07:40:00', 4000.00, 'CONFORME', 0.95, 'LOT-2026-003');
INSERT INTO apport VALUES ('APP-0006', 'AGR-003', '2026-11-08 08:15:00', 3500.00, 'CONFORME', 0.70, 'LOT-2026-003');
