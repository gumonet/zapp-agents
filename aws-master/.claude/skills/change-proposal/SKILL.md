---
name: change-proposal
description: Prepara, presenta y (tras aprobación explícita) ejecuta y registra un cambio en cuentas AWS de Zapp (IAM, Identity Center, Organizations/SCPs, redes, servicios de seguridad, rotar/borrar llaves, borrar recursos). Úsalo siempre que una tarea implique cambiar estado en AWS.
---

# change-proposal

1. Copia `proposals/TEMPLATE.md` a `proposals/AAAA-MM-DD-<tema>.md` con el siguiente `AWS-CHG-NNN` (revisa los existentes).
2. Recolecta el estado actual en **solo lectura** (`--profile` y `--region` explícitos) y anótalo en "Contexto".
   Confirma la cuenta con `aws sts get-caller-identity --profile <perfil>`.
3. Si el recurso vive en IaC (`~/Projects/zapapp/<repo>`), propón el diff ahí (rama + PR en inglés). Si es CLI,
   comandos exactos, uno por paso. Para Organizations/SCPs usa primero una OU o cuenta sandbox.
4. Completa blast radius, verificación y **rollback** (sin rollback no hay propuesta).
5. Presenta un resumen corto y **espera aprobación explícita de esta propuesta**. No ejecutes nada antes.
   El hook pedirá confirmación de cada comando: es esperado.
6. Tras ejecutar: corre la verificación, llena "Resultado", estado `ejecutada`, cierra el `AWS-NNN` relacionado
   (estado `resuelto (verificado AAAA-MM-DD)`).
7. **Registra el cambio en el brain** (obligatorio): fila en `30-arquitectura/aws-cambios.md`, línea en `log.md`,
   y actualiza la nota afectada (`cuentas-aws`, `aws-postura-seguridad`, `hallazgos-seguridad`). Si es una decisión de
   gobierno/arquitectura, crea ADR en `50-decisiones/`. Usa `brain-sync`.
