---
name: brain-sync
description: Registra en el brain de Obsidian de Zapp la estructura de cuentas AWS, los gaps/hallazgos de seguridad y los cambios ejecutados por aws-master. Úsalo al cerrar un discovery, una auditoría o un cambio, o cuando el usuario diga "actualiza el brain" / "registra esto".
---

# brain-sync (aws-master)

Brain: `/Users/gumonet/Documents/ObsidianVaults/Work/Zapp/brain/`. Protocolo obligatorio: `brain/protocolo-agentes.md`.

1. **Reclama** en `tareas.md` (agregar fila al final, agente `aws-master`, notas que tocarás). Respeta tareas `en curso` ajenas.
2. **Lista hechos durables** de la sesión. Descarta lo efímero, salidas crudas, y **cualquier secreto o dato de clientes**.
   Sí se permiten account IDs, ARNs, nombres de recursos y de usuarios/roles IAM.
3. **Destino** (edita con Edit, no reescribas; relee antes; actualiza `actualizado:` y `agente:`):

| Hecho | Nota |
|---|---|
| Organization, OUs, cuentas, perfiles, acceso, regiones | `30-arquitectura/cuentas-aws.md` |
| Entorno de cada cuenta | `30-arquitectura/entornos.md` (solo agregar/llenar filas) |
| Matriz de controles / gaps por cuenta | `35-seguridad/aws-postura-seguridad.md` |
| Hallazgo de seguridad (sev. ≥ media) | fila `SEC-NNN` al final de `35-seguridad/hallazgos-seguridad.md`, con "(AWS-NNN)" |
| Cambio ejecutado | fila al final de `30-arquitectura/aws-cambios.md` |
| Decisión de gobierno (p. ej. mover cuenta a la Org) | `50-decisiones/AAAA-MM-tema.md` (plantilla `decision`) |
| Procedimiento repetible | `40-procesos/runbooks/<tema>.md` + enlace en `runbooks` |
| Resumen que cambia `00-contexto/tecnico.md` | solo **agregar** línea/enlace (lo reordena zapp-master) |

4. Nota nueva → plantilla de `templates/`, enlazada desde `index.md` (agregar al final de la línea de su área) o su índice.
5. **Log:** una línea por cambio al final de `log.md`: `- AAAA-MM-DD · aws-master · <acción> · [[nota]]`.
6. Marca la tarea `hecha` en `tareas.md` y reporta las notas tocadas.
