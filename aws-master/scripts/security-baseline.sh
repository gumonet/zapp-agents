#!/usr/bin/env bash
# Baseline de seguridad de una cuenta AWS (solo lectura). Salida markdown: PASS / FAIL / WARN / N/A.
# Uso: ./scripts/security-baseline.sh <perfil> [región ...]   (sin regiones: la del perfil)
# Controles y severidades: context/security-baseline.md
set -u
P="${1:?uso: $0 <perfil> [regiones...]}"; shift
DEF_R=$(aws configure get region --profile "$P" 2>/dev/null); DEF_R="${DEF_R:-us-east-1}"
REGIONS="${*:-$DEF_R}"
G="--profile $P --region $DEF_R"
ACCT=$(aws sts get-caller-identity $G --query Account --output text 2>&1) || { echo "ERROR sts ($P): $ACCT"; exit 1; }
NOW=$(date +%s)
FAILS=0; WARNS=0; PASSES=0

row() { # id, control, estado, severidad, detalle
  case "$3" in FAIL) FAILS=$((FAILS+1));; WARN) WARNS=$((WARNS+1));; PASS) PASSES=$((PASSES+1));; esac
  echo "| $1 | $2 | **$3** | $4 | $5 |"
}
age_days() { # ISO date -> días
  local d; d=$(echo "$1" | cut -c1-19)
  local t; t=$(date -j -u -f "%Y-%m-%dT%H:%M:%S" "$d" +%s 2>/dev/null || date -u -d "$d" +%s 2>/dev/null || echo "$NOW")
  echo $(( (NOW - t) / 86400 ))
}

echo "# Baseline de seguridad — perfil \`$P\` · cuenta $ACCT · $(date +%F)"
echo
echo "## Cuenta / IAM (global)"
echo "| ID | Control | Estado | Sev. | Detalle |"
echo "|---|---|---|---|---|"

sm=$(aws iam get-account-summary $G --output json 2>/dev/null)
if [ -n "$sm" ]; then
  [ "$(echo "$sm" | jq '.SummaryMap.AccountMFAEnabled')" = "1" ] \
    && row IAM-1 "MFA en root" PASS crítica "" || row IAM-1 "MFA en root" FAIL crítica "root sin MFA"
  [ "$(echo "$sm" | jq '.SummaryMap.AccountAccessKeysPresent')" = "0" ] \
    && row IAM-2 "Root sin access keys" PASS crítica "" || row IAM-2 "Root sin access keys" FAIL crítica "root tiene access keys"
else
  row IAM-1 "MFA en root" N/A crítica "sin permiso iam:GetAccountSummary"
fi

pp=$(aws iam get-account-password-policy $G --output json 2>/dev/null)
if [ -z "$pp" ]; then row IAM-3 "Password policy" FAIL media "no existe (usa default de AWS)"
else
  len=$(echo "$pp" | jq '.PasswordPolicy.MinimumPasswordLength'); reuse=$(echo "$pp" | jq '.PasswordPolicy.PasswordReusePrevention // 0')
  if [ "$len" -ge 14 ] && [ "$reuse" -ge 24 ]; then row IAM-3 "Password policy" PASS media "min $len, reuse $reuse"
  else row IAM-3 "Password policy" WARN media "min $len (CIS ≥14), reuse $reuse (CIS 24)"; fi
fi

users=$(aws iam list-users $G --query 'Users[].UserName' --output text 2>/dev/null | tr '\t' '\n' | grep -v '^$')
nusers=$(echo "$users" | grep -c . | tr -d ' ')
console_nomfa=""; old_keys=""; unused_keys=""; admin_direct=""; multi_keys=""; nkeys=0
for u in $users; do
  if aws iam get-login-profile $G --user-name "$u" >/dev/null 2>&1; then
    m=$(aws iam list-mfa-devices $G --user-name "$u" --query 'length(MFADevices)' --output text 2>/dev/null)
    [ "${m:-0}" = "0" ] && console_nomfa="$console_nomfa $u"
  fi
  act=0
  while IFS=$'\t' read -r kid kdate kst; do
    [ -z "$kid" ] && continue
    [ "$kst" != "Active" ] && continue
    act=$((act+1)); nkeys=$((nkeys+1))
    a=$(age_days "$kdate"); [ "$a" -gt 90 ] && old_keys="$old_keys $u(${a}d)"
    lu=$(aws iam get-access-key-last-used $G --access-key-id "$kid" --query 'AccessKeyLastUsed.LastUsedDate' --output text 2>/dev/null)
    if [ "$lu" = "None" ] || [ -z "$lu" ]; then unused_keys="$unused_keys $u(nunca)"
    else la=$(age_days "$lu"); [ "$la" -gt 90 ] && unused_keys="$unused_keys $u(${la}d)"; fi
  done < <(aws iam list-access-keys $G --user-name "$u" --query 'AccessKeyMetadata[].[AccessKeyId,CreateDate,Status]' --output text 2>/dev/null)
  [ "$act" -gt 1 ] && multi_keys="$multi_keys $u"
  aws iam list-attached-user-policies $G --user-name "$u" --query 'AttachedPolicies[].PolicyName' --output text 2>/dev/null \
    | grep -qw AdministratorAccess && admin_direct="$admin_direct $u"
done
row IAM-4 "IAM users (inventario)" $([ "$nusers" -gt 0 ] && echo WARN || echo PASS) media "$nusers users, $nkeys access keys activas (preferir Identity Center + roles)"
[ -z "$console_nomfa" ] && row IAM-5 "Usuarios con consola tienen MFA" PASS alta "" || row IAM-5 "Usuarios con consola tienen MFA" FAIL alta "${console_nomfa# }"
[ -z "$old_keys" ] && row IAM-6 "Access keys ≤ 90 días" PASS alta "" || row IAM-6 "Access keys ≤ 90 días" FAIL alta "${old_keys# }"
[ -z "$unused_keys" ] && row IAM-7 "Sin access keys sin uso > 90 días" PASS media "" || row IAM-7 "Sin access keys sin uso > 90 días" FAIL media "${unused_keys# }"
[ -z "$multi_keys" ] && row IAM-8 "Una sola key activa por usuario" PASS baja "" || row IAM-8 "Una sola key activa por usuario" WARN baja "${multi_keys# }"
[ -z "$admin_direct" ] && row IAM-9 "Sin AdministratorAccess directo a users" PASS alta "" || row IAM-9 "Sin AdministratorAccess directo a users" FAIL alta "${admin_direct# }"

sc=$(aws account get-alternate-contact $G --alternate-contact-type SECURITY --query 'AlternateContact.EmailAddress' --output text 2>/dev/null)
[ -n "$sc" ] && row ACC-1 "Contacto de seguridad alterno" PASS baja "configurado" || row ACC-1 "Contacto de seguridad alterno" FAIL baja "no configurado"

org=$(aws organizations describe-organization $G --query 'Organization.[Id,MasterAccountId]' --output text 2>&1)
if echo "$org" | grep -q '^o-'; then
  mgmt=$(echo "$org" | awk '{print $2}')
  [ "$mgmt" = "$ACCT" ] && role="management" || role="miembro (mgmt $mgmt)"
  row ORG-1 "Pertenece a AWS Organization" PASS media "$(echo "$org" | awk '{print $1}') · $role"
elif echo "$org" | grep -q AWSOrganizationsNotInUse; then
  row ORG-1 "Pertenece a AWS Organization" FAIL media "cuenta standalone (sin SCPs ni gobierno central)"
else
  row ORG-1 "Pertenece a AWS Organization" N/A media "sin permiso para verificar"
fi

pab=$(aws s3control get-public-access-block $G --account-id "$ACCT" --output json 2>/dev/null)
if [ -n "$pab" ] && [ "$(echo "$pab" | jq '[.PublicAccessBlockConfiguration[]] | all')" = "true" ]; then
  row S3-1 "S3 Block Public Access (cuenta)" PASS alta ""
else row S3-1 "S3 Block Public Access (cuenta)" FAIL alta "no está activo en las 4 opciones a nivel cuenta"; fi

nb=$(aws budgets describe-budgets $G --account-id "$ACCT" --query 'length(Budgets)' --output text 2>/dev/null)
[ "${nb:-0}" != "0" ] && [ "$nb" != "None" ] && row COST-1 "AWS Budgets configurados" PASS baja "$nb budgets" \
  || row COST-1 "AWS Budgets configurados" WARN baja "sin budgets / alertas de costo"

for r in $REGIONS; do
  C="--profile $P --region $r"
  echo
  echo "## Región $r"
  echo "| ID | Control | Estado | Sev. | Detalle |"
  echo "|---|---|---|---|---|"

  trails=$(aws cloudtrail describe-trails $C --include-shadow-trails --output json 2>/dev/null)
  mr=$(echo "$trails" | jq -r '[.trailList[] | select(.IsMultiRegionTrail)] | .[0].TrailARN // empty')
  if [ -n "$mr" ]; then
    logging=$(aws cloudtrail get-trail-status $C --name "$mr" --query IsLogging --output text 2>/dev/null)
    val=$(echo "$trails" | jq -r --arg a "$mr" '.trailList[] | select(.TrailARN==$a) | .LogFileValidationEnabled')
    kms=$(echo "$trails" | jq -r --arg a "$mr" '.trailList[] | select(.TrailARN==$a) | (.KmsKeyId // "sin KMS")')
    [ "$logging" = "True" ] && row CT-1 "CloudTrail multi-región activo" PASS crítica "${mr##*/}" \
      || row CT-1 "CloudTrail multi-región activo" FAIL crítica "${mr##*/} existe pero NO está logueando"
    [ "$val" = "true" ] && row CT-2 "CloudTrail log file validation" PASS media "" || row CT-2 "CloudTrail log file validation" FAIL media "desactivado"
    [ "$kms" != "sin KMS" ] && row CT-3 "CloudTrail cifrado con KMS" PASS baja "" || row CT-3 "CloudTrail cifrado con KMS" WARN baja "SSE-S3 por defecto"
  else
    row CT-1 "CloudTrail multi-región activo" FAIL crítica "no hay trail multi-región (solo Event History de 90 días)"
  fi

  det=$(aws guardduty list-detectors $C --query 'DetectorIds[0]' --output text 2>/dev/null)
  if [ -n "$det" ] && [ "$det" != "None" ]; then
    st=$(aws guardduty get-detector $C --detector-id "$det" --query Status --output text 2>/dev/null)
    [ "$st" = "ENABLED" ] && row GD-1 "GuardDuty habilitado" PASS alta "" || row GD-1 "GuardDuty habilitado" FAIL alta "detector $st"
    nf=$(aws guardduty list-findings $C --detector-id "$det" --finding-criteria '{"Criterion":{"severity":{"Gte":7},"service.archived":{"Eq":["false"]}}}' --query 'length(FindingIds)' --output text 2>/dev/null)
    [ "${nf:-0}" = "0" ] && row GD-2 "Sin findings GuardDuty high abiertos" PASS alta "" || row GD-2 "Sin findings GuardDuty high abiertos" FAIL alta "$nf findings severidad ≥7"
  else row GD-1 "GuardDuty habilitado" FAIL alta "no habilitado"; fi

  aws securityhub describe-hub $C >/dev/null 2>&1 && row SH-1 "Security Hub habilitado" PASS media "" \
    || row SH-1 "Security Hub habilitado" FAIL media "no habilitado"

  rec=$(aws configservice describe-configuration-recorder-status $C --query 'ConfigurationRecordersStatus[0].recording' --output text 2>/dev/null)
  [ "$rec" = "True" ] && row CFG-1 "AWS Config grabando" PASS media "" || row CFG-1 "AWS Config grabando" FAIL media "sin recorder activo"

  na=$(aws accessanalyzer list-analyzers $C --query 'length(analyzers[?status==`ACTIVE`])' --output text 2>/dev/null)
  [ "${na:-0}" != "0" ] && row AA-1 "IAM Access Analyzer" PASS media "$na analyzers" || row AA-1 "IAM Access Analyzer" FAIL media "sin analyzer activo"

  ebs=$(aws ec2 get-ebs-encryption-by-default $C --query EbsEncryptionByDefault --output text 2>/dev/null)
  [ "$ebs" = "True" ] && row EC2-1 "EBS cifrado por defecto" PASS media "" || row EC2-1 "EBS cifrado por defecto" FAIL media "desactivado"

  open=$(aws ec2 describe-security-groups $C --output json 2>/dev/null | jq -r '
    .SecurityGroups[] as $g | $g.IpPermissions[]
    | select((.IpRanges[]?.CidrIp=="0.0.0.0/0") or (.Ipv6Ranges[]?.CidrIpv6=="::/0"))
    | select(.IpProtocol=="-1" or ((.FromPort // 0) <= 22 and (.ToPort // 65535) >= 22)
             or ((.FromPort // 0) <= 3389 and (.ToPort // 65535) >= 3389)
             or ((.FromPort // 0) <= 5432 and (.ToPort // 65535) >= 5432)
             or ((.FromPort // 0) <= 3306 and (.ToPort // 65535) >= 3306)
             or ((.FromPort // 0) <= 6379 and (.ToPort // 65535) >= 6379))
    | "\($g.GroupId)(\(if .IpProtocol=="-1" then "all" else "\(.FromPort)-\(.ToPort)" end))"' | sort -u | paste -sd' ' -)
  [ -z "$open" ] && row EC2-2 "SGs sin admin/DB abiertos a internet" PASS alta "" \
    || row EC2-2 "SGs sin admin/DB abiertos a internet" FAIL alta "$open"

  imds=$(aws ec2 describe-instances $C --filters Name=instance-state-name,Values=running \
    --query 'Reservations[].Instances[?MetadataOptions.HttpTokens!=`required`].InstanceId' --output text 2>/dev/null | tr '\t' ' ' | xargs)
  [ -z "$imds" ] && row EC2-3 "EC2 con IMDSv2 obligatorio" PASS media "" || row EC2-3 "EC2 con IMDSv2 obligatorio" FAIL media "$imds"

  dv=$(aws ec2 describe-vpcs $C --filters Name=is-default,Values=true --query 'Vpcs[0].VpcId' --output text 2>/dev/null)
  [ "$dv" = "None" ] || [ -z "$dv" ] && row VPC-1 "Sin VPC default" PASS baja "" || row VPC-1 "Sin VPC default" WARN baja "$dv"

  rds=$(aws rds describe-db-instances $C --output json 2>/dev/null)
  pub=$(echo "$rds" | jq -r '[.DBInstances[]? | select(.PubliclyAccessible) | .DBInstanceIdentifier] | join(" ")')
  unenc=$(echo "$rds" | jq -r '[.DBInstances[]? | select(.StorageEncrypted|not) | .DBInstanceIdentifier] | join(" ")')
  [ -z "$pub" ] && row RDS-1 "RDS no públicos" PASS alta "" || row RDS-1 "RDS no públicos" FAIL alta "$pub"
  [ -z "$unenc" ] && row RDS-2 "RDS cifrados" PASS alta "" || row RDS-2 "RDS cifrados" FAIL alta "$unenc"
done

echo
echo "**Resumen:** $FAILS FAIL · $WARNS WARN · $PASSES PASS"
