---
name: repo-onboard
description: Documenta un repo de ~/Projects/zapapp en el brain (qué hace, stack, cómo se despliega, de qué depende, dónde corre, dueños). Úsalo cuando el usuario pida "documenta / entiende / mapea el repo X" o cuando se trabaje a fondo en un repo aún no documentado.
---

# repo-onboard

Un repo por vez. No leas archivos de secretos (`.env`, llaves, carpeta `keys/`).

1. Lee: README, manifiesto (package.json / pyproject / go.mod / requirements), Dockerfile, IaC (cdk.json, `lib/`, serverless.yml, template.yaml),
   pipelines (`.github/workflows`, buildspec), `git -C <repo> log -5 --oneline` y remoto.
2. Llena `brain/templates/servicio.md` en `brain/30-arquitectura/servicios/<repo>.md`:
   propósito, stack, entrypoints/APIs, dependencias (DBs, colas, otros servicios, terceros), despliegue (CI/CD, destino, cuenta, región),
   configuración (nombres de variables y secretos, **nunca valores**), observabilidad, dueños, riesgos.
3. Marca como "(según código)" lo no verificado en AWS.
4. Actualiza `brain/30-arquitectura/catalogo-servicios.md` (una fila) y la columna `Doc` de `context/projects.md`.
5. Si notas problemas (dependencias viejas, sin healthcheck, secretos en código, sin IaC), regístralos como `OPS-NNN`.
6. Línea en `brain/log.md`.
