#!/usr/bin/env bash
# EP3 (IE3): empuja al Pushgateway las dos metricas "de pipeline" del dashboard:
#   - pagos_test_coverage_lines_percent : cobertura de lineas (JaCoCo)
#   - pagos_deploy_duration_seconds     : duracion del job de despliegue
#
# Uso: push_metrics.sh <url_pushgateway> <jacoco.csv> <epoch_inicio_despliegue> [commit]
set -euo pipefail

URL="${1:?falta url del pushgateway, ej: http://localhost:9091}"
CSV="${2:?falta ruta de jacoco.csv}"
START="${3:?falta epoch de inicio del despliegue}"
COMMIT="${4:-${GITHUB_SHA:-desconocido}}"

if [ ! -f "$CSV" ]; then
  echo "::error::No existe $CSV (reporte JaCoCo)" >&2
  exit 1
fi

# jacoco.csv: columnas LINE_MISSED (8) y LINE_COVERED (9), una fila por clase.
COVERAGE=$(awk -F, 'NR>1 {m+=$8; c+=$9} END {if (m+c==0) print 0; else printf "%.2f", 100*c/(m+c)}' "$CSV")
DURATION=$(( $(date +%s) - START ))

echo "Cobertura de lineas : ${COVERAGE}%"
echo "Duracion despliegue : ${DURATION}s"

# PUT reemplaza el grupo completo: siempre queda solo el valor del ultimo pipeline.
curl -fsS -X PUT --retry 5 --retry-delay 3 --retry-connrefused \
  --data-binary @- "${URL}/metrics/job/pagos-ci" <<METRICS
# TYPE pagos_test_coverage_lines_percent gauge
pagos_test_coverage_lines_percent{commit="${COMMIT}"} ${COVERAGE}
# TYPE pagos_deploy_duration_seconds gauge
pagos_deploy_duration_seconds{commit="${COMMIT}"} ${DURATION}
METRICS

echo "Metricas publicadas en ${URL}"
