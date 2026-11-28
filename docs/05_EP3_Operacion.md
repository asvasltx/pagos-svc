# EP3 — Observabilidad, cluster en la nube, cumplimiento y freno

Guía operativa: qué se agregó sobre EP2, cómo verificarlo y cómo repetir la demostración del freno.
EP3 **suma** sobre EP2: Dockerfile, pruebas, Trivy, Sonar, Compose y el despliegue a Kubernetes siguen igual.

## 1. Qué se agregó

| Carpeta / archivo | Qué contiene | IE |
|---|---|---|
| `pom.xml`, `application.yml` | `micrometer-registry-prometheus`, endpoint `/actuator/prometheus`, etiqueta `application`, logs JSON (ECS) | IE1 |
| `src/test/.../MetricasPrometheusTest.java` | Verifica que el endpoint de métricas responde y trae métricas de JVM y de logs | IE1 |
| `k8s/deployment.yaml` | Anotaciones `prometheus.io/*` para que Prometheus descubra los pods | IE1 |
| `monitoring/` | Prometheus, Pushgateway y Grafana (manifiestos) | IE2 |
| `monitoring/dashboards/pagos-svc.json` | Dashboard como código (9 paneles) | IE3 |
| `monitoring/scripts/push_metrics.sh` | Empuja cobertura y tiempo de despliegue al Pushgateway | IE3 |
| `audit/audit.sh` | Auditoría propia de secretos | IE5 |
| `.github/workflows/ci-cd.yml` | Job `auditoria` (gate), despliegue de la observabilidad y métricas del pipeline, conexión al cluster de la nube | IE2/IE3/IE5/IE6 |

## 2. Las 4 señales (IE1)

| Señal | Cómo se obtiene | Dónde se ve |
|---|---|---|
| Uso (CPU / memoria) | cAdvisor del kubelet (cgroups), job `cadvisor` de Prometheus | Paneles "CPU por pod" y "Memoria por pod" |
| Errores | `http_server_requests_seconds_count{status=~"5.."}` | Paneles "Errores 5xx" y "Tasa de errores 5xx" |
| Disponibilidad | `up{job="pagos-svc"}` + probes de Kubernetes | Panel "Disponibilidad (pods UP)" |
| Logs | JSON por stdout (`kubectl logs`) + `logback_events_total` por nivel | Panel "Eventos de log por nivel" |

## 3. Las 4 métricas del dashboard (IE3)

| Métrica exigida | Panel | Origen |
|---|---|---|
| CPU / memoria | "CPU por pod", "Memoria por pod" | cAdvisor |
| Errores registrados | "Errores 5xx (últimos 5 min)", "Tasa de errores 5xx" | Micrometer |
| Cobertura de pruebas | "Cobertura de pruebas (JaCoCo, líneas)" | `jacoco.csv` → Pushgateway |
| Tiempo de despliegue | "Tiempo del último despliegue" | duración del job → Pushgateway |

## 4. Secrets y variables de GitHub

Se configuran en *Settings → Secrets and variables → Actions*:

| Nombre | Tipo | Para qué |
|---|---|---|
| `SONAR_TOKEN` + variables `SONAR_ORGANIZATION`, `SONAR_PROJECT_KEY` | EP2 (ya existen) | Quality Gate |
| `KUBECONFIG_B64` | secret, **EP3** | kubeconfig en base64 del cluster de la nube. Si no existe, se usa kind en el runner |
| `GRAFANA_ADMIN_PASSWORD` | secret, **EP3** | Clave del usuario `admin` de Grafana |

También: el paquete `ghcr.io/<usuario>/pagos-svc` debe ser **público** (GitHub → Packages → Package settings → visibilidad),
porque el cluster de la nube descarga la imagen desde GHCR sin credenciales.

## 5. Conectar el cluster de la nube (IE2)

El pipeline no depende de un proveedor: solo necesita un kubeconfig. Pasos, una vez creado el cluster en el proveedor elegido
(`kubectl` ya apuntando a ese cluster):

```bash
# 1) Cuenta de servicio para el pipeline (uso académico: cluster-admin)
kubectl -n kube-system create serviceaccount github-deployer
kubectl create clusterrolebinding github-deployer \
  --clusterrole=cluster-admin --serviceaccount=kube-system:github-deployer

# 2) Token (el proveedor puede limitar la duración máxima)
TOKEN=$(kubectl -n kube-system create token github-deployer --duration=720h)

# 3) kubeconfig con token estático (no depende de plugins del proveedor)
SERVER=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
CA=$(kubectl config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}')
cat > /tmp/kubeconfig-ci <<EOF
apiVersion: v1
kind: Config
clusters:
- name: ci
  cluster: {server: ${SERVER}, certificate-authority-data: ${CA}}
users:
- name: github-deployer
  user: {token: ${TOKEN}}
contexts:
- name: ci
  context: {cluster: ci, user: github-deployer}
current-context: ci
EOF

# 4) Guardarlo como secret KUBECONFIG_B64 y borrar el archivo local
base64 -w0 /tmp/kubeconfig-ci      # copiar la salida al secret
rm /tmp/kubeconfig-ci
```

> Estos comandos no se pudieron ejecutar contra un cluster real al prepararlos; si algo falla, revisar la salida de
> `kubectl cluster-info` en el paso "Conectar al cluster en la nube" del pipeline.

Al terminar la evaluación, **eliminar el cluster** para no consumir créditos.

## 6. Verificar que todo funciona

Con el cluster conectado y un push a `main` (vía PR):

```bash
kubectl get pods -n default       # pagos-svc (2 réplicas)
kubectl get pods -n monitoring    # prometheus, pushgateway, grafana
kubectl -n monitoring port-forward svc/grafana 3000:3000        # http://localhost:3000  (usuario admin)
kubectl -n monitoring port-forward svc/prometheus 9090:9090     # http://localhost:9090/targets
```

- En `/targets` de Prometheus deben aparecer en estado UP: `pagos-svc`, `cadvisor`, `pushgateway`.
- En Grafana: carpeta **Pagos → "pagos-svc - Observabilidad (EP3)"**.
- Para generar tráfico y ver los paneles de errores: `kubectl -n default port-forward svc/pagos-svc 8080:80` y hacer
  peticiones a `/api/pagos` (para forzar 5xx, por ejemplo `/api/pagos/999999` si el servicio responde 5xx en ese caso, o
  detener la base de datos simulada según el caso).

## 7. Demostrar el freno (IE6)

Las ramas `demo/**` ejecutan el pipeline completo hasta STAGING. Se demuestra con dos commits en la misma rama:

1. **Control (verde).** Crear la rama desde `develop` y subirla sin cambios:
   ```bash
   git checkout develop && git pull
   git checkout -b demo/falla-critica
   git push -u origin demo/falla-critica
   ```
   Captura: pipeline en verde, `deploy-staging` ejecutado.
2. **Falla inyectada (rojo).** Agregar un secreto falso y subirlo:
   ```bash
   # La clave se arma en dos partes para que ESTA guia no contenga un "secreto" completo
   # (si no, la propia auditoria fallaria sobre la documentacion).
   printf 'aws.access.key=%s%s\n' AKIA IOSFODNN7EXAMPLE > src/main/resources/demo-secreto.properties
   git add . && git commit -m "demo: secreto falso para probar el freno" && git push
   ```
   Resultado esperado: el job **2b - Auditoria** falla; `3 - Imagen Docker`, `4 - Staging` y `5 - Produccion` quedan
   **omitidos (skipped)**; el job `Alerta` abre un Issue.
3. **Evidencia** (guardar en `docs/evidencias/`): captura del grafo del workflow en rojo, el log del job de auditoría,
   el Issue de alerta y el enlace a las dos ejecuciones.
4. **No fusionar** esta rama a `develop`/`main`. Si se quiere dejar limpio el historial, cerrar la rama sin merge.

Otras fallas que también frenan: cobertura < 100 % (JaCoCo), CVE crítico en la imagen (Trivy), Quality Gate de SonarCloud
en `main`, y dependencias vulnerables en un PR (Dependency Review).

## 8. Límites conocidos

- Prometheus y Grafana usan `emptyDir`: si el pod se recrea, se pierde el historial (aceptable para este caso).
- SonarCloud analiza solo en push a `main`; en PR bloquean Dependency Review, la auditoría y Trivy.
- Dependabot no actualiza las imágenes de `monitoring/` (versiones fijadas a mano en los manifiestos).
