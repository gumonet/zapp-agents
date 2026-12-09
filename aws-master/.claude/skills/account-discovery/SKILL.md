---
name: account-discovery
description: Inventaría y mapea las cuentas AWS de Zapp (Organization, OUs, cuentas, perfiles locales, tipo de acceso, regiones y recursos) y detecta gaps de estructura. Úsalo cuando el usuario pida "inventaría/mapea las cuentas", al aparecer una cuenta o perfil nuevo, o para verificar que context/accounts.md y el brain siguen vigentes.
---

# account-discovery

Todo en **solo lectura**. Perfiles y account IDs vigentes: `context/accounts.md`.

1. **Perfiles locales:** `./scripts/profiles.sh` → tipo de credencial (sso / ESTÁTICA), cuenta real (sts), región, sesión.
   Si hay `SSO sin login`, pide `! aws sso login --sso-session zapp` y repite.
2. **Organization:** `./scripts/org-accounts.sh zapp-master` → OUs, cuentas, SCPs habilitadas, cuentas sin perfil.
   Para SCPs adjuntas: `aws organizations list-policies --filter SERVICE_CONTROL_POLICY` y
   `list-targets-for-policy` (solo lectura). Identity Center: `aws sso-admin list-instances` / `list-permission-sets`
   / `list-account-assignments` con `--profile zapp-master`.
3. **Por cuenta** (pregunta antes si es prod y el usuario no lo pidió explícitamente):
   `./scripts/account-inventory.sh <perfil> [regiones|all]` → guarda en `snapshots/AAAA-MM-DD-<perfil>-inventory.md`.
4. **Gaps de estructura** a buscar:
   - Cuentas fuera de la Organization (standalone) o cuentas de la Org sin perfil/acceso documentado.
   - Acceso con IAM users / llaves estáticas en vez de Identity Center.
   - Sin separación prod / no-prod (misma cuenta), sin OU de Security/Log Archive, sin SCPs base.
   - Regiones con recursos fuera de las regiones esperadas (us-east-1, eu-west-1).
   - Permission sets solo `AdministratorAccess` (sin read-only / least-privilege).
5. **Registra:**
   - `context/accounts.md` (tabla viva; marca "verificado AAAA-MM-DD").
   - Gaps nuevos como `AWS-NNN` en `findings/findings-register.md` (seguridad → también `SEC-NNN` en el brain).
   - Preguntas sin respuesta (dueño, propósito) en `memory/open-questions.md`.
   - Luego ejecuta `brain-sync` (estructura → `30-arquitectura/cuentas-aws.md`).
6. Reporta al usuario: tabla de cuentas, gaps priorizados, preguntas abiertas.
