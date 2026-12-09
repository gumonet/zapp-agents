# zapp-master

Agente aliado DevOps para Zapp. Ábrelo con:

```bash
cd ~/Projects/zapapp/Agents/zapp-master && claude
```

## Ejemplos de uso
- "Revisa el estado de los servicios ECS en prod" → lectura en vivo + resumen.
- "Hubo errores en el payment link desde las 10am" → `incident-triage` + Grafana.
- "Necesito rotar X / escalar Y" → `change-proposal` (propuesta en `proposals/`; se ejecuta solo con tu OK).
- "Documenta el repo zapp-core-payin" → `repo-onboard` (nota en el brain + fila en `context/projects.md`).
- "Actualiza el brain con lo que hicimos" → `brain-sync`.

## Seguridad
El hook `.claude/hooks/devops-guard.py` bloquea lecturas de llaves y secretos y pide confirmación para cualquier cambio.
Prueba rápida:

```bash
echo '{"tool_name":"Bash","tool_input":{"command":"aws ecs update-service"}}' | python3 .claude/hooks/devops-guard.py
```
