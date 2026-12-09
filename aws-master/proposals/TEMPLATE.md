---
id: AWS-CHG-NNN
titulo:
estado: borrador | pendiente-aprobacion | aprobada | ejecutada | revertida | descartada
fecha: AAAA-MM-DD
cuenta: <account id> (<perfil>)
region:
entorno: management | prod | qa | sandbox
riesgo: bajo | medio | alto
relacionado: AWS-NNN / SEC-NNN / ticket
---
# AWS-CHG-NNN — <título>

## Contexto y motivo
<!-- hallazgo que resuelve; estado actual verificado en solo lectura (comandos + resultado resumido) -->

## Cambio propuesto
<!-- IaC: repo + archivo + diff. CLI: comandos exactos con --profile y --region, en orden -->

```bash
aws sts get-caller-identity --profile <perfil>   # confirmar cuenta
```

## Alcance (blast radius)
- Recursos/cuentas afectados:
- Impacto en usuarios, CI/CD o servicios:
- Ventana sugerida:

## Verificación
<!-- comandos de solo lectura / re-correr security-baseline.sh -->

## Rollback
<!-- pasos exactos y tiempo estimado -->

## Aprobación y resultado
- [ ] Aprobado por el usuario (fecha):
- Resultado:
- Registrado en brain (`aws-cambios`, `log`):
