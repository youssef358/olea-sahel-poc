package tn.oleasahel.processus;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import java.util.Map;

import org.camunda.bpm.engine.ProcessEngine;
import org.camunda.bpm.engine.ProcessEngineConfiguration;
import org.camunda.bpm.engine.impl.cfg.ProcessEngineConfigurationImpl;
import org.camunda.bpm.engine.runtime.Job;
import org.camunda.bpm.engine.runtime.ProcessInstance;
import org.camunda.connect.plugin.impl.ConnectProcessEnginePlugin;
import org.camunda.spin.plugin.impl.SpinProcessEnginePlugin;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;

/**
 * Vérifie, avant tout déploiement dans Tomcat, que P1, P2 et la table DMN sont acceptés par le moteur
 * (mêmes greffons Connect et Spin que la distribution) et que le démarrage pose la configuration commune.
 * Aucun appel HTTP n'a lieu : la première tâche de service est asynchrone et l'exécuteur de tâches est arrêté.
 */
class DeploiementProcessusTest {

    private static ProcessEngine moteur;

    @BeforeAll
    static void demarrerUnMoteurEnMemoire() {
        ProcessEngineConfigurationImpl configuration = (ProcessEngineConfigurationImpl)
                ProcessEngineConfiguration.createStandaloneInMemProcessEngineConfiguration()
                        .setJdbcUrl("jdbc:h2:mem:oleasahel-test;DB_CLOSE_DELAY=-1")
                        .setJobExecutorActivate(false)
                        .setHistory(ProcessEngineConfiguration.HISTORY_FULL);
        configuration.setProcessEnginePlugins(List.of(new ConnectProcessEnginePlugin(), new SpinProcessEnginePlugin()));
        moteur = configuration.buildProcessEngine();
        moteur.getRepositoryService().createDeployment()
                .addClasspathResource("p1-apports.bpmn")
                .addClasspathResource("p2-commande.bpmn")
                .addClasspathResource("classer-echantillon.dmn")
                .deploy();
    }

    @AfterAll
    static void arreter() {
        moteur.close();
    }

    @Test
    void lesDeuxProcessusEtLaTableSontDeployes() {
        assertThat(moteur.getRepositoryService().createProcessDefinitionQuery().list())
                .extracting("key").containsExactlyInAnyOrder("p1-apports", "p2-commande");
        assertThat(moteur.getRepositoryService().createDecisionDefinitionQuery().decisionDefinitionKey("classer-echantillon").count())
                .isEqualTo(1);
    }

    @Test
    void p1DemarreEtAttendLAppelAuReferentielDesAgriculteurs() {
        ProcessInstance instance = moteur.getRuntimeService()
                .startProcessInstanceByKey("p1-apports", Map.of("cin", "04512345"));

        Map<String, Object> variables = moteur.getRuntimeService().getVariables(instance.getId());
        assertThat(variables.get("apiBase")).isEqualTo("http://localhost:8000/api");
        assertThat((String) variables.get("apiKey")).startsWith("test-camunda-");

        Job job = moteur.getManagementService().createJobQuery().processInstanceId(instance.getId()).singleResult();
        assertThat(job).isNotNull();
        assertThat(moteur.getRuntimeService().getActiveActivityIds(instance.getId())).containsExactly("identifier_agriculteur");
    }

    @Test
    void p2DemarreAvecUnDelaiDeRelanceEtAucunLotExclu() {
        ProcessInstance instance = moteur.getRuntimeService().startProcessInstanceByKey("p2-commande",
                Map.of("clientId", "CLI-001", "categorie", "EXTRA_VIERGE_BIO", "quantiteL", 500L));

        Map<String, Object> variables = moteur.getRuntimeService().getVariables(instance.getId());
        assertThat(variables).containsEntry("delaiRelance", "PT1M").containsEntry("lotsExclus", "");
        assertThat(moteur.getRuntimeService().getActiveActivityIds(instance.getId())).containsExactly("enregistrer_commande");
    }
}
