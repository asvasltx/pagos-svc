# EP3 — Decisiones técnicas (IE4)

> **Este documento lo deben escribir ustedes, sin IA.** La pauta prohíbe usar IA en conclusiones y justificaciones técnicas.
> Lo de abajo es solo la estructura que pide la rúbrica; reemplacen cada `ESCRIBIR AQUÍ` con sus propias palabras,
> basadas en lo que vieron en su dashboard y en su pipeline. Borren esta nota al terminar.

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

Para cada una expliquen **por qué la eligieron** y qué alternativa descartaron (no basta con nombrarla).

| Herramienta | ¿Por qué la elegimos? (ESCRIBIR AQUÍ) |
|---|---|
| Prometheus | ESCRIBIR AQUÍ |
| Grafana | ESCRIBIR AQUÍ |
| Pushgateway | ESCRIBIR AQUÍ |
| cAdvisor / métricas de cgroup | ESCRIBIR AQUÍ |
| Micrometer + logs JSON | ESCRIBIR AQUÍ |
| SonarCloud (Quality Gate) | ESCRIBIR AQUÍ |
| Trivy + `audit/audit.sh` | ESCRIBIR AQUÍ |
| Branch protection | ESCRIBIR AQUÍ |
| Cluster Kubernetes en la nube (proveedor elegido) | ESCRIBIR AQUÍ |

## 3. Panel → decisión → acción

Usen ejemplos **reales** que vieron en su dashboard (con captura en `docs/evidencias/`). Plantilla por cada panel:

| Panel | Qué vimos (dato real) | Qué decisión tomamos | Qué acción hicimos |
|---|---|---|---|
| Disponibilidad | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ |
| Errores 5xx | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ |
| CPU / memoria | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ |
| Cobertura de pruebas | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ |
| Tiempo de despliegue | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ |
| Logs por nivel | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ | ESCRIBIR AQUÍ |

## 4. Reflexión individual (sin IA)

Cada integrante escribe la suya, con su nombre, sin ayuda de IA.

- **Integrante 1:** ESCRIBIR AQUÍ
- **Integrante 2:** ESCRIBIR AQUÍ
