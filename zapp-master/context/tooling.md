# Herramientas disponibles para zapp-master

| Herramienta | Uso | Notas |
|---|---|---|
| AWS CLI (perfiles `zapp*`) | Inventario, estado, costos | Ver `aws-accounts.md`; siempre `--profile` |
| MCP Grafana Cloud | Logs (Loki), métricas (Prometheus), trazas (Tempo), alertas, incidentes, OnCall | Primera parada para incidentes |
| Skill `faro-analisis` | Errores y conversión del payment link (Faro) | |
| `gh` CLI | PRs, Actions, estado de CI | Merge/run/secret → requiere aprobación |
| MCP Slack | Leer canales de alertas/incidentes | Enviar mensajes solo con OK explícito |
| MCP Atlassian / ClickUp | Tickets y documentación | |
| AWS CDK | IaC (`cdk diff` libre; `cdk deploy` con aprobación) | Skill `cdk-infra-scaffold` para nuevos proyectos |

Por completar: CI/CD real usado (GitHub Actions / CodePipeline / otro), registry de imágenes, canal de alertas, on-call.
