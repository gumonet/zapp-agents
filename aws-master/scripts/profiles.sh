#!/usr/bin/env bash
# Lista los perfiles AWS locales sin mostrar llaves: tipo de credencial, cuenta, región y estado de sesión.
# Uso: ./scripts/profiles.sh
# Solo lectura. Nunca lee ~/.aws/credentials directamente: usa `aws configure get/list`.
set -u

echo "| Perfil | Tipo credencial | Cuenta (config) | Cuenta (sts) | Principal | Región | Sesión |"
echo "|---|---|---|---|---|---|---|"
for p in $(aws configure list-profiles 2>/dev/null); do
  sso_session=$(aws configure get sso_session --profile "$p" 2>/dev/null || true)
  sso_start=$(aws configure get sso_start_url --profile "$p" 2>/dev/null || true)
  cfg_acct=$(aws configure get sso_account_id --profile "$p" 2>/dev/null || true)
  role_arn=$(aws configure get role_arn --profile "$p" 2>/dev/null || true)
  region=$(aws configure get region --profile "$p" 2>/dev/null || true)
  if [ -n "$sso_session" ] || [ -n "$sso_start" ]; then
    ctype="sso (${sso_session:-legacy})"
  elif [ -n "$role_arn" ]; then
    ctype="assume-role"
    cfg_acct=$(echo "$role_arn" | cut -d: -f5)
  else
    # Columna TYPE de access_key: shared-credentials-file => llave estática
    src=$(aws configure list --profile "$p" 2>/dev/null | awk -F':' '$1 ~ /access_key/ {gsub(/ /,"",$3); print $3}')
    case "$src" in
      shared-credentials-file) ctype="ESTÁTICA (access key)";;
      env) ctype="variables de entorno";;
      "") ctype="sin credencial";;
      *) ctype="$src";;
    esac
  fi
  if [ -n "$region" ]; then
    out=$(aws sts get-caller-identity --profile "$p" --region "$region" --query '[Account,Arn]' --output text 2>&1)
  else
    out=$(aws sts get-caller-identity --profile "$p" --region us-east-1 --query '[Account,Arn]' --output text 2>&1)
  fi
  if echo "$out" | grep -qE '^[0-9]{12}'; then
    acct=$(echo "$out" | awk '{print $1}')
    arn=$(echo "$out" | awk '{print $2}')
    # Quita el nombre de sesión de assumed-role (puede contener el usuario SSO)
    principal=$(echo "$arn" | cut -d: -f6 | awk -F/ '{ if ($1=="assumed-role") print "role/"$2; else print $0 }')
    status="activa"
  else
    acct="?"; principal="?"
    if echo "$out" | grep -qi 'InvalidClientTokenId'; then status="llave inválida/revocada"
    elif echo "$out" | grep -qiE 'sso|token'; then status="SSO sin login"
    elif echo "$out" | grep -qi 'endpoint'; then status="sin región"
    else status="error: $(echo "$out" | tail -1 | cut -c1-60)"; fi
  fi
  echo "| $p | $ctype | ${cfg_acct:-—} | $acct | $principal | ${region:-—} | $status |"
done
