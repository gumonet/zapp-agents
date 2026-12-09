#!/usr/bin/env bash
# Inventario (conteos) de recursos de una cuenta por región. No lee datos ni secretos.
# Uso: ./scripts/account-inventory.sh <perfil> [región ...]
#      Sin regiones: usa la región del perfil. Con "all": todas las regiones habilitadas.
set -u
P="${1:?uso: $0 <perfil> [regiones...|all]}"; shift
DEF_R=$(aws configure get region --profile "$P" 2>/dev/null); DEF_R="${DEF_R:-us-east-1}"
id=$(aws sts get-caller-identity --profile "$P" --region "$DEF_R" --query Account --output text 2>&1) \
  || { echo "ERROR sts ($P): $id"; exit 1; }

if [ "${1:-}" = "all" ]; then
  REGIONS=$(aws ec2 describe-regions --profile "$P" --region "$DEF_R" --query 'Regions[].RegionName' --output text)
elif [ $# -gt 0 ]; then REGIONS="$*"; else REGIONS="$DEF_R"; fi

n() { # cuenta líneas no vacías de una salida text; "err" si falla
  local out; out=$("$@" --output text 2>/dev/null) || { echo "err"; return; }
  echo "$out" | tr '\t' '\n' | grep -cvE '^[[:space:]]*$|^None$' | tr -d ' '
}

echo "# Inventario — perfil \`$P\` · cuenta $id · $(date +%F)"
alias_=$(aws iam list-account-aliases --profile "$P" --region "$DEF_R" --query 'AccountAliases[0]' --output text 2>/dev/null)
echo "- Alias: ${alias_:-—}"
echo "- Regiones habilitadas: $(aws ec2 describe-regions --profile "$P" --region "$DEF_R" --query 'length(Regions)' --output text 2>/dev/null)"
echo
echo "## Globales"
echo "| Recurso | Cantidad |"
echo "|---|---|"
echo "| S3 buckets | $(n aws s3api list-buckets --profile "$P" --region "$DEF_R" --query 'Buckets[].Name') |"
echo "| CloudFront distributions | $(n aws cloudfront list-distributions --profile "$P" --region us-east-1 --query 'DistributionList.Items[].Id') |"
echo "| Route53 hosted zones | $(n aws route53 list-hosted-zones --profile "$P" --region us-east-1 --query 'HostedZones[].Id') |"
echo "| IAM users | $(n aws iam list-users --profile "$P" --region "$DEF_R" --query 'Users[].UserName') |"
echo "| IAM roles | $(n aws iam list-roles --profile "$P" --region "$DEF_R" --query 'Roles[].RoleName') |"
echo
echo "## Por región"
echo "| Región | VPCs | EC2 (running) | ECS clusters | Lambda | RDS | DynamoDB | ALB/NLB | EKS | SQS | SNS | Secrets |"
echo "|---|---|---|---|---|---|---|---|---|---|---|---|"
for r in $REGIONS; do
  c="--profile $P --region $r"
  echo "| $r | $(n aws ec2 describe-vpcs $c --query 'Vpcs[].VpcId') \
| $(n aws ec2 describe-instances $c --filters Name=instance-state-name,Values=running --query 'Reservations[].Instances[].InstanceId') \
| $(n aws ecs list-clusters $c --query 'clusterArns[]') \
| $(n aws lambda list-functions $c --query 'Functions[].FunctionName') \
| $(n aws rds describe-db-instances $c --query 'DBInstances[].DBInstanceIdentifier') \
| $(n aws dynamodb list-tables $c --query 'TableNames[]') \
| $(n aws elbv2 describe-load-balancers $c --query 'LoadBalancers[].LoadBalancerName') \
| $(n aws eks list-clusters $c --query 'clusters[]') \
| $(n aws sqs list-queues $c --query 'QueueUrls[]') \
| $(n aws sns list-topics $c --query 'Topics[].TopicArn') \
| $(n aws secretsmanager list-secrets $c --query 'SecretList[].Name') |"
done
