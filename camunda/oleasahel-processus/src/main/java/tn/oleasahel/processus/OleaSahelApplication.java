package tn.oleasahel.processus;

import org.camunda.bpm.application.ProcessApplication;
import org.camunda.bpm.application.impl.ServletProcessApplication;

/**
 * Application de processus d'Oléa Sahel.
 *
 * <p>Le WAR est copié dans le dossier webapps du Tomcat de Camunda. Au démarrage, Camunda détecte cette
 * classe et déploie les ressources listées dans {@code META-INF/processes.xml} : les processus
 * P1 (p1-apports.bpmn) et P2 (p2-commande.bpmn) et la table de décision classer-echantillon.dmn.
 * Les formulaires embarqués (dossier {@code forms/}) sont servis par ce même WAR.</p>
 */
@ProcessApplication("Oléa Sahel - processus")
public class OleaSahelApplication extends ServletProcessApplication {
    // Aucune logique ici : la configuration est dans processes.xml.
}
