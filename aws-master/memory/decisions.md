# Decisiones operativas del agente

| Fecha | Decisión | Motivo |
|---|---|---|
| 2026-12-07 | IDs propios: hallazgos `AWS-NNN`, propuestas `AWS-CHG-NNN` | No chocar con `OPS-NNN`/`CHG-NNN` de zapp-master |
| 2026-12-07 | aws-master = cuentas AWS + seguridad; zapp-master sigue como brain-keeper y DevOps de aplicaciones | Evitar solapamiento |
| 2026-12-07 | Hallazgos de severidad ≥ media se reflejan como `SEC-NNN` en el brain | Registro único de seguridad para humanos y agentes |
| 2026-12-07 | Cambios ejecutados se registran en `brain/30-arquitectura/aws-cambios.md` | Pedido del usuario: registrar los cambios en el brain |
