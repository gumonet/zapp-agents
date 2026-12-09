#!/usr/bin/env bash
# Crea un usuario con login y lo agrega a uno o más grupos YA EXISTENTES.
# No crea ni modifica grupos (eso se hace con SQL propio en sql/pending/).
#
# Uso:
#   scripts/create-user.sh <servidor> <base> <usuario> --group <g1> [--group <g2> ...]
#       [--valid-until 2027-06-30] [--conn-limit 5] [--timeout 30s] [--read-only-session] [--prod]
#
# La contraseña se genera aquí, llega a psql por variable de entorno (no aparece en la
# línea de comandos ni en logs) y se guarda en secrets/<servidor>__<usuario>.txt (600).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="$ROOT/config/servers.json"
usage() { sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

[[ $# -ge 3 ]] || usage
SERVER=$1; DB=$2; USERNAME=$3; shift 3
GROUPS_LIST=""; VALID_UNTIL=infinity; CONN_LIMIT=5; TIMEOUT=30s; RO_SESSION=off; PROD=()

while [[ $# -gt 0 ]]; do
  case $1 in
    --group)
      [[ $2 =~ ^[A-Za-z_][A-Za-z0-9_]{0,62}$ ]] || { echo "ERROR: nombre de grupo inválido: $2" >&2; exit 1; }
      GROUPS_LIST="${GROUPS_LIST:+$GROUPS_LIST,}$2"; shift 2 ;;
    --valid-until)       VALID_UNTIL=$2; shift 2 ;;
    --conn-limit)        [[ $2 =~ ^-?[0-9]+$ ]] || usage; CONN_LIMIT=$2; shift 2 ;;
    --timeout)           TIMEOUT=$2; shift 2 ;;
    --read-only-session) RO_SESSION=on; shift ;;
    --prod)              PROD=(--prod); shift ;;
    *) usage ;;
  esac
done

[[ -n $GROUPS_LIST ]] || { echo "ERROR: indica al menos un --group." >&2; exit 1; }
[[ $USERNAME =~ ^[a-z_][a-z0-9_]{0,62}$ ]] || { echo "ERROR: nombre de usuario inválido." >&2; exit 1; }

SECRET_FILE="$ROOT/secrets/${SERVER}__${USERNAME}.txt"
[[ ! -e $SECRET_FILE ]] || { echo "ERROR: ya existe $SECRET_FILE (no se sobrescribe)." >&2; exit 1; }

DBA_NEW_USER_PASSWORD=$(openssl rand -base64 48 | tr -dc 'A-Za-z0-9' | head -c 32)
export DBA_NEW_USER_PASSWORD

"$ROOT/scripts/run-sql.sh" "$SERVER" "$DB" "$ROOT/sql/templates/create_user.sql" ${PROD[@]+"${PROD[@]}"} \
  -v "username=$USERNAME" -v "groups=$GROUPS_LIST" -v "valid_until=$VALID_UNTIL" \
  -v "conn_limit=$CONN_LIMIT" -v "stmt_timeout=$TIMEOUT" -v "read_only_session=$RO_SESSION"

mkdir -p "$ROOT/secrets"; chmod 700 "$ROOT/secrets"
umask 077
HOST=$(jq -r --arg s "$SERVER" '.servers[$s].host' "$CONFIG")
printf 'host=%s\ndb=%s\nuser=%s\npassword=%s\n' "$HOST" "$DB" "$USERNAME" "$DBA_NEW_USER_PASSWORD" > "$SECRET_FILE"
echo ">>> Usuario '$USERNAME' creado en grupos [$GROUPS_LIST]. Credenciales: $SECRET_FILE"
