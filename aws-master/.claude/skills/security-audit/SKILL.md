---
name: security-audit
description: Revisa la postura de seguridad de una o varias cuentas AWS de Zapp contra el baseline (root/MFA, IAM users y llaves, CloudTrail, GuardDuty, Security Hub, Config, Access Analyzer, S3 Block Public Access, EBS, SGs abiertos, IMDSv2, RDS) y entrega recomendaciones priorizadas. Úsalo cuando pidan "revisa la seguridad", "auditoría", "recomendaciones de seguridad", baseline periódico, o antes/después de un cambio relevante.
---

# security-audit

Solo lectura. Controles, severidad y remediación: `context/security-baseline.md`.

1. **Alcance:** confirma con el usuario cuenta(s) y regiones. Para la cuenta `zapp` (prod) pide confirmación explícita
   antes de correr el barrido. Regiones por defecto: la del perfil (sandboxes Transfast/Bancoppel en `eu-west-1`).
2. **Barrido:** `./scripts/security-baseline.sh <perfil> <región…> > snapshots/AAAA-MM-DD-<perfil>-baseline.md`.
   Complementa a mano lo que el script no cubre si la tarea lo pide (Identity Center, SCPs, KMS rotation,
   buckets con política pública, roles con trust `*` o cross-account, Lambda URLs públicas, ECR scan, Backup).
3. **Interpreta** cada FAIL/WARN: confirma que no es falso positivo (p. ej. SG abierto pero sin ENIs adjuntas)
   y revisa `memory/accepted-risks.md` antes de reportar algo ya aceptado.
4. **Registra** cada hallazgo nuevo como `AWS-NNN` en `findings/findings-register.md` (último + 1) con evidencia
   (recurso, región, snapshot). No dupliques: si ya existe, actualiza estado/evidencia.
   Los de severidad media o mayor van también al brain como `SEC-NNN` (`brain-sync`).
5. **Recomendaciones:** por cada hallazgo: qué, riesgo, control (CIS AWS v3 / AWS FSBP), dónde, cómo (IaC o comando),
   esfuerzo (S/M/L) y verificación. Ordena por severidad × exposición (prod > QA > sandbox).
   Agrupa "quick wins" (≤ 1 h, sin impacto) y propón `change-proposal` para los que el usuario quiera ejecutar.
6. **Brain:** actualiza la matriz cuenta × control de `35-seguridad/aws-postura-seguridad.md` (PASS/FAIL/—, fecha).
7. Reporta: resumen (FAIL/WARN/PASS por cuenta), top 5 riesgos, quick wins, notas tocadas.
