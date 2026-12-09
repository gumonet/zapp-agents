---
id: CHG-001
titulo: WAF rate limit por IP+Host sin estáticos, respuesta 429 amigable, logs del WAF y caché de /assets/*
estado: ejecutada (infra) · pendiente deploy del front
fecha: 2026-11-28
entorno: dev → prod
cuenta/perfil: zapp (438605559430) · us-east-1
riesgo: medio
relacionado: PROD-2288 (y PROD-2084)
---
# CHG-001 — WAF y caché del Payment Link (PROD-2288)

## Contexto y motivo
`RateLimit-Global` (200 req/5 min por IP, sumando todos los hosts y estáticos) bloqueó hasta 110 mil req/día
(2–6 nov 2026), ~95% móviles. Causa del 403 al recargar el Payment Link.

## Cambio propuesto
Repo `zapp-ecs-cluster-definition`, rama `fix/PROD-2288-waf-rate-limit`:
- `lib/modules/waf.ts`: regla `RateLimit-Api` (1000 req/5 min, clave IP + Host, excluye estáticos por regex de ruta),
  bloqueo con 429 + HTML amigable + `retry-after: 300`; logs del WAF a CloudWatch `aws-waf-logs-<prefix>` (30 días,
  redacta authorization, cookie y query string).
- `lib/modules/cloudfront.ts` + `lib/main-infra.ts`: behavior `/assets/*` con cache policy (Host en la clave, TTL por defecto 0).

Repo `zapp-frontend-payment-link`, rama `fix/PROD-2288-asset-cache-headers`:
- `nginx.conf`: `/assets/` → `max-age=31536000, immutable` y 404 si no existe; resto → `no-cache`.

## Alcance (blast radius)
- WebACL compartido por todas las distribuciones de cada stack (payments, payin, core, pricing, fn, docs, APIs).
- Sin reemplazos (cdk diff con change set). AI stacks comparten el módulo: reciben el cambio en su próximo deploy.
- Logs WAF: ~USD 5–20/mes estimado en CloudWatch Logs.

## Verificación
- `aws wafv2 get-web-acl` muestra `RateLimit-Api`; `get-logging-configuration` existe; llegan eventos al log group.
- Métrica `BlockedRequests` de `*-rate-api` baja vs `*-rate-global`; 0 bloqueos de payments en 24 h (criterio 3).
- Tras deploy del front: `curl -I https://payments.zapp.global/assets/<bundle>.js` → `cache-control ... immutable`, `x-cache: Hit` en la 2ª.

## Rollback
`git revert` del commit y `cdk deploy` del stack (≈5–15 min de propagación CloudFront). El log group queda (RETAIN).

## Aprobación
- [x] Aprobado por el usuario en la conversación (2026-11-28): "Activa los logs… ajustemos los límites… respuesta amigable… aplica".
- Resultado de la ejecución (2026-11-28):
  - `MainGlobalInfraStackDev` desplegado y validado: 1200 req estáticas sin bloqueo; dinámicas → 429 con página amigable y
    `retry-after: 300`; estáticos siguen sirviendo durante el bloqueo; otro host desde la misma IP no se bloquea;
    logs en `aws-waf-logs-zapp-main-dev` con query string redactado.
  - `MainGlobalInfraStackProd` desplegado: `RateLimit-Api` activo, logs en `aws-waf-logs-zapp-main-prod`, smoke test OK.
  - Desplegado desde la rama local **sin commit**: hay que hacer commit/merge para que el próximo deploy no lo revierta.
  - AI stacks (`MainGlobalInfraStackAi*`) NO desplegados: recibirán el cambio en su próximo deploy.
  - Pendiente: deploy de `nginx.conf` del Payment Link (activa la caché de `/assets/*`) y validación 24 h (criterio 3).
