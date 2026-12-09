---
name: brain-sync
description: Actualiza el brain de Obsidian de Zapp con el resultado del trabajo de la sesión (servicios, runbooks, incidentes, decisiones, proyectos, reuniones). Úsalo cuando el usuario diga "actualiza el brain", "guarda esto en el brain", "procesa el inbox", o al cerrar un trabajo relevante.
---

# brain-sync

Brain: `/Users/gumonet/Documents/ObsidianVaults/Work/Zapp/brain/`

1. Lee `brain/CLAUDE.md` (reglas) y la matriz "Qué actualizar cuando cambia algo" de `brain/README.md`.
2. Haz la lista de hechos nuevos de la sesión. Descarta lo efímero y **cualquier secreto o dato personal de clientes**.
3. Por cada hecho: busca la nota existente (`grep -ril "<tema>" brain/`). Si existe, **edítala** (Edit, no Write) y actualiza `actualizado:`.
   Si no existe, créala con la plantilla de `brain/templates/` en la carpeta que indica la matriz y enlázala desde `index.md`.
4. Propaga según la matriz; si cambia algo que resume `00-contexto/*.md`, actualiza ese resumen (mantenlo corto).
5. Agrega una línea por cambio al final de `brain/log.md`: `- AAAA-MM-DD · zapp-master · <acción> · [[nota]]`.
6. "Procesar inbox": mueve cada nota de `01-inbox/` a su carpeta, completa frontmatter, enlaza y registra en el log.
7. Reporta al usuario la lista de notas tocadas.
