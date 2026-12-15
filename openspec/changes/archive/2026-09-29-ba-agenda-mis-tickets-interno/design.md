## Context

Ver `proposal.md` (Why / What Changes) para la motivación. Este documento cubre solo las
decisiones técnicas de cómo implementarlo en `abm/misTicketsInterno`
(`JK3-ADA/Forms/170421179-misTicketsInterno`) y en `PROC_GET_TICKETS_ADMIN_PORTAL`.

Estado actual relevante (releído del código, no repetido en detalle en tasks.md):
- El select "Ordenar por" (`CONTROL_FORM_1704278`) no usa `DATASET`: sus `<option>` se generan por
  JS en `eventos/170421179-FORM_SCRIPTS.js` (línea ~120), y su valor se lee en `cargarTickets()`
  (línea ~153) para armar `P_ORDEN_DESC` (hoy binario: `'1'` → 1, cualquier otro valor → 0).
- El concepto "agenda de un ticket" ya existe en el sistema como la tabla `EVENTOS` filtrada por
  `COD_RECLAMO` (mismo patrón que usa el procedure existente `PROC_GET_AGENDAS_TICKET_ADMIN`,
  releído completo: columnas relevantes `EVENTO` (título), `FECHA_EVENTO` (timestamp)). No hay
  tabla `AGENDA_*` involucrada — esas son de agenda de usuario/CRM, otro dominio.
- `EVENTOS` **no tiene índice por `COD_RECLAMO`** (`get_indices` sobre `EVENTOS` solo devuelve
  `PK_EVENTOS` por `COD_EVENTO`, `IDX_EVENTOS_FECHACREO` por `FECHA` e `IDX_EVENTOS_FECHAEV` por
  `FECHA_EVENTO`). Relevante para la decisión de rendimiento más abajo.

## Goals / Non-Goals

**Goals:**
- Resolver orden/filtro/columna de agenda 100% server-side en `PROC_GET_TICKETS_ADMIN_PORTAL`, sin
  romper compatibilidad con los 5 consumidores existentes de ese procedure (ver `proposal.md` -
  Impact).
- Mantener el criterio de "última agenda" simple y consistente entre las 3 features (orden, columna,
  filtro): la fila de `EVENTOS` con mayor `FECHA_EVENTO` para ese `COD_RECLAMO`, sin distinguir
  pasado/futuro ni `REALIZADO`.

**Non-Goals:**
- No se resuelve rendimiento a gran escala de `EVENTOS` más allá de agregar el índice puntual que
  este change necesita (no es una revisión general de performance de la tabla).
- No se toca `PROC_GET_AGENDAS_TICKET_ADMIN` ni la lógica de creación/edición de agendas.

## Decisions

### 1. Criterio de "última agenda" = mayor `FECHA_EVENTO`, sin distinguir pasado/futuro
El pedido no aclara si "última agenda" significa "la más próxima a futuro" o simplemente "la de
`FECHA_EVENTO` más alta" (pueden diferir si hay eventos ya pasados no realizados). Se asume la
segunda interpretación — más simple, consistente con el mismo patrón ya usado por
`PROC_GET_AGENDAS_TICKET_ADMIN` (que tampoco filtra por fecha actual) — y sin diferenciar por
`REALIZADO`. Si en la revisión de la tarea el desarrollador confirma que debía ser "la próxima
agenda futura", es un cambio acotado a la subquery (agregar `WHERE FECHA_EVENTO >= CURRENT_TIMESTAMP`
antes del `ORDER BY ... DESC`), sin impacto en el resto del diseño.

### 2. Extender el ORDER BY con subconsultas correlacionadas, sin crear un procedure nuevo
Se agregan las columnas `AGENDA_EVENTO`/`AGENDA_FECHA` al `SELECT` de `PROC_GET_TICKETS_ADMIN_PORTAL`
mediante subconsultas correlacionadas `FIRST 1 ... FROM EVENTOS ... WHERE EVENTOS.COD_RECLAMO =
R.COD_RECLAMO ORDER BY FECHA_EVENTO DESC` — mismo patrón que ya usa `PROC_GET_AGENDAS_TICKET_ADMIN`
para traer el último `MENSAJES_CLIENTES` de un evento. Alternativa descartada: crear un procedure
nuevo que devuelva solo la última agenda por ticket y hacer `JOIN` — más complejo sin beneficio real,
ya que el listado es un único `SELECT FIRST(:P_CANTIDAD)` con paginación simple, no una vista
materializada reutilizable.

### 3. Nuevo parámetro `P_ORDEN_POR_AGENDA` en vez de redefinir `P_ORDEN_DESC`
Se agrega `P_ORDEN_POR_AGENDA SMALLINT` (0/1, default 0) como parámetro nuevo, y se mantiene
`P_ORDEN_DESC` con su semántica actual (1=desc/0=asc) para controlar la dirección del orden elegido.
El `ORDER BY` pasa a ser:

```sql
ORDER BY
  CASE WHEN COALESCE(:P_ORDEN_POR_AGENDA, 0) = 1 THEN NULL ELSE
    CASE WHEN COALESCE(:P_ORDEN_DESC, 1) = 1 THEN D.FECHA_ORDEN END END DESC,
  CASE WHEN COALESCE(:P_ORDEN_POR_AGENDA, 0) = 1 THEN NULL ELSE
    CASE WHEN COALESCE(:P_ORDEN_DESC, 1) = 0 THEN D.FECHA_ORDEN END END ASC,
  CASE WHEN COALESCE(:P_ORDEN_POR_AGENDA, 0) = 1 AND COALESCE(:P_ORDEN_DESC, 1) = 1
    THEN (subquery AGENDA_FECHA) END DESC NULLS LAST,
  CASE WHEN COALESCE(:P_ORDEN_POR_AGENDA, 0) = 1 AND COALESCE(:P_ORDEN_DESC, 1) = 0
    THEN (subquery AGENDA_FECHA) END ASC NULLS LAST
```

(el detalle exacto de expresión se resuelve en la implementación; la forma final debe preservar
`NULLS LAST` en ambas direcciones de agenda, según la spec). Se prefiere esto a sobrecargar
`P_ORDEN_DESC` con más valores (ej. 0/1/2/3) porque los 5 consumidores existentes ya envían
`P_ORDEN_DESC` con semántica binaria — agregar un parámetro nuevo con default que preserva el
comportamiento actual es más seguro que reinterpretar un parámetro ya en uso (clasificado riesgo
ALTO igual en `proposal.md`, pero al menos no cambia el *dominio* de un parámetro ya consumido).

### 4. Nuevo parámetro `P_FECHA_AGENDA` (tipo `DATE`)
Filtro nuevo, `DATE` (sin hora, sigue la convención de `jk3-javascript-conventions` para fechas sin
hora) comparado contra `CAST(EVENTOS.FECHA_EVENTO AS DATE)` vía `EXISTS`:

```sql
AND (:P_FECHA_AGENDA IS NULL OR EXISTS (
  SELECT 1 FROM EVENTOS EA
  WHERE EA.COD_RECLAMO = R.COD_RECLAMO
    AND CAST(EA.FECHA_EVENTO AS DATE) = :P_FECHA_AGENDA
))
```

### 5. Nuevo índice `IDX_EVENTOS_COD_RECLAMO` sobre `EVENTOS (COD_RECLAMO, FECHA_EVENTO)`
Ninguna de las 3 subconsultas nuevas (última agenda para columna, para orden, y el `EXISTS` del
filtro) tiene índice de soporte por `COD_RECLAMO` hoy. Con hasta 1000 filas por página
(`P_CANTIDAD` default) cada una ejecutando 1-2 subconsultas contra `EVENTOS`, sin índice esto es un
full scan de `EVENTOS` por fila del listado. Se agrega el índice como script DDL pendiente (ver
`db-scripts/misTicketsInterno/pendientes/`), a aplicar junto con la modificación del procedure.

### 6. Nuevo control de filtro: mismo tipo de control que `filtro-fecha-desde`/`filtro-fecha-hasta`
El formulario ya tiene 2 controles de fecha (`filtro-fecha-desde`, `filtro-fecha-hasta`,
`COD_TIPO_CONTROL 18`). El filtro nuevo (`filtro-fecha-agenda`) usa el mismo `COD_TIPO_CONTROL 18`
por consistencia con los ya existentes en este formulario, en vez de introducir un tipo de control
distinto (`INPUT DATE2`, mencionado como convención vigente en otros formularios) que generaría
inconsistencia visual/funcional entre los 3 filtros de fecha de la misma pantalla.

### 7. Columna AGENDA: campo compuesto armado en JS, no columna 1:1 con el dataset
Igual que `ESTADO`/`PRIORIDAD`/`RESPONSABLE`/`CLIENTE` ya se arman como HTML embebido en
`cargarTickets()` (`eventos/170421179-FORM_SCRIPTS.js`), la columna `AGENDA` de la grilla usa un
campo `CAMPO: "AGENDA"` agregado con `agregar_columna_grilla`, y su contenido HTML (ícono + 2 líneas)
se arma en el mismo bucle `resultados.forEach(...)` a partir de `AGENDA_EVENTO`/`AGENDA_FECHA`. Si
`AGENDA_FECHA` es `NULL` (ticket sin agenda), `el.AGENDA = '<span class="text-primary">SIN
ASIGNAR</span>'` — mismo patrón que ya usan `PRIORIDAD`/`RESPONSABLE`/`CLIENTE`/`TIPO_SISTEMA`
(`FORM_SCRIPTS.js` líneas 186-189: `` `<span class="${valor ? "" : "text-primary"}">${valor || "SIN
ASIGNAR"}</span>` ``), en vez de dejar la celda vacía.

### 8. Mapeo de valores del select "Ordenar por" (compatibilidad con URL/estado existente)
El value del `<option>` sigue siendo un string simple leído de `$('#CONTROL_FORM_1704278').val()`,
mapeado a los 2 parámetros del punto 3:

| value | Label | P_ORDEN_DESC | P_ORDEN_POR_AGENDA |
|---|---|---|---|
| `"1"` | Fecha creación más reciente | 1 | 0 |
| `"2"` | Fecha creación más antigua | 0 | 0 |
| `"3"` | Agenda más reciente | 1 | 1 |
| `"4"` | Agenda más antigua | 0 | 1 |

Los values `"1"`/`"2"` mantienen exactamente el mapeo que ya tenían (`P_ORDEN_DESC` 1/0), así que un
link con `?orden=1` o `?orden=2` guardado antes de este change sigue funcionando igual.

## Risks / Trade-offs

- **[Riesgo] Subconsultas correlacionadas por fila sin índice hoy** → Mitigación: índice nuevo
  `IDX_EVENTOS_COD_RECLAMO` (decisión 5), como script pendiente de confirmación.
- **[Riesgo] `P_ORDEN_POR_AGENDA` es un parámetro de entrada nuevo → riesgo ALTO declarado en
  `proposal.md` para los 5 consumidores existentes del procedure** → Mitigación: default `0`
  preserva el comportamiento actual sin que ningún consumidor existente tenga que cambiar su
  llamada; igual hay que confirmar en tasks.md que ninguno de los 5 lee columnas del resultado por
  posición (ver Impact).
- **[Riesgo] Ambigüedad de "última agenda" (pasado vs. futuro)** → Mitigación: decisión 1 documentada
  como asunción explícita, acotada a una condición en la subquery si hay que corregirla después.
