#!/usr/bin/env bash
# EP3 (IE5/IE6): auditoria propia del repositorio. Falla (exit 1) si encuentra
# secretos o credenciales escritas en archivos versionados.
# La auditoria de CVE criticos en dependencias la hace Trivy (job "auditoria" del
# pipeline), que respeta .trivyignore.
#
# Uso: audit/audit.sh [directorio]   (por defecto, el directorio actual)
set -uo pipefail

ROOT="${1:-.}"
cd "$ROOT"

# Patrones de secretos (ERE). Cada entrada: nombre|regex
PATTERNS=(
  'AWS Access Key ID|AKIA[0-9A-Z]{16}'
  'Clave privada|-----BEGIN ((RSA|EC|DSA|OPENSSH|PGP) )?PRIVATE KEY'
  'Token de GitHub|gh[pousr]_[A-Za-z0-9]{36,}'
  'Token de Slack|xox[baprs]-[A-Za-z0-9-]{10,}'
  'Credencial asignada en texto plano|(password|passwd|secret|api[_-]?key|access[_-]?key|token)[A-Za-z_]*[[:space:]]*[:=][[:space:]]*["'"'"']?[A-Za-z0-9/+_.-]{16,}'
)

# Archivos excluidos: binarios (imagenes) y este mismo directorio (contiene los patrones).
EXCLUDE='^(audit/|docs/image/|image/)|\.(png|jpg|jpeg|gif|pdf|jar)$'

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  FILES=$(git ls-files | grep -Ev "$EXCLUDE" || true)
else
  FILES=$(find . -type f -not -path './.git/*' | sed 's|^\./||' | grep -Ev "$EXCLUDE" || true)
fi

FOUND=0
REPORT=""
for entry in "${PATTERNS[@]}"; do
  name="${entry%%|*}"
  regex="${entry#*|}"
  # shellcheck disable=SC2086
  hits=$(echo "$FILES" | xargs -r grep -InEi -- "$regex" 2>/dev/null || true)
  if [ -n "$hits" ]; then
    FOUND=1
    # Se muestra archivo:linea pero NO el valor, para no filtrar el secreto en los logs.
    locs=$(echo "$hits" | cut -d: -f1,2 | sed 's/^/    /')
    REPORT+="  [!] ${name}:"$'\n'"${locs}"$'\n'
  fi
done

if [ "$FOUND" -eq 1 ]; then
  echo "AUDITORIA FALLIDA: se detectaron posibles secretos en el repositorio:"
  echo "$REPORT"
  if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
    { echo "### Auditoria de secretos: FALLIDA"; echo '```'; echo "$REPORT"; echo '```'; } >> "$GITHUB_STEP_SUMMARY"
  fi
  exit 1
fi

echo "Auditoria de secretos OK: no se detectaron credenciales en $(echo "$FILES" | wc -l | tr -d ' ') archivos."
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  echo "### Auditoria de secretos: OK" >> "$GITHUB_STEP_SUMMARY"
fi
