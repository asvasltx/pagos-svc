package cl.duoc.casoEjemplo.pagos;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.actuate.observability.AutoConfigureObservability;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.web.servlet.MockMvc;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/**
 * EP3 (IE1): verifica que el endpoint de metricas de Prometheus esta expuesto
 * y que incluye senales de uso (JVM), logs (logback) y la etiqueta comun "application".
 */
@SpringBootTest
@AutoConfigureMockMvc
@AutoConfigureObservability
class MetricasPrometheusTest {

    @Autowired
    private MockMvc mockMvc;

    @Test
    void actuatorPrometheusExponeMetricasDeLaAplicacion() throws Exception {
        mockMvc.perform(get("/actuator/prometheus"))
            .andExpect(status().isOk())
            .andExpect(content().string(org.hamcrest.Matchers.containsString("jvm_memory_used_bytes")))
            .andExpect(content().string(org.hamcrest.Matchers.containsString("logback_events_total")))
            .andExpect(content().string(org.hamcrest.Matchers.containsString("application=\"pagos-svc\"")));
    }
}
