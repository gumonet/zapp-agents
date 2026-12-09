# Baseline de seguridad AWS — controles

Referencias: CIS AWS Foundations Benchmark v3 y AWS Foundational Security Best Practices (FSBP).
IDs de control = columna `ID` de `scripts/security-baseline.sh`.

## Severidad
| Nivel | Criterio | Objetivo de remediación |
|---|---|---|
| crítica | Compromiso total de la cuenta o pérdida de trazabilidad (root sin MFA, sin CloudTrail) | inmediato (≤ 48 h) |
| alta | Exposición directa a internet o credencial de larga vida con privilegios | ≤ 2 semanas |
| media | Falta de detección/gobierno (GuardDuty, Config, Org, password policy) | ≤ 1 mes |
| baja | Higiene / defensa en profundidad | backlog |
| info | Observación sin riesgo directo | — |
Ajuste: un mismo control en prod sube un nivel respecto a sandbox si hay datos reales.

## Controles
| ID | Control | Sev. | Remediación típica |
|---|---|---|---|
| IAM-1 | MFA en root (idealmente hardware) | crítica | Consola root → Security credentials → MFA |
| IAM-2 | Root sin access keys | crítica | Borrar llaves root |
| IAM-3 | Password policy (≥14, reuse 24) | media | `iam update-account-password-policy` |
| IAM-4 | Minimizar IAM users (usar Identity Center / roles) | media | Migrar humanos a SSO, CI a OIDC (GitHub → `AssumeRoleWithWebIdentity`) |
| IAM-5 | Usuarios con consola tienen MFA | alta | Forzar MFA / política deny-sin-MFA |
| IAM-6 | Access keys ≤ 90 días | alta | Rotar o reemplazar por rol |
| IAM-7 | Sin llaves sin uso > 90 días | media | Desactivar → borrar |
| IAM-8 | Una llave activa por usuario | baja | Borrar la sobrante |
| IAM-9 | Sin AdministratorAccess directo a users | alta | Grupos/roles least-privilege |
| ACC-1 | Contacto de seguridad alterno | baja | `account put-alternate-contact` |
| ORG-1 | Cuenta dentro de la Organization | media | Invitar cuenta a la Org, aplicar SCPs base |
| S3-1 | S3 Block Public Access a nivel cuenta | alta | `s3control put-public-access-block` |
| COST-1 | AWS Budgets / alertas | baja | Budget mensual + alerta 80/100 % |
| CT-1 | CloudTrail multi-región logueando | crítica | Trail de organización a cuenta Log Archive |
| CT-2 | Log file validation | media | `--enable-log-file-validation` |
| CT-3 | CloudTrail con KMS | baja | CMK dedicada |
| GD-1/2 | GuardDuty habilitado y sin findings high | alta | Delegated admin en la Org, todas las regiones |
| SH-1 | Security Hub (FSBP + CIS) | media | Delegated admin, agregación central |
| CFG-1 | AWS Config grabando | media | Recorder + delivery channel |
| AA-1 | IAM Access Analyzer | media | Analyzer de organización |
| EC2-1 | EBS cifrado por defecto | media | `ec2 enable-ebs-encryption-by-default` por región |
| EC2-2 | SGs sin 22/3389/DB/all abiertos a 0.0.0.0/0 | alta | Restringir CIDR / SSM Session Manager |
| EC2-3 | IMDSv2 obligatorio | media | `modify-instance-metadata-options --http-tokens required` + default de cuenta |
| VPC-1 | Sin VPC default | baja | Borrar VPC default sin uso |
| RDS-1/2 | RDS no públicos y cifrados | alta | `PubliclyAccessible=false`; cifrado requiere snapshot+restore |

## Gobierno multi-cuenta (objetivo)
- Todas las cuentas dentro de la Org; OUs `Security`, `Prod`, `NonProd`, `Sandbox`.
- Cuentas `Log Archive` y `Security/Audit` dedicadas; CloudTrail/Config/GuardDuty/Security Hub organizacionales.
- SCPs base: deny salir de la Org, deny desactivar CloudTrail/GuardDuty/Config, deny regiones no usadas, deny root.
- Acceso humano solo por Identity Center, con permission sets ReadOnly / PowerUser / Admin (break-glass).
- CI/CD con OIDC, sin llaves estáticas.
