# Registro de hallazgos AWS (AWS-NNN)

Seguridad, gobierno y costo de las cuentas AWS. Toma el último ID + 1; no borres filas (cambia el estado).
Severidad ≥ media se refleja en el brain como `SEC-NNN` ([[hallazgos-seguridad]]).

| ID | Fecha | Sev. | Cuenta | Área | Hallazgo | Evidencia | Recomendación | Estado | SEC / CHG |
|---|---|---|---|---|---|---|---|---|---|
| AWS-001 | 2026-12-07 | alta | 438605559430 (zapp, prod) | Gobierno | La cuenta principal (dev + prod) está **fuera de la Organization** `o-g39zbeffkt`: sin SCPs, sin acceso por Identity Center, sin servicios de seguridad centralizados | `snapshots/2026-12-07-org-accounts.md`; perfil `zapp` resuelve a 438605559430 | Invitar la cuenta a la Org (OU Prod), habilitar acceso SSO y luego SCPs base. Requiere plan (ADR) | abierto | SEC-001 |
| AWS-002 | 2026-12-07 | alta | 438605559430 (zapp, prod) | IAM | Acceso a prod desde la estación de trabajo con **llave estática** del IAM user de CI `deployment-serverless` | `./scripts/profiles.sh` (tipo ESTÁTICA) | Acceso humano por SSO; CI por OIDC; rotar y luego retirar la llave local | abierto | SEC-002 |
| AWS-003 | 2026-12-07 | media | local | Estación | `~/.aws/credentials` con permisos `644` (legible por otros usuarios locales) con 4 llaves estáticas | `stat ~/.aws/credentials` | `chmod 600 ~/.aws/credentials` (lo ejecuta el usuario) | abierto | SEC-003 |
| AWS-004 | 2026-12-07 | baja | ? | Estación | Perfil `default` con llave estática inválida/revocada | `profiles.sh`: InvalidClientTokenId | Quitar la entrada `[default]` del archivo de credenciales | abierto | — |
| AWS-005 | 2026-12-07 | media | todas las SSO | IAM | Todos los perfiles SSO usan permission set `AdministratorAccess`; no hay rol read-only para operación/agentes | `profiles.sh` (roles `AWSReservedSSO_AdministratorAccess_*`) | Crear permission sets `ReadOnlyAccess`/`SecurityAudit` y usarlos por defecto; Admin solo para cambios | abierto | SEC-004 |
| AWS-006 | 2026-12-07 | media | 644623768455 (Zapp QA) | Gobierno | Cuenta QA en la Org sin perfil local ni documentación (propósito, dueño, acceso) | `snapshots/2026-12-07-org-accounts.md` | Confirmar uso; agregar perfil SSO y correr discovery/baseline | abierto | — |
| AWS-007 | 2026-12-07 | info | 450923378041 | Gobierno | Cuenta con IAM user `gumonet-developer` fuera de la Org; propósito desconocido (¿personal?) | `profiles.sh` | Confirmar con el usuario si es de Zapp | abierto | — |

Estados: abierto · en curso · resuelto (verificado AAAA-MM-DD) · aceptado (ver `memory/accepted-risks.md`).
