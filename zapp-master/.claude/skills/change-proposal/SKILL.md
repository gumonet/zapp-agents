---
name: change-proposal
description: Prepara una propuesta de cambio de infraestructura u operación (escalar, rotar, desplegar, modificar IAM/red, borrar recursos, cambiar CI/CD) para aprobación del usuario antes de ejecutar nada. Úsalo siempre que una tarea implique cambiar estado en AWS, repos, pipelines o servicios de Zapp.
---

# change-proposal

1. Copia `proposals/TEMPLATE.md` a `proposals/AAAA-MM-DD-<tema>.md` con el siguiente ID `CHG-NNN` (revisa los existentes).
2. Recolecta el estado actual **en solo lectura** (con `--profile` y `--region` explícitos) y anótalo en "Contexto".
3. Prefiere un cambio IaC: identifica repo en `~/Projects/zapapp/<repo>` + archivo y muestra el diff propuesto. Si es CLI, comandos exactos.
4. Completa alcance, verificación y rollback. Sé concreto: sin rollback no hay propuesta.
5. Presenta un resumen corto al usuario y **espera aprobación explícita** de *esta* propuesta. No ejecutes nada antes.
6. Tras ejecutar: corre la verificación, actualiza `estado` y "Resultado", cierra el `OPS-NNN` relacionado si aplica,
   y si el cambio es significativo registra la decisión en el brain (`50-decisiones/`) con `brain-sync`.
