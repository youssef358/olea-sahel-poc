package tn.oleasahel.processus;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.InputStream;

import org.camunda.bpm.dmn.engine.DmnDecision;
import org.camunda.bpm.dmn.engine.DmnDecisionResultEntries;
import org.camunda.bpm.dmn.engine.DmnEngine;
import org.camunda.bpm.dmn.engine.DmnEngineConfiguration;
import org.camunda.bpm.engine.variable.Variables;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

/**
 * Tests de la table « Classer l'échantillon » (classer-echantillon.dmn).
 * Chaque ligne vérifie une règle, y compris les valeurs limites 0,8 % et 3,3 %.
 */
class ClasserEchantillonTest {

    private static DmnEngine moteur;
    private static DmnDecision decision;

    @BeforeAll
    static void chargerLaTable() throws Exception {
        moteur = DmnEngineConfiguration.createDefaultDmnEngineConfiguration().buildEngine();
        try (InputStream in = ClasserEchantillonTest.class.getResourceAsStream("/classer-echantillon.dmn")) {
            decision = moteur.parseDecision("classer-echantillon", in);
        }
    }

    private static DmnDecisionResultEntries classer(double acidite, boolean defautsVisibles) {
        return moteur.evaluateDecision(decision, Variables.createVariables()
                .putValue("acidite", acidite)
                .putValue("defautsVisibles", defautsVisibles)).getSingleResult();
    }

    @ParameterizedTest(name = "acidité {0} %, défauts {1} -> {2}")
    @CsvSource({
            // règle 5 : extra vierge
            "0.3, false, CONFORME",
            "0.8, false, CONFORME",
            // règle 4 : défauts visibles, acidité correcte
            "0.5, true, DECLASSE",
            // règle 3 : acidité lampante sans défaut
            "0.81, false, DECLASSE",
            "2.4, false, DECLASSE",
            "3.3, false, DECLASSE",
            // règle 2 : défauts et acidité hors extra vierge
            "1.2, true, REFUSE",
            // règle 1 : acidité trop élevée
            "3.31, false, REFUSE",
            "4.1, true, REFUSE"
    })
    void classeChaqueEchantillon(double acidite, boolean defauts, String statutAttendu) {
        assertThat(classer(acidite, defauts).<String>getEntry("statut")).isEqualTo(statutAttendu);
    }

    @Test
    void donneToujoursUnMotif() {
        assertThat(classer(2.4, false).<String>getEntry("motif")).contains("lampante");
        assertThat(classer(4.1, false).<String>getEntry("motif")).contains("3,3 %");
    }
}
