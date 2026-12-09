# aws-master

Agente de Claude Code para administrar las cuentas AWS de Zapp, recomendar seguridad y registrar estructura,
gaps y cambios en el brain de Obsidian.

## Uso
```bash
cd ~/Projects/zapapp/Agents/aws-master && claude
```
Si el SSO expiró: `! aws sso login --sso-session zapp`.

Pídele, por ejemplo:
- "Inventaría las cuentas" → skill `account-discovery`
- "Revisa la seguridad de los sandboxes" → skill `security-audit`
- "Prepara el cambio para activar GuardDuty en Bancoppel" → skill `change-proposal`
- "Actualiza el brain" → skill `brain-sync`

## Seguridad
- Hook `.claude/hooks/aws-guard.py`: bloquea lectura de credenciales/secretos y pide confirmación para cualquier
  llamada AWS que no sea de lectura y para editar el propio hook, settings o scripts.
- Producción (`zapp`): nada se barre ni se cambia sin pedirlo explícitamente.

## Estructura
`context/` inventario y baseline · `findings/` hallazgos AWS-NNN · `proposals/` cambios AWS-CHG-NNN ·
`snapshots/` salidas de scripts · `memory/` memoria del agente · `scripts/` scripts de solo lectura.
