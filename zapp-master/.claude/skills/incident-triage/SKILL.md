---
name: incident-triage
description: Triage e investigación de incidentes de producción en Zapp (errores, caídas, latencia, transacciones fallidas, alertas). Úsalo cuando el usuario reporte que algo falla, suba un error, llegue una alerta, o pida un postmortem.
---

# incident-triage

## 1. Encuadre (2 min)
- Qué se ve afectado, desde cuándo (hora + zona horaria), entorno, severidad estimada (SEV1 caída total / SEV2 degradación fuerte / SEV3 parcial / SEV4 menor).
- Crea la nota `brain/45-incidentes/AAAA-MM-DD-<tema>.md` con `templates/incidente.md` y ve llenando la línea de tiempo.

## 2. Evidencia (solo lectura)
- Grafana Cloud MCP: logs (Loki), métricas (Prometheus/CloudWatch), trazas (Tempo), alertas activas, incidentes abiertos.
- Payment link: skill `faro-analisis`.
- AWS: estado de servicios ECS/Lambda, eventos recientes, CloudWatch alarms, despliegues recientes (`gh run list`, historial de task definitions).
- ¿Hubo deploy/cambio cerca de la hora de inicio? Es la primera hipótesis.
- Nunca copies datos personales de clientes ni payloads con datos sensibles a la nota: usa IDs de transacción o conteos.

## 3. Mitigar
- Propón la mitigación más reversible (rollback de deploy, escalar, feature flag). Cualquier acción que cambie estado → `change-proposal`
  (en SEV1 puede ser una propuesta corta en el chat, pero siempre con rollback y aprobación explícita).

## 4. Cerrar
- Completa la nota: impacto, causa raíz (5 porqués), acciones con dueño.
- Hallazgos → `findings/findings-register.md` (OPS-NNN); de seguridad → brain `35-seguridad/hallazgos-seguridad`.
- Si se usó o faltó un runbook, créalo/actualízalo en `brain/40-procesos/runbooks/`. Registra en `brain/log.md`.
