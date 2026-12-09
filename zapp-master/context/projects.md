# Proyectos en ~/Projects/zapapp

> Catálogo inicial (2026-11-27) armado **solo con los nombres de carpeta**: no se abrió ningún repo.
> Revisado el 2026-12-07 tras migrar de equipo: hay 68 repos + `Agents/`. Los repos que no se clonaron en el equipo nuevo están en la sección *No presentes localmente*.
> La categoría es una suposición. Cuando se documente un repo con `repo-onboard`, marca `doc` = ✔ y enlaza su nota del brain.
> La carpeta de llaves (`keys/`) no existe en el equipo nuevo; si vuelve a aparecer, sigue **prohibida** para el agente.

| Repo | Categoría (supuesta) | Doc |
|---|---|---|
| zapp-core | Core de remesas B2C (API + jobs de FX) | ✔ [[zapp-core]] (2026-12-07) |
| zapp-core-payin · zapp-core-pricing · zapp-core-transnetwork | Core de pagos | |
| zapp-cores-notifications · zapp-cores-remittances · zapp-cores-unir-operations | Core (remesas, notificaciones, operaciones UNIR) | |
| zapp-ms-core-oauth | Auth | |
| zapp-payment-link-back · zapp-frontend-payment-link · app-qa-paymentlink | Payment link | |
| zapp-mf-new-user · zapp-mf-payment-container · zapp-ui-definitions | Micro-frontends / UI | |
| zapp-b2b-nexus · zapp-b2b-platform · zapp-b2b-infra-base | B2B | |
| zapp-fraudnet-core · zapp-fraudnet-core-banking · zapp-fraudnet-core-identity · zapp-cerberus (+ _bk) | Fraude / riesgo | |
| zapp-kyc-infra | KYC | |
| zapp-notifications · zapp-notifications-scheduler · zapp-notifications-system · zapp-send-tx--notifications · zapp-email | Notificaciones / mensajería | |
| zapp-ratewatch · zapp-invoice-builder · zapp-polygon-processor · zapp-cron-events · zapp-bm-functions | Servicios varios | |
| zapp-lambdas · zapp-lambdas-core | Lambdas | |
| zapp-ecs-cluster-definition · barri-ovrealll-infra · zapp-ec2-proxy-config · zapp-proxy-server · zapp-vpn-server | Infraestructura | |
| lambda-monitoring-metabase | Observabilidad | |
| zapp-database | Base de datos | |
| airflow-dags · etl_source_codes · etl-dynamo · etl-finance-mkt · facebook_ads_etl · google_analytics_etl · zapp-etl-botmaker · zapp-etl-marketing-metrics · zapp-etl-pipelines (+ -bk) · zapp-etl-redis · zapp-eton-retention-errors · zapp-bigquery-migration | Datos / ETL | |
| zapp-ai-api · zapp-llm-core · zapp-vertex-ollama · zapp-mago-de-oz (+ v2) · core-mago-de-oz · zapp-QA-mago-de-oz · zapp-mcp · zapp-calude-mcp · claude-agents | IA / LLM / agentes | |
| zapp-qa-automation · zapp-qa-botmaker | QA | |
| zapp-usefull-scripts | Utilidades | |
| Agents/ | Workspaces de agentes: `Agents/zapp-master` (este) y `Agents/dba` | |

## No presentes localmente (2026-12-07)

Estaban en el equipo anterior y no se clonaron en el nuevo. Si una tarea los necesita, pide al usuario que los clone.
`ingo-poc` y `test-google-ads` se quitaron del catálogo el 2026-12-07: el usuario confirmó que ya no se usan.

| Repo | Categoría (supuesta) |
|---|---|
| zapp-admin-tool-back · zapp-admin-tool-front · zapp-admin-tool-host | Admin tool |
| zapp-messaging-gateway · zapp-email-pdf | Notificaciones / mensajería |
| zapp-assets-infra · infrastructure_reference_from_claude · sftp-servers-config | Infraestructura |
| monitoring-configuration | Observabilidad |
| zapp-ai-web | IA |
| usefull-commands | Utilidades |
