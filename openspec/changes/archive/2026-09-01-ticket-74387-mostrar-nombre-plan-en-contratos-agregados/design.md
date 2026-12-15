## Context

`PROC_GET_CONTRATOS_AGREGADOS` es un `UNION` de 4 ramas (agregado nuevo autorizado/pendiente, plan
adicional autorizado/pendiente). Las 4 ramas ya hacen `INNER JOIN PLAN_SERVICIOS_SOCIALES PS` (rama
1/2 sobre `CC.COD_PLAN_SERVICIO`, rama 3/4 sobre `CSA.COD_PLAN_SERVICIO_SOCIAL`/`T.COD_PLAN_SERVICIO_SOCIAL`)
para poder filtrar, pero `PS.DESCRIPCION` no se selecciona en ninguna. Ver proposal.md - Why.

El `RETURNS` ya tiene un campo llamado `DESCRIPCION` (segunda columna, `c.DESCRIPCION` — la
descripción del propio contrato, no del plan), así que el campo nuevo no puede llamarse igual sin
generar confusión/colisión de nombre.

## Goals / Non-Goals

**Goals:**
- Exponer el nombre del plan/producto adicional (`PS.DESCRIPCION`) como columna nueva, solo para
  las filas `TIPO_AGREGADO='Plan adicional'` (ramas 3/4).
- Mostrar esa columna en `GRILLA_AGREGADOS`.

**Non-Goals:**
- No se agrega el nombre de plan a las ramas de "Agregado nuevo" (decisión explícita — ver
  proposal.md; el ticket pide específicamente el caso de plan adicional).
- No se toca `reporteContratosAgregados` (ya excluido en el change anterior).
- No se agrega ningún join nuevo — `PS` ya está disponible en las 4 ramas.

## Decisions

- **Nombre del campo**: `NOMBRE_PLAN VARCHAR(80)`, agregado al final del `RETURNS` (mismo patrón
  que `TIPO_AGREGADO` y las 5 columnas de negocio del change anterior). `VARCHAR(80)` iguala la
  longitud real de `PLAN_SERVICIOS_SOCIALES.DESCRIPCION` (confirmado vía metadata `RDB$FIELDS`).
  Se descarta `DESCRIPCION_PLAN` u otro nombre que empiece igual que la columna `DESCRIPCION`
  existente (la del contrato) para evitar confusión al leer el `SELECT`/`INTO` de cada rama.
- **Ramas 1/2 (Agregado nuevo)**: `CAST(NULL AS VARCHAR(80))` — mismo patrón ya usado para el
  literal de `TIPO_AGREGADO`, evita mismatch de tipos en el `UNION`.
- **Ramas 3/4 (Plan adicional)**: `PS.DESCRIPCION` directo — `PS` ya está en el `FROM`/`INNER JOIN`
  de ambas ramas.
- **Grilla**: nueva columna en `GRILLA_AGREGADOS` vía `agregar_columna_grilla`, posicionada junto a
  `TIPO_AGREGADO` (mismo criterio de ubicación que esa columna).

## Risks / Trade-offs

- [Ambigüedad de nombre similar a `DESCRIPCION`] → mitigado eligiendo `NOMBRE_PLAN`, sin prefijo
  compartido con la columna existente.
- [Cambiar el procedure compartido con `100841137-modificarcontratos`] → mismo riesgo ya aceptado
  en los changes anteriores sobre este procedure; el nuevo campo se agrega al final del `RETURNS`,
  no reordena ni renombra columnas existentes, así que no rompe consumidores actuales.
