## Context

Ver `proposal.md` - Why. El renglón de estado hoy vive como HTML crudo dentro del control HTMLBOX
`CONTROL_FORM_1704235` (`COD_PROCESO_SISTEMA_CONTROL` 17042156, "panel info") de
`abm/detalleTicketInterno`:

```html
<div class="d-flex justify-content-between align-items-center px-3 py-2 border-bottom">
  <span class="text-secondary">Estado</span>
  <span class="badge" id="estado-ticket">-</span>
</div>
```

Se puebla en `eventos/170421176-FORM_SCRIPTS.js` (~línea 135):
`aplicarBadgeEstado("#estado-ticket", datos.ESTADO);`, con `datos` = respuesta de
`PROC_GET_INFO_TICKET_PORTAL`. `aplicarBadgeEstado` es una función compartida (de la Plantilla JK3
170424, fuera de este formulario) que colorea el badge según el valor **exacto** de `ESTADO` — no
está definida en este repo porque la Plantilla no está tomada en esta instancia, así que no se
modifica ni se depende de su código interno, solo de su contrato (texto exacto = color).

`PROC_GET_INFO_TICKET_PORTAL` ya joinea `RESULTADOS_RECLAMOS RR` (necesario para llegar a
`ESTADOS_RECLAMOS`), pero no selecciona `RR.DESCRIPCION`. `abm/misTicketsInterno` resuelve el mismo
par estado+acción en su propio SP, `PROC_GET_TICKETS_ADMIN_PORTAL`, que ya devuelve `ER.ESTADO`
(columna `ESTADO`) y `RR.DESCRIPCION` (columna `RESULTADO`) con ese mismo join.

## Goals / Non-Goals

**Goals:**
- Mostrar estado + acción en el renglón existente, sin agregar renglones ni cards nuevas.
- Reusar el patrón SQL ya validado en `PROC_GET_TICKETS_ADMIN_PORTAL` (agregar `RR.DESCRIPCION` al
  SELECT de un join que ya existe), no inventar uno nuevo.
- Mantener intacto el coloreado del badge de estado (`aplicarBadgeEstado` sigue recibiendo solo
  `ESTADO`).

**Non-Goals:**
- No se toca la lógica de cálculo de estado/resultado en sí.
- No se tocan los otros consumidores de `PROC_GET_INFO_TICKET_PORTAL` (riesgo BAJO, columna
  puramente aditiva).
- No se toca el combo `select-estado` del modal "Editar información" (ya resuelto en
  `preseleccion-resultado-edicion-ticket`).

## Decisions

- **Agregar `RESULTADO` a `PROC_GET_INFO_TICKET_PORTAL` en vez de crear un SP nuevo o un segundo
  webservice**: el SP ya trae todo lo necesario (join con `RESULTADOS_RECLAMOS` ya existe); agregar
  una columna de salida es el cambio de menor superficie y menor riesgo (BAJO según
  `JKMT_DONDE_SE_USA`) frente a los 6 consumidores existentes.
- **Span hermano de texto plano para la acción, badge intacto para el estado**: en vez de concatenar
  "Estado - Acción" dentro del mismo `<span class="badge">`, se agrega un segundo `<span>` (texto
  plano, sin clase `badge`) para la acción. Alternativa descartada: pasarle el string combinado a
  `aplicarBadgeEstado` — rompería el coloreado, que depende de comparar el texto exacto contra los
  valores conocidos de `ESTADO`.
- **Dos pares "Estado: "/"Accion: " en la misma fila, no un label combinado**: validación visual del
  desarrollador (2026-10-26) descartó el label único "Estado - Accion ->" con badge + texto pegados
  — quedaba poco claro y muy apretado. Se reemplaza por dos `<span>` con `justify-content-between`
  entre ellos: `<span>Estado: <span class="badge" id="estado-ticket">` a la izquierda y
  `<span>Accion: <span id="accion-ticket">` a la derecha, cada uno como su propio label + valor. El
  JS deja de anteponer `" - "` al texto de `#accion-ticket` (ya no hace falta, el label "Accion: " ya
  lo indica): `$("#accion-ticket").text(datos.RESULTADO || "")`.

## Risks / Trade-offs

- [Otro desarrollador agrega un nuevo consumidor de `PROC_GET_INFO_TICKET_PORTAL` que no sepa de la
  columna `RESULTADO` nueva] → Riesgo bajo: es aditivo, cualquier consumidor que no la lea sigue
  funcionando igual.
- [El ticket no tiene un resultado vigente con descripción (dato inconsistente)] → `RR.DESCRIPCION`
  puede venir `NULL` si la fila de `DET_RECLAMOS_CLIENTES`/`RESULTADOS_RECLAMOS` está incompleta; el
  JS debe tratar `datos.RESULTADO` ausente/`null` como cadena vacía (no mostrar "- null").

## Migration Plan

1. Aplicar el script de BD (`CREATE OR ALTER PROCEDURE PROC_GET_INFO_TICKET_PORTAL` con la columna
   `RESULTADO` agregada), previa confirmación del programador (flujo estándar de
   `db-scripts/detalleTicketInterno/pendientes/`).
2. Modificar el control `CONTROL_FORM_1704235` (label + span nuevo) y el `.js` existente.
3. `compilar_y_previsualizar` + verificar `form.json`/`form.html`.

Rollback: el script en `db-scripts/detalleTicketInterno/rollback/` restaura el DDL anterior del SP
(sin la columna `RESULTADO`); el HTML/JS se revierte con el control/evento anteriores si hiciera
falta.
