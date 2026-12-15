## Context

`abm/dashboardDetallexDesarrollador` (`COD_PROCESO_SISTEMA` 170771187) ya conecta dos paneles a
datos reales (stat cards de resumen y "En que se fue el tiempo") mediante stored
procedures/webservices que terminan en `_DASH_X_DES` y reciben el desarrollador seleccionado. El
panel "Tickets donde es responsable" (`HTMLBOX_TICKETS_RESPONSABLE`, control 170772703) quedó
afuera de esa conexión y sigue con valores hardcodeados y color inline. Ver `proposal.md` - Why.

## Goals / Non-Goals

**Goals:**
- Definir el nombre y contrato del SP/webservice nuevo respetando el límite de 31 caracteres de
  Firebird 3.
- Definir cómo se calcula "tiempo promedio de primera respuesta" y su comparativo histórico, sin
  ambigüedad para quien implemente.
- Definir cómo se integran las 3 stat-cards del panel al mecanismo `data-stat-metrica` /
  `COLORES_METRICA_STATCARD` ya usado por `HTMLBOX_STAT_CARDS_RESUMEN`.

**Non-Goals:**
- No se toca `PANEL_TAREAS_BACKLOG` (mismo problema de datos mock, fuera de alcance — ver
  proposal.md).
- No se cambia el contrato de `PROC_GET_RESUMEN_DASH_X_DES` ni `PROC_GET_TIPOS_TAREA_DASH_X_DES`.

## Decisions

### Nombre del SP/webservice

`PROC_GET_TICKETS_RESP_DASH_X_DES` (sugerido en la tarea) mide 32 caracteres — excede el límite de
31 de Firebird 3. Se usa **`PROC_GET_TICK_RESP_DASH_X_DES`** (29 caracteres), que conserva el
prefijo `PROC_GET_` (consulta simple, sin alta/baja) y el sufijo de convención del formulario
(`_DASH_X_DES`), acortando `TICKETS` a `TICK`. El webservice toma el mismo nombre que el SP (regla
de naming de webservices, sin prefijo).

### Parámetro de entrada

Igual que `PROC_GET_RESUMEN_DASH_X_DES`: recibe `P_COD_USUARIO` (el desarrollador seleccionado),
consistente con el resto de los SPs `_DASH_X_DES` de este formulario.

### Columnas de salida del SP

| Columna | Tipo | Contenido |
|---|---|---|
| `ABIERTOS_HOY` | `INTEGER` | Tickets donde el desarrollador es responsable, abiertos (creados o aún sin cerrar) el día de hoy |
| `ESPERAN_RESPUESTA` | `INTEGER` | Tickets responsable, estado = esperando respuesta del desarrollador |
| `CON_TAREA_EN_CURSO` | `INTEGER` | Tickets responsable con una tarea vinculada en curso |
| `ESPERAN_CLIENTE` | `INTEGER` | Tickets responsable, estado = esperando al cliente |
| `TIEMPO_PROM_PRIMERA_RESP_HS` | `DOUBLE PRECISION` | Promedio, en horas, del tiempo entre apertura del ticket y el primer mensaje de respuesta del desarrollador, sobre los tickets del desarrollador en un período móvil razonable (ventana a definir por el desarrollador al revisar el esquema real de mensajes — ej. últimos 30 días, igual que "En que se fue el tiempo") |
| `DELTA_VS_PROMEDIO_HS` | `DOUBLE PRECISION` | `TIEMPO_PROM_PRIMERA_RESP_HS` menos el promedio histórico (todo el historial) del mismo desarrollador; negativo = mejor que su propio promedio |

Este SP es el que la app invoca directamente (no hay SP intermedio), por lo que sigue el contrato
`RESULTADO SMALLINT` / `MENSAJE_ERROR VARCHAR(500)` (ver `firebird-conventions`) además de las
columnas de datos.

Al no existir todavía el DDL/esquema de referencia a mano para "primer mensaje de respuesta del
desarrollador" ni "tarea vinculada en curso", el SP exacto (joins, filtros de estado) lo escribe el
desarrollador en `db-scripts/dashboardDetallexDesarrollador/pendientes/`, usando como referencia el
cuerpo de `PROC_GET_RESUMEN_DASH_X_DES`/`PROC_GET_TIPOS_TAREA_DASH_X_DES` para los joins ya
probados contra tickets/tareas del desarrollador.

### Mecanismo de color de las stat-cards

Se reutiliza tal cual el mecanismo ya aplicado a `HTMLBOX_STAT_CARDS_RESUMEN`: cada stat-card del
panel recibe `data-stat-metrica="<clave>"` y `aplicarColoresStatCardsDesdeDataAttrs()` (plantilla.js
de "Portal de Tickets") setea `--card-accent` leyendo `COLORES_METRICA_STATCARD`. Se agregan 3
entradas nuevas al mapa (`esperan-respuesta`, `con-tarea-en-curso`, `esperan-cliente` o claves
equivalentes) preservando los colores actuales (#E74C3C, #D97706, #94A3B8) — no se reutiliza una
clave existente salvo que el desarrollador confirme que una ya mapea a los mismos colores.

### Integración en el onLoad

Se sigue el patrón ya usado por `PROC_GET_RESUMEN_DASH_X_DES`/`PROC_GET_TIPOS_TAREA_DASH_X_DES`:
una función camelCase nueva en `SCRIPT` (p. ej. `cargarPanelTicketsResponsable`), invocada desde
`onLoad` y desde el handler de cambio de `COMBO_DESARROLLADOR_JKSEARCH`, que llama
`WebserviceJKMT.Ejecutar()` con `P_COD_USUARIO` y pinta los 5 valores + recalcula el color de las
stat-cards.

## Risks / Trade-offs

- [El criterio exacto de "esperan su respuesta" / "con tarea en curso" / "esperan al cliente" puede
  no mapear 1:1 a un único campo de estado existente] → Mitigación: el desarrollador revisa el
  esquema real de tickets/tareas al escribir el SP antes de ejecutarlo; si el mapeo no es obvio, se
  resuelve como pregunta al humano antes de aplicar el script, no se asume en este diseño.
- [`DELTA_VS_PROMEDIO_HS` requiere un promedio histórico que puede no tener suficientes datos para
  desarrolladores nuevos] → Mitigación: si no hay histórico, el SP devuelve `NULL`/0 y el front
  omite el comparativo en vez de mostrar un valor engañoso (detalle de implementación, no de
  spec — no se agrega un requirement nuevo por esto).

## Open Questions

- Nombre final de las claves nuevas en `COLORES_METRICA_STATCARD` (p. ej. `esperan-respuesta` vs.
  `ticket-esperan-respuesta`) — no cambia el comportamiento observable ni las specs, lo define quien
  implemente siguiendo el estilo de claves ya usadas en el mapa.
