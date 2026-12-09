#!/usr/bin/env bash
# Único punto de ejecución contra las bases de datos.
#
# Uso:
#   scripts/run-sql.sh <servidor> <base> <archivo.sql>   [--prod] [--allow-destructive] [-v var=valor ...]
#   scripts/run-sql.sh <servidor> <base> -c "<sql>"      [--prod] [--allow-destructive] [-v var=valor ...]
#
# - Lee la conexión de config/servers.json (alias <servidor>).
# - Los servidores con environment=production exigen el flag --prod, para que
#   el destino quede visible en la solicitud de autorización.
# - Registra cada ejecución en logs/audit.log (sin contraseñas).
# - Si el archivo está en sql/pending/ y termina bien, lo mueve a sql/executed/.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$ROOT/config/servers.json"
LOG="$ROOT/logs/audit.log"
CA="$ROOT/certs/global-bundle.pem"

usage() {
  sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'
  exit 1
}

command -v psql >/dev/null || { echo "ERROR: psql no está instalado (brew install libpq)." >&2; exit 1; }
command -v jq   >/dev/null || { echo "ERROR: jq no está instalado." >&2; exit 1; }
[[ -f $CONFIG ]] || { echo "ERROR: falta $CONFIG" >&2; exit 1; }
[[ $# -ge 3 ]] || usage

SERVER=$1; DB=$2; shift 2

if [[ $1 == "-c" ]]; then
  [[ $# -ge 2 ]] || usage
  MODE=command; TARGET=$2; shift 2
else
  MODE=file; TARGET=$1; shift
  [[ -f $TARGET ]] || { echo "ERROR: no existe el archivo $TARGET" >&2; exit 1; }
fi

PROD_FLAG=0
ALLOW_DESTRUCTIVE=0
PSQL_VARS=()
LOG_VARS=()
while [[ $# -gt 0 ]]; do
  case $1 in
    --prod) PROD_FLAG=1; shift ;;
    --allow-destructive) ALLOW_DESTRUCTIVE=1; shift ;;
    -v)
      [[ $# -ge 2 ]] || usage
      PSQL_VARS+=(-v "$2")
      name=${2%%=*}
      if [[ $name == *password* || $name == *secret* ]]; then LOG_VARS+=("$name=***"); else LOG_VARS+=("$2"); fi
      shift 2 ;;
    *) usage ;;
  esac
done

cfg() { jq -r --arg s "$SERVER" --arg k "$1" '.servers[$s][$k] // empty' "$CONFIG"; }

if [[ $(jq -r --arg s "$SERVER" '.servers | has($s)' "$CONFIG") != "true" ]]; then
  echo "ERROR: el servidor '$SERVER' no está en config/servers.json. Disponibles:" >&2
  jq -r '.servers | keys[]' "$CONFIG" >&2
  exit 1
fi

HOST=$(cfg host); PORT=$(cfg port); REGION=$(cfg region); ENVIRONMENT=$(cfg environment)
AUTH=$(cfg auth); USER_NAME=$(cfg admin_user); SSLMODE=$(cfg sslmode)
PORT=${PORT:-5432}; AUTH=${AUTH:-password}; SSLMODE=${SSLMODE:-verify-full}

[[ -n $HOST && -n $USER_NAME ]] || { echo "ERROR: host/admin_user vacíos para '$SERVER'." >&2; exit 1; }

if [[ $ENVIRONMENT == "production" && $PROD_FLAG -ne 1 ]]; then
  echo "ERROR: '$SERVER' es PRODUCCIÓN. Repite el comando con --prod tras autorización explícita." >&2
  exit 1
fi

# Bloqueo de operaciones destructivas: requieren --allow-destructive (visible en la solicitud de permiso)
if [[ $MODE == file ]]; then SQL_TEXT=$(cat "$TARGET"); else SQL_TEXT=$TARGET; fi
DESTRUCTIVE=$(printf '%s\n' "$SQL_TEXT" | sed -E 's/--.*$//' | tr '\n' ' ' \
  | grep -ioE '\b(drop[[:space:]]+[a-z]+|truncate|delete[[:space:]]+from|revoke|reassign[[:space:]]+owned|alter[[:space:]]+role[[:space:]]+[^;]*nologin)\b' \
  | tr 'a-z' 'A-Z' | tr -s ' ' | sort -u | paste -sd ',' - || true)
if [[ -n $DESTRUCTIVE && $ALLOW_DESTRUCTIVE -ne 1 ]]; then
  echo "ERROR: el SQL contiene operaciones destructivas: $DESTRUCTIVE" >&2
  echo "       Solo se ejecuta con --allow-destructive tras consentimiento explícito." >&2
  exit 1
fi

case $AUTH in
  password)
    PGPASSWORD=$(cfg admin_password)
    [[ -n $PGPASSWORD ]] || { echo "ERROR: admin_password vacío para '$SERVER'." >&2; exit 1; } ;;
  iam)
    command -v aws >/dev/null || { echo "ERROR: aws cli no está instalado." >&2; exit 1; }
    PROFILE=$(cfg aws_profile)
    PGPASSWORD=$(aws rds generate-db-auth-token --hostname "$HOST" --port "$PORT" \
      --region "$REGION" --username "$USER_NAME" ${PROFILE:+--profile "$PROFILE"}) ;;
  *) echo "ERROR: auth '$AUTH' no soportado (password|iam)." >&2; exit 1 ;;
esac
export PGPASSWORD

CONN="host=$HOST port=$PORT dbname=$DB user=$USER_NAME sslmode=$SSLMODE application_name=dba-agent connect_timeout=10"
if [[ $SSLMODE == verify-* ]]; then
  [[ -f $CA ]] || { echo "ERROR: falta $CA. Descárgalo de https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem" >&2; exit 1; }
  CONN="$CONN sslrootcert=$CA"
fi

PSQL_ARGS=(-X -v ON_ERROR_STOP=1 ${PSQL_VARS[@]+"${PSQL_VARS[@]}"})
if [[ $MODE == file ]]; then
  PSQL_ARGS+=(-f "$TARGET")
  WHAT="file=$(basename "$TARGET") sha256=$(shasum -a 256 "$TARGET" | cut -c1-16)"
else
  PSQL_ARGS+=(-c "$TARGET")
  WHAT="command=$(printf '%s' "$TARGET" | tr '\n' ' ')"
fi

echo ">>> $SERVER [$ENVIRONMENT] $HOST / $DB como $USER_NAME"
set +e
psql "$CONN" "${PSQL_ARGS[@]}"
RC=$?
set -e

mkdir -p "$(dirname "$LOG")"
printf '%s\tos_user=%s\tserver=%s\tenv=%s\tdb=%s\tdb_user=%s\t%s\tvars=[%s]\tdestructive=[%s]\texit=%s\n' \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$USER" "$SERVER" "$ENVIRONMENT" "$DB" "$USER_NAME" \
  "$WHAT" "${LOG_VARS[*]-}" "$DESTRUCTIVE" "$RC" >> "$LOG"

if [[ $RC -eq 0 && $MODE == file && $(cd "$(dirname "$TARGET")" && pwd) == "$ROOT/sql/pending" ]]; then
  mv "$TARGET" "$ROOT/sql/executed/"
  echo ">>> Movido a sql/executed/$(basename "$TARGET")"
fi

exit $RC
