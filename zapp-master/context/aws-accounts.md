# Cuentas AWS de Zapp

> Inventario inicial basado solo en los nombres de perfil de `~/.aws/config` (2026-11-27). **Sin verificar en vivo.**
> Completar con `aws sts get-caller-identity --profile <perfil>` y `aws organizations list-accounts --profile zapp-master`.

SSO session: `zapp` → login: `aws sso login --sso-session zapp`

| Perfil | Account ID | Propósito (por confirmar) | Entorno | Verificado |
|---|---|---|---|---|
| `zapp-master` | ? | Probablemente cuenta de administración de la Organization | ? | no |
| `zapp` | 438605559430 | Cuenta principal: ECS, CloudFront, WAF (IAM user `deployment-serverless`) | dev + prod | sí (2026-11-27) |
| `zapp-b2b-banrural-sandbox` | ? | Sandbox B2B para Banrural | sandbox | no |
| `zapp-b2b-transfast-sandbox` | ? | Sandbox B2B para Transfast | sandbox | no |
| `zapp-b2b-bancoppel-sandbox` | ? | Sandbox B2B para BanCoppel | sandbox | no |

Región principal: `us-east-1`. El perfil `zapp-master` usa SSO (`aws sso login --sso-session zapp`).

Cuando se verifique, propagar a la nota del brain [[cuentas-aws]].
