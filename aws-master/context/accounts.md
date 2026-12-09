# Cuentas AWS de Zapp — inventario operativo

> Fuente: `./scripts/profiles.sh` y `./scripts/org-accounts.sh zapp-master` (verificado en vivo 2026-12-07).
> Snapshot: `snapshots/2026-12-07-org-accounts.md`. Reflejo en el brain: `30-arquitectura/cuentas-aws.md`.

## AWS Organization
- ID `o-g39zbeffkt` · feature set `ALL` · management `290723902208` (Zapp Master).
- SCPs **habilitadas** en root `r-brst` (políticas adjuntas: por revisar).
- Acceso humano: IAM Identity Center, SSO session `zapp` (`aws sso login --sso-session zapp`), región SSO `us-east-1`.
  Todos los perfiles SSO usan el permission set `AdministratorAccess`.

## Cuentas
| Account ID | Nombre | OU | Perfil local | Acceso | Región | Entorno | Verificado |
|---|---|---|---|---|---|---|---|
| 290723902208 | Zapp Master | Root | `zapp-master` | SSO AdministratorAccess | us-east-1 | management | 2026-12-07 |
| 644623768455 | Zapp QA | Root/Zapp | — (**sin perfil**) | ? | ? | QA | 2026-12-07 (solo en Org) |
| 921315580212 | Banrural SandBox | Root/Banrural | `zapp-b2b-banrural-sandbox` | SSO AdministratorAccess | us-east-1 | sandbox B2B | 2026-12-07 |
| 780159658190 | Transfast Sandbox | Root/Transfast | `zapp-b2b-transfast-sandbox` | SSO AdministratorAccess | eu-west-1 | sandbox B2B | 2026-12-07 |
| 385539206589 | Bancoppel Sandbox | Root/Bancoppel | `zapp-b2b-bancoppel-sandbox` | SSO AdministratorAccess | eu-west-1 | sandbox B2B | 2026-12-07 |
| 438605559430 | (zapp — plataforma principal) | **fuera de la Organization** | `zapp` | IAM user `deployment-serverless`, llave estática | us-east-1 | dev + prod | 2026-12-07 |
| 450923378041 | ? | fuera de la Organization | `gumonet`, `gumonet-virginia` | IAM user `gumonet-developer`, llave estática | us-west-1 / us-east-1 | ? (¿personal?) | 2026-12-07 |

## Perfiles locales
| Perfil | Tipo | Estado (2026-12-07) |
|---|---|---|
| `zapp-master`, `zapp-b2b-*` | SSO (`zapp`) | OK |
| `zapp` | llave estática (IAM user de deploy) | activa |
| `gumonet`, `gumonet-virginia` | llave estática | activa |
| `default` | llave estática | **inválida/revocada** — no usar |

## Reglas de uso
- Nunca uses `default`. Pasa siempre `--profile` y `--region`.
- `zapp` = producción: barridos y cambios solo con confirmación explícita del usuario.
