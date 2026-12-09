#!/usr/bin/env bash
# Cuentas de la AWS Organization (OU, estado) comparadas con los perfiles locales.
# Uso: ./scripts/org-accounts.sh [perfil-management]   (default: zapp-master)
# Solo lectura.
set -u
P="${1:-zapp-master}"
R="us-east-1"

org=$(aws organizations describe-organization --profile "$P" --region "$R" --output json 2>&1) || {
  echo "ERROR: no se pudo leer la Organization con el perfil $P:"; echo "$org" | tail -2; exit 1; }
echo "## Organization"
echo "$org" | jq -r '.Organization | "- ID: \(.Id)\n- Management account: \(.MasterAccountId)\n- Feature set: \(.FeatureSet)"'
echo "- Políticas habilitadas en root:"
aws organizations list-roots --profile "$P" --region "$R" --output json 2>/dev/null \
  | jq -r '.Roots[] | "  - root \(.Id): " + ([.PolicyTypes[] | "\(.Type)=\(.Status)"] | join(", "))'

# Mapa cuenta -> perfiles locales (desde config, sin credenciales)
profmap=""
for p in $(aws configure list-profiles 2>/dev/null); do
  a=$(aws configure get sso_account_id --profile "$p" 2>/dev/null || true)
  [ -n "$a" ] && profmap="$profmap$a $p"$'\n'
done

# OU de cada cuenta (recorrido recursivo)
oupath=""
walk() { # $1 parent id, $2 path
  local parent="$1" path="$2" acc ou name
  for acc in $(aws organizations list-accounts-for-parent --parent-id "$parent" --profile "$P" --region "$R" --query 'Accounts[].Id' --output text 2>/dev/null); do
    oupath="$oupath$acc $path"$'\n'
  done
  for ou in $(aws organizations list-organizational-units-for-parent --parent-id "$parent" --profile "$P" --region "$R" --query 'OrganizationalUnits[].Id' --output text 2>/dev/null); do
    name=$(aws organizations describe-organizational-unit --organizational-unit-id "$ou" --profile "$P" --region "$R" --query 'OrganizationalUnit.Name' --output text 2>/dev/null)
    walk "$ou" "$path/$name"
  done
}
root=$(aws organizations list-roots --profile "$P" --region "$R" --query 'Roots[0].Id' --output text 2>/dev/null)
walk "$root" "Root"

echo
echo "## Cuentas"
echo "| Account ID | Nombre | Estado | OU | Perfil local |"
echo "|---|---|---|---|---|"
aws organizations list-accounts --profile "$P" --region "$R" --output json \
  | jq -r '.Accounts[] | [.Id, .Name, (.Status // .State)] | @tsv' | while IFS=$'\t' read -r id name st; do
    prof=$(echo "$profmap" | awk -v a="$id" '$1==a{print $2}' | paste -sd, -)
    ou=$(echo "$oupath" | awk -v a="$id" '$1==a{print $2}')
    echo "| $id | $name | $st | ${ou:-?} | ${prof:-**sin perfil**} |"
  done

echo
echo "## Perfiles que apuntan a cuentas fuera de la Organization"
ids=$(aws organizations list-accounts --profile "$P" --region "$R" --query 'Accounts[].Id' --output text)
echo "$profmap" | while read -r a p; do
  [ -z "$a" ] && continue
  echo "$ids" | tr '\t' '\n' | grep -qx "$a" || echo "- $p → $a"
done
echo "_(Los perfiles con llave estática no declaran cuenta en config: verifícalos con ./scripts/profiles.sh)_"
