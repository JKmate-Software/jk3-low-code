**Tarea JKmate:** #6378 -- Corregir filtros de stat-cards en abm/misTicketsInterno (sin movimiento, por agendar, nuevos)

## Why

Las 3 stat-cards "Sin movimiento", "Por agendar" y "Nuevos" de `abm/misTicketsInterno` traen o marcan
resultados incorrectos: "Sin movimiento" no incluye los tickets con presupuesto pendiente, "Por
agendar" no contempla el `ESTADO` `"PRESUPUESTO APROBADO"` y no excluye a los tickets que ya tienen
cualquier agenda (vencida o vigente), y "Nuevos" no marca el badge "Presupuesto pendiente" aunque
corresponda. El usuario queda con una cuenta de tickets en la card que no coincide con la grilla
filtrada, y pierde visibilidad de tickets que sí requieren su atención.

## What Changes

- "Sin movimiento" (`#stat-sin-movimiento`) pasa a activar también `presupuestoPendienteActivo=true`
  (unión con `ESTADOS_BADGE_DEFAULT` + corte de 7 días), marcando el badge "Presupuesto pendiente"
  como activo.
- "Por agendar" (`#stat-por-agendar`, y el filtro `pasaPorAgendar` dentro de `cargarTickets()`) pasa a
  aceptar `ESTADO === "PRESUPUESTO APROBADO"` **o** `TIENE_PRESUPUESTO_APROBADO===1`, y excluye
  cualquier ticket con agenda cargada (vencida o vigente), no solo agenda activa/vigente. El contador
  de la card pasa a coincidir con la cantidad de filas devueltas por la grilla.
- "Nuevos" (`#stat-nuevos`) pasa a marcar también el badge "Presupuesto pendiente" como activo (sin
  cambiar el resto de su comportamiento: últimos 7 días por fecha de creación, los 8 estados).
- El resto de badges/stat-cards/switches (Todos/Ninguno, Cancelado/Finalizado, demás cards) no
  cambia su comportamiento.

## Capabilities

### New Capabilities
- `misTicketsInterno/filtros-stat-cards`: comportamiento de filtrado y marcado de badges de las
  stat-cards "Sin movimiento", "Por agendar" y "Nuevos" de `abm/misTicketsInterno`.

### Modified Capabilities
(ninguna — no existe spec previa que documente el comportamiento de estas 3 stat-cards)

## Impact

- Código/formulario afectado: `abm/misTicketsInterno` (`COD_PROCESO_SISTEMA 170421179`), archivo de
  evento `eventos/170421179-FORM_SCRIPTS.js` (click handlers de `#stat-sin-movimiento`,
  `#stat-por-agendar`, `#stat-nuevos`, y la función `cargarTickets()`/`pasaPorAgendar`). Se edita
  directo (evento ya existente), no hace falta `crear_evento_*`.
- Tools MCP: ninguna tool de estructura (no se crean/modifican controles ni columnas de grilla) —
  solo edición directa del `.js` de evento, seguida de `compilar_y_previsualizar` por protocolo.
- Cambios de BD: sin cambios de esquema. No se toca `PROC_GET_TICKETS_ADMIN_PORTAL` ni ningún objeto
  de base de datos — las correcciones son client-side sobre columnas que el SP ya devuelve (`ESTADO`,
  `TIENE_PRESUPUESTO_PENDIENTE`, `TIENE_PRESUPUESTO_APROBADO`, `TIENE_PRESUPUESTO_RECHAZADO`,
  `TIENE_AGENDA_ACTIVA`, `AGENDA_FECHA`).
- Dependencias nuevas: ninguna a declarar en `dependencias/dependencias.json`.
