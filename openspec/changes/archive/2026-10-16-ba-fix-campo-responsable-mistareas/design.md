## Context

`GET_ASIGNACION_DESARROLLADORES` (SP y webservice, mismo nombre) ya calcula `COD_DESARROLLADOR_RESP`
correctamente (`A.COD_DESARROLLADOR_RESP`, con `LEFT JOIN DESARROLLADORES DR` para resolver el
nombre) y ya filtra por él (`:IN_COD_DESARROLLADOR_RESP IS NULL OR A.COD_DESARROLLADOR_RESP = ...`).
El único problema de ese SP es el nombre del campo de salida (`NOMBRE_PESPONDABLE`, con typo). El
problema del lado cliente es que `170421183-FORM_SCRIPTS.js` (función `pintarDetalleTarea`) ignora
ese campo y muestra `DESARROLLADOR_ACTUAL` en su lugar -- ver proposal.md (Why) y la memoria de
contexto ya confirmada en vivo (tarea #6043).

El mismo SP/webservice es consumido por tres formularios (`JKMT_DONDE_SE_USA`, ver proposal.md -
Impact): `abm/misTareas` (alcance principal), `abm/control_horarios_desarrolladores` (lee
`NOMBRE_PESPONDABLE` directo) y `abm/detalleTicketInterno` (no lee ese campo).

## Goals / Non-Goals

**Goals:**
- Un único nombre de campo, consistente con `DESARROLLADOR_CREA`/`DESARROLLADOR_ACTUAL`/
  `DESARROLLADOR_MOD`, para el nombre del responsable.
- Ningún consumidor existente del SP queda roto tras el rename.
- El detalle/modal de `misTareas` muestra el responsable real (`COD_DESARROLLADOR_RESP`), no el
  desarrollador actual.

**Non-Goals:**
- No se toca la lógica de cálculo de `COD_DESARROLLADOR_RESP` ni el filtrado server-side (ya
  correctos).
- No se cambia cómo se determina el desarrollador actual del Kanban.
- No se reabre `ba-unificar-desarrollador-responsable-tareas`.

## Decisions

- **Nuevo nombre de campo: `DESARROLLADOR_RESP`** (no `NOMBRE_RESPONSABLE`). Sigue exactamente el
  patrón ya usado por los otros tres campos de nombre del mismo SP (`DESARROLLADOR_<ROL>`), en vez de
  introducir un formato nuevo (`NOMBRE_*`) que rompería la consistencia entre los cuatro campos
  hermanos (`DESARROLLADOR_CREA`/`DESARROLLADOR_ACTUAL`/`DESARROLLADOR_MOD`/`DESARROLLADOR_RESP`).
  Confirmado contra `convenciones-jkmate:firebird-conventions`: 18 caracteres, dentro del límite de
  31, sin colisión con palabra reservada.
- **Un solo `CREATE OR ALTER PROCEDURE`** para `GET_ASIGNACION_DESARROLLADORES`: se renombra la
  columna `NOMBRE_PESPONDABLE` a `DESARROLLADOR_RESP` en `RETURNS`, en el `SELECT` del cursor interno
  (`DR.NOMBRE AS DESARROLLADOR_RESP`) y en la lista `INTO`. Sin cambios de lógica de negocio (mismo
  join `DR`, mismo filtro `IN_COD_DESARROLLADOR_RESP`).
- **Actualizar los dos consumidores que leen campos de este SP en el mismo change**: `misTareas`
  (`pintarDetalleTarea` y la precarga del modal) y `control_horarios_desarrolladores`
  (`ItemEditar.NOMBRE_PESPONDABLE` -> `ItemEditar.DESARROLLADOR_RESP`), para que el rename no deje
  ningún consumidor roto. `detalleTicketInterno` no requiere cambios (no lee ese campo).

## Risks / Trade-offs

- [Romper `abm/control_horarios_desarrolladores` si se actualiza el SP sin actualizar ese
  formulario] → Mitigación: tasks.md incluye explícitamente el ajuste de
  `1600113926-FORM_SCRIPTS.js:597` en el mismo change, antes de dar la tarea por terminada.
- [El script de BD queda en `db-scripts/misTareas/pendientes/` sin ejecutarse hasta confirmación
  del desarrollador, dejando el fix de frontend sin poder probarse end-to-end hasta que se aplique]
  → Mitigación: no es un riesgo nuevo de este change, es la regla dura ya vigente del repo
  (`CLAUDE.md` - Seguridad de datos); se documenta en tasks.md el orden esperado (aplicar el script
  primero, recién después verificar en vivo).

## Migration Plan

1. Escribir el script `CREATE OR ALTER PROCEDURE GET_ASIGNACION_DESARROLLADORES` con el campo
   renombrado en `db-scripts/misTareas/pendientes/`.
2. Mostrar el script al desarrollador y esperar confirmación explícita antes de ejecutarlo.
3. Una vez aplicado (y movido a `aplicados/` con prefijo de fecha), actualizar en el mismo lote los
   webservices/eventos de `misTareas` y `control_horarios_desarrolladores` que leen el campo viejo,
   y compilar ambos formularios (`compilar_y_previsualizar`).
- **Rollback**: `CREATE OR ALTER` es idempotente -- un segundo script que vuelva a nombrar la columna
  `NOMBRE_PESPONDABLE` revierte el cambio de BD; revertir el commit de los dos formularios revierte
  el frontend.
