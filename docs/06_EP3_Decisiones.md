# EP3 — Decisiones técnicas (IE4)

## 1. Mapa del pipeline

Diagrama del flujo (EP2 + bloques nuevos de EP3). Es descriptivo: pueden ajustarlo si cambian algo.

```mermaid
flowchart LR
    PR[Push / PR] --> T[1 Pruebas + JaCoCo]
    PR --> S[2 SonarCloud + Dependency Review]
    PR --> A[2b Auditoria: secretos + CVE críticos]
    T --> D[3 Docker: build + Trivy + GHCR]
    S --> D
    A --> D
    D --> ST[4 Staging: Docker Compose]
    ST --> P[5 Producción: Kubernetes]
    P --> O[Observabilidad: Prometheus + Grafana + Pushgateway]
    P --> M[Métricas del pipeline: cobertura y tiempo de despliegue]
    T -. falla .-> AL[Alerta: Issue automático]
    A -. falla .-> AL
    D -. falla .-> AL
```

Bloques de EP2: 1, 2, 3, 4, 5 y la alerta. Bloques nuevos de EP3: 2b, observabilidad y métricas del pipeline.

## 2. Por qué cada herramienta

| Herramienta | ¿Por qué la elegimos? |
|---|---|
| Prometheus | Recolecta y guarda las métricas de la app y los contenedores, descarte revisar los logs manualmente porque no avisa ni guarda historial numérico |
| Grafana | Muestra esas métricas en gráficos visuales fáciles de leer | descarte mirar los números crudos en la pantalla negra de Prometheus porque no iba a ser complicado entender bien los datos
| Pushgateway | Permite que el pipeline de gitHub mande métricas puntuales (cobertura y tiempo) antes de apagarse | descarte que Prometheus las lea directo porque el runner de GitHub dura muy poco
| cAdvisor / métricas de cgroup | Mide cuánta CPU y RAM gasta cada contenedor en Kubernetes | descarte medir la máquina completa porque mezclaría el gasto del sistema operativo con el de la app.
| Micrometer + logs JSON | Expone las métricas de Spring Boot (/actuator/prometheus) y ordena los registros en formato JSON | descarte los logs de texto desordenado porque son difíciles de filtrar
| SonarCloud (Quality Gate) | Revisa la calidad del código y bloquea errores graves antes de subir a main | Es mejor que tener que andar viendo todo personalmente
| Trivy + `audit/audit.sh` | Busca vulnerabilidades en las librerías/imagen y frena el pipeline si alguien sube una contraseña o clave secreta (como probe en demo/falla-critica) | No dependo de que el programador no se equivoque
| Branch protection | Obliga a usar Pull Requests y pasar los checks antes de tocar main o develop | descarte permitir el push directo para evitar romper la rama estable y tener mas seguridad
| Cluster Kubernetes en la nube (Azure AKS) | Te permitió correr la app y Grafana en servidores reales usando los créditos de Azure for Students | descarte usar AWS Academy porque sus credenciales vencen por sesión y romperían el KUBECONFIG_B64


## 3. Panel → decisión → acción

| Panel | Qué vimos (dato real) | Qué decisión tomamos | Qué acción hicimos |
|---|---|---|---|
| Disponibilidad | 2 pods en UP (100%) | Decidi mantener las 2 réplicas activas | No fue necesario reiniciar ni escalar de emergencia |
| Errores 5xx | 0 errores | la API responde sin fallas internas | Continuar con el cierre del despliegue |
| CPU / memoria | consumo bajo (~0.001 - 0.003 cores de CPU y ~224 - 232 MB de RAM por pod) | Los límites configurados en k8s/deployment.yaml son suficientes | Mantuve los recursos actuales sin aumentar el tamaño de las máquinas en Azure (ahorrando créditos) |
| Cobertura de pruebas | 100% de cobertura (JaCoCo) | Valide que todo el código nuevo (incluido MetricasPrometheusTest) quedó cubierto | Aprobe el avance hacia producción |
| Tiempo de despliegue | 1.28 minutos | Confirme que la automatización es rápida y no tiene cuellos de botella | Dejaste el flujo del pipeline tal como está |
| Logs por nivel | registros limpios (INFO, sin ERROR críticos) | Verifique que el arranque de Spring Boot y la conexión a Prometheus funcionan bien | Cerraste la revisión operativa.
## 4. Reflexión individual

- **Integrante 1:** Gabriel Perez: En este proyecto aprendi a como levantar una conexion en la nube real mediante Azure AKS, a conectar Prometheus y Grafana y como el pipeline falla automaticamente cuando se detecta una credencial lo cual es muy util
