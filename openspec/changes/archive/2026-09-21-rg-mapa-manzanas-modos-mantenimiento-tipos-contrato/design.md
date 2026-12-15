## Context

Ver proposal.md - Why. Datos verificados contra la base `futuro_nuevo` (la conectada por el MCP
`jk3-DESARROLLO`) el 2026-09-21 — el análisis original de la tarea D-6065 tenía números
desactualizados/incorrectos (ver Decisiones más abajo); este documento usa los valores reales.

`PROC_DATOS_MAPA_PARC_X_MAN2` hoy ya calcula, por parcela:
- `COD_ESTADO_MANT`: `-1` por defecto; si hay una `PROPUESTA` activa, el máximo
  `COD_ESTADO_DEUDA` (de `CONFIG_CUOTAS_PERIODICAS` join `ESTADOS_DEUDAS` con `ACTIVA = 1`) para
  esa propuesta, o `-1` si no encuentra ninguno.
- `COD_ESTADO_TIPO_CONT`, `COLOR_TIPO_CONT` (raw `TIPOS_CONTRATOS.COLOR`), `TIPO_CONTRATO` (raw
  `TIPOS_CONTRATOS.NOMBRE`): del primer contrato activo (`FECHA_BAJA IS NULL`) asociado a la
  parcela vía `CONTRATOS_PARCELAS`/`CONTRATOS`.

`ESTADOS_DEUDAS` no tiene hoy ninguna fila `COD_ESTADO_DEUDA = -1`. De sus filas con
`ACTIVA = 1`, 13 tienen `COLOR` (un `TColor` de Delphi, entero BGR) cargado; el resto lo tiene
`NULL`. `TIPOS_CONTRATOS` tiene 44 filas y ninguna tiene `COLOR` cargado.

## Goals / Non-Goals

**Goals:**
- Agregar `ESTADO_MANT`, `COLOR_MANT_WEB` y `COLOR_TIPO_CONT_WEB` a `PROC_DATOS_MAPA_PARC_X_MAN2`
  sin tocar ninguna salida existente.
- Dejar `ESTADOS_DEUDAS`/`TIPOS_CONTRATOS` con un campo `COLOR_WEB` resoluble por join simple,
  igual patrón que `ESTADOS_PARCELA.COLOR_WEB`.
- Repintado 100% cliente: una sola respuesta de `datosMapaPacXMan` por manzana, cacheada, y los
  tres modos se derivan de ella sin red adicional.

**Non-Goals:**
- No se resuelve la carga de colores de `TIPOS_CONTRATOS` en este change (queda gris hasta el
  follow-up de ABM, ver proposal.md - Fuera de alcance).
- No se toca la lógica de cálculo de `COD_ESTADO_MANT`/`COD_ESTADO_TIPO_CONT` — ya es correcta,
  solo se le agregan salidas derivadas (nombre + color web).

## Decisions

**Corrección de los datos base respecto al análisis de la tarea D-6065.** La tarea asumía que
`ESTADOS_DEUDAS` ya tenía la fila `-1`/`SIN MANT`, que había 14 colores migrables y un estado
`CANCELADO` con color corrupto, y que `TIPOS_CONTRATOS` tenía 83 filas con una color corrupto. Se
verificó contra la base real (`futuro_nuevo`) y ninguno de esos datos coincide (ver Context). Se
usan los valores reales en todo este documento; el desarrollador (Roberto) confirmó por chat
seguir con la base real y con el plan de abajo antes de escribir los scripts.

**Crear la fila `COD_ESTADO_DEUDA = -1` en `ESTADOS_DEUDAS`.** Alternativas: (a) resolver "SIN
MANT" en el cliente sin fila nueva, igual que "SIN CONTRATO"; (b) crear la fila. Se eligió (b)
porque el procedure ya emite `-1` como código real de "sin mantenimiento" (no es un sentinel de
UI, es parte del contrato de datos), así que conviene que tenga una fila real con nombre y color
igual que cualquier otro estado — evita hardcodear el label/color en el JS y lo deja consistente
si mañana se agrega un ABM de estados de deuda.

**Backfill de colores: convertir `TColor` (BGR) a hex web, sin editorializar valores en 0.** Los
13 estados activos con `COLOR` cargado se convierten con `R = COLOR & 0xFF`,
`G = (COLOR >> 8) & 0xFF`, `B = (COLOR >> 16) & 0xFF` → `#RRGGBB`. Seis de esos trece tienen
`COLOR = 0` (negro). Se migran igual como `#000000` en vez de tratarlos como "sin color": es el
valor que Delphi efectivamente renderiza hoy, y cambiarlo unilateralmente sería una decisión de
UX fuera del alcance de esta tarea (ver Risks). Tabla completa:

| COD_ESTADO_DEUDA | ESTADO | COLOR (TColor) | COLOR_WEB |
|---|---|---|---|
| 1 | NORMAL | 2867755 | `#2BC22B` |
| 5 | BON | 8421504 | `#808080` |
| 24 | C | 0 | `#000000` |
| 28 | MORA 1 | 32768 | `#008000` |
| 29 | MORA 2 | 0 | `#000000` |
| 30 | MORA 3 | 0 | `#000000` |
| 31 | CER | 0 | `#000000` |
| 32 | INCOBRABLES | 0 | `#000000` |
| 33 | CARTERA FIJA | 8388608 | `#000080` |
| 34 | CER-CARTERA FIJA | 8388608 | `#000080` |
| 77 | BAJA PASA DE LOS JAZMINES A PARQUE FUTURO | 8421504 | `#808080` |
| 78 | BONI PARQUE FUTURO | 32768 | `#008000` |
| 100 | CIR | 16711935 | `#FF00FF` |
| -1 (nueva) | SIN MANT | — | `#c7c2c2` |

El resto de las filas de `ESTADOS_DEUDAS` (activas sin `COLOR`, o inactivas) queda con
`COLOR_WEB = NULL` → se pintan gris por defecto en el cliente (ver spec: "Color faltante...").

**`TIPOS_CONTRATOS.COLOR_WEB` sin backfill.** Ninguna de las 44 filas tiene `COLOR` cargado hoy,
así que no hay nada que convertir — se agrega la columna vacía (`NULL` en todas las filas) y el
modo Tipos Contratos pinta gris hasta que se cargue manualmente o exista el ABM de colorpicker.

**`ESTADO_MANT`/`COLOR_MANT_WEB` se resuelven con un join adicional a `ESTADOS_DEUDAS` por
`COD_ESTADO_MANT`**, análogo al join que ya existe para `ESTADOS_PARCELA` por `COD_ESTADO`.
`COLOR_TIPO_CONT_WEB` se agrega al mismo `SELECT ... INTO` que ya resuelve `COD_ESTADO_TIPO_CONT`/
`COLOR_TIPO_CONT`/`TIPO_CONTRATO`, sumando `T.COLOR_WEB`.

**Cacheo y repintado 100% cliente.** `FORM_SCRIPTS.js` guarda la última respuesta de
`datosMapaPacXMan` en una variable de módulo (por manzana dibujada). `cambiarModo()` no vuelve a
llamar al webservice: recorre el dataset cacheado, llama `colorDeParcela(parcela, modo)` /
`etiquetaDeParcela(parcela, modo)` por parcela y actualiza solo el `fill`/`title` de cada `<path>`
del SVG ya existente (no se reconstruye el árbol SVG), preservando el estado de Panzoom.

## Risks / Trade-offs

- [Migrar `COLOR = 0` como negro literal puede no ser el color "real" pensado para esos 6 estados
  en su momento — puede ser simplemente un color nunca asignado en Delphi] → Mitigación: se
  documenta en este design y en el script SQL con un comentario; si el desarrollador prefiere
  tratarlos como NULL (gris) en vez de negro, es un cambio de una sola línea en el UPDATE antes de
  aplicarlo — no bloquea el resto del change.
- [Alterar `PROC_DATOS_MAPA_PARC_X_MAN2`, con 179 manzanas y hasta 2406 parcelas por manzana,
  agrega dos joins más por fila] → Mitigación: ambos joins son por PK (`ESTADOS_DEUDAS.COD_ESTADO_DEUDA`,
  ya indexado como PK) y el segundo ya existe parcialmente (la subconsulta a `TIPOS_CONTRATOS` ya
  corre hoy); impacto de performance esperado despreciable.
- [Insertar la fila `-1` en `ESTADOS_DEUDAS` es la primera vez que esa tabla tiene un código
  negativo] → Mitigación: `COD_ESTADO_DEUDA` es `INTEGER`, no hay constraint que lo impida;
  `JKMT_DONDE_SE_USA` mostró un único consumidor del procedure modificado, así que el riesgo de
  romper otra pantalla que asuma "todo código > 0" es bajo, pero el script queda en `pendientes/`
  para que el desarrollador lo revise antes de aplicar.

## Migration Plan

Orden obligatorio de los scripts en `db-scripts/mapa_manzanas/pendientes/` (ninguno se ejecuta sin
confirmación explícita del desarrollador):

1. `01-alter-estados-deudas-tipos-contratos-color-web.sql`: `ALTER TABLE ESTADOS_DEUDAS ADD
   COLOR_WEB VARCHAR(20)` y `ALTER TABLE TIPOS_CONTRATOS ADD COLOR_WEB VARCHAR(20)` (mismo tipo que
   `ESTADOS_PARCELA.COLOR_WEB`, confirmado por consulta a `RDB$RELATION_FIELDS`).
2. `02-insert-estado-mant-sin-mant.sql`: `INSERT INTO ESTADOS_DEUDAS (COD_ESTADO_DEUDA, ESTADO,
   COLOR_WEB, ACTIVA, ...)` con `-1`/`'SIN MANT'`/`'#c7c2c2'`/`1` (completar el resto de columnas
   NOT NULL de la tabla real al momento de escribir el script).
3. `03-update-estados-deudas-color-web.sql`: 13 `UPDATE ESTADOS_DEUDAS SET COLOR_WEB = '#...'
   WHERE COD_ESTADO_DEUDA = ...` con los valores de la tabla de arriba.
4. `04-alter-proc-datos-mapa-parc-x-man2.sql`: `ALTER PROCEDURE PROC_DATOS_MAPA_PARC_X_MAN2`
   agregando las salidas `ESTADO_MANT`, `COLOR_MANT_WEB`, `COLOR_TIPO_CONT_WEB` y los joins
   correspondientes, preservando el resto del cuerpo actual sin cambios.

Sin rollback automatizado: si hace falta revertir, son `ALTER TABLE ... DROP COLUMN`, `DELETE` de
la fila `-1` y un `ALTER PROCEDURE` que restaure el cuerpo anterior (versionado en este mismo
change vía git).

## Open Questions

- Si en el futuro se agrega el ABM de colorpicker para `ESTADOS_DEUDAS`/`TIPOS_CONTRATOS` (follow-up
  ya anotado como fuera de alcance), ¿debería impedir editar `COLOR_WEB` de la fila `-1`/`SIN MANT`
  para que no se rompa la semántica de sentinel? No cambia nada de este change — queda para cuando
  se planifique ese follow-up.
