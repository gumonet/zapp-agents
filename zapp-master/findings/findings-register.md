# Registro de hallazgos operativos (OPS-NNN)

Hallazgos de infraestructura, confiabilidad, costos y seguridad operativa. Toma el último ID + 1.
Los hallazgos de seguridad también se registran en el brain: [[hallazgos-seguridad]].

| ID | Fecha | Severidad | Área | Hallazgo | Evidencia (recurso/archivo) | Recomendación | Estado | Propuesta |
|---|---|---|---|---|---|---|---|---|
| OPS-001 | 2026-11-27 | alta | Edge | WAF bloqueaba usuarios legítimos: rate limit 200/5 min por IP sumando hosts y estáticos | `zapp-main-prod-webacl`, `RateLimit-Global`; hasta 110k bloqueos/día | Rate limit IP + Host sin estáticos, 429 amigable | resuelto (verificado en vivo 2026-11-30) | CHG-001 |
| OPS-002 | 2026-11-27 | media | Observabilidad | Logs del WAF y de CloudFront desactivados | WAF prod/dev, distribuciones con WAF | WAF: activado (CHG-001). CloudFront: activar logs | en curso | CHG-001 |
| OPS-003 | 2026-11-28 | media | IaC | `zapp-ecs-cluster-definition` se despliega a mano desde máquinas locales, sin CI | repo sin workflows | Pipeline o al menos validación de rama antes de `cdk deploy` | abierto | — |
| OPS-004 | 2026-12-07 | alta | Cómputo / IaC | `zapp-core` (API de remesas B2C) corre en un solo EC2 por entorno, sin IaC, y su scheduler (APScheduler, ~18 jobs de FX, Slack, Customer.io, Google Ads) vive dentro del proceso web | `main.py` (`BackgroundScheduler`), `.github/workflows/prod.yml` (deploy por SSM a `EC2_PROD_INSTANCE_ID`), sin carpeta de IaC (según código, sin verificar en AWS) | Verificar la instancia en vivo (AMI, backups, alarmas); codificar la EC2 o migrar a ECS; separar los jobs (EventBridge Scheduler o un worker único con lock) antes de escalar a más réplicas | abierto | — |
| OPS-005 | 2026-12-07 | baja | Mantenimiento | `zapp-core` con dependencias y base desactualizadas, y librerías de test en la imagen de producción | `requirements.txt` (boto3 1.28, requests 2.31, python-jose 3.3, pytest, mock), `Dockerfile` (python:3.11.6) | Actualizar dependencias con Dependabot ya configurado; separar requirements de dev | abierto | — |

Severidad: crítica · alta · media · baja · info. Estado: abierto · en curso · resuelto (verificado en vivo) · aceptado (riesgo).
