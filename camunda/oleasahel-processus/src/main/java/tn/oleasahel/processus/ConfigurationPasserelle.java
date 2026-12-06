package tn.oleasahel.processus;

import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.Properties;
import java.util.logging.Logger;

import org.camunda.bpm.engine.delegate.DelegateExecution;
import org.camunda.bpm.engine.delegate.ExecutionListener;

/**
 * Pose la configuration commune au démarrage de chaque instance de P1 et de P2.
 *
 * <p>Toutes les tâches de service appellent les ESB à travers la passerelle Kong. Plutôt que d'écrire
 * l'adresse de la passerelle et la clé d'API dans chaque tâche, ce listener (événement « start » du
 * processus) lit le fichier {@code oleasahel.properties} du WAR et crée les variables :</p>
 * <ul>
 *   <li>{@code apiBase} : adresse de la passerelle, par exemple {@code http://localhost:8000/api} ;</li>
 *   <li>{@code apiKey} : clé d'API du consommateur Kong « camunda » (clé de test de la démo locale) ;</li>
 *   <li>{@code delaiRelance} : délai du minuteur de P2 quand aucun lot n'est disponible (ISO 8601) ;</li>
 *   <li>{@code lotsExclus} : lots refusés au certificat pour la commande de P2 (vide au départ).</li>
 * </ul>
 * <p>Une variable d'environnement de même nom en majuscules (OLEA_PASSERELLE_URL, OLEA_PASSERELLE_CLE,
 * OLEA_DELAI_RELANCE) remplace la valeur du fichier, sans reconstruire le WAR.</p>
 */
public class ConfigurationPasserelle implements ExecutionListener {

    private static final Logger LOG = Logger.getLogger(ConfigurationPasserelle.class.getName());
    private static final Properties CONFIG = charger();

    @Override
    public void notify(DelegateExecution execution) {
        execution.setVariable("apiBase", valeur("passerelle.url", "OLEA_PASSERELLE_URL"));
        execution.setVariable("apiKey", valeur("passerelle.cle", "OLEA_PASSERELLE_CLE"));
        if ("p2-commande".equals(cleDuProcessus(execution))) {
            execution.setVariable("delaiRelance", valeur("p2.delai.relance", "OLEA_DELAI_RELANCE"));
            // Lots refusés au certificat pour cette commande (liste séparée par des virgules)
            execution.setVariable("lotsExclus", "");
        }
    }

    /** Clé de la définition de processus, par exemple p1-apports, tirée de son identifiant « cle:version:id ». */
    private static String cleDuProcessus(DelegateExecution execution) {
        String id = execution.getProcessDefinitionId();
        return id == null ? "" : id.split(":")[0];
    }

    private static String valeur(String cle, String variableEnvironnement) {
        String surcharge = System.getenv(variableEnvironnement);
        if (surcharge != null && !surcharge.isBlank()) {
            return surcharge;
        }
        String valeur = CONFIG.getProperty(cle);
        if (valeur == null) {
            throw new IllegalStateException("Paramètre manquant dans oleasahel.properties : " + cle);
        }
        return valeur;
    }

    private static Properties charger() {
        Properties proprietes = new Properties();
        try (InputStream in = ConfigurationPasserelle.class.getResourceAsStream("/oleasahel.properties")) {
            if (in == null) {
                throw new IllegalStateException("oleasahel.properties introuvable dans le WAR");
            }
            proprietes.load(new InputStreamReader(in, StandardCharsets.UTF_8));
            LOG.info("Configuration Oléa Sahel chargée : passerelle " + proprietes.getProperty("passerelle.url"));
        } catch (IOException e) {
            throw new IllegalStateException("Lecture de oleasahel.properties impossible", e);
        }
        return proprietes;
    }
}
