#!/usr/bin/env bash
# Lista los servidores configurados SIN mostrar contraseñas. No se conecta a nada.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
jq -r '
  ["ALIAS","ENV","HOST","PUERTO","BD_DEFAULT","AUTH","ADMIN"],
  (.servers | to_entries[] | [.key, .value.environment, .value.host, (.value.port|tostring),
     .value.default_database, .value.auth, .value.admin_user])
  | @tsv' "$ROOT/config/servers.json" | column -t -s $'\t'
