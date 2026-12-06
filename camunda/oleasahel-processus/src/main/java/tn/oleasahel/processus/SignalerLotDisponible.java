package tn.oleasahel.processus;

import java.util.List;
import java.util.logging.Logger;

import org.camunda.bpm.engine.delegate.DelegateExecution;
import org.camunda.bpm.engine.delegate.JavaDelegate;
import org.camunda.bpm.engine.runtime.MessageCorrelationResult;

/**
 * Événement « Lot disponible » envoyé par P1 quand un apport vient grossir un lot.
 *
 * <p>Les commandes de P2 qui attendent une production (passerelle à base d'événements après
 * « Planifier une production ») sont abonnées au message {@code LotDisponible}. Ce délégué réveille
 * toutes celles dont la catégorie d'huile ({@code categorie}) est celle du lot ({@code lotCategorie}) :
 * elles retentent aussitôt la réservation, sans attendre la fin du minuteur.</p>
 *
 * <p>À l'étape 4, ce message passera par le broker entre les deux domaines (événement ApportAnalyse) ;
 * ici il reste interne à Camunda.</p>
 */
public class SignalerLotDisponible implements JavaDelegate {

    private static final Logger LOG = Logger.getLogger(SignalerLotDisponible.class.getName());

    @Override
    public void execute(DelegateExecution execution) {
        String categorie = (String) execution.getVariable("lotCategorie");
        String lotId = (String) execution.getVariable("lotId");

        List<MessageCorrelationResult> reveillees = execution.getProcessEngineServices().getRuntimeService()
                .createMessageCorrelation("LotDisponible")
                .processInstanceVariableEquals("categorie", categorie)
                .setVariable("lotSignale", lotId)
                .correlateAllWithResult();

        execution.setVariable("commandesRelancees", reveillees.size());
        LOG.info("Lot " + lotId + " (" + categorie + ") disponible : " + reveillees.size()
                + " commande(s) en attente relancée(s)");
    }
}
