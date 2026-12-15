## Context

`PROC_INS_MEN_TICKET_PORTAL` es un SP compartido (ver proposal.md - Impact): lo invocan dos
formularios de ticket (`detalleTicket`, `detalleTicketInterno`) y uno de prueba
(`pruebaAdjuntos`), desde 6 puntos distintos. Hoy decide si un mensaje es "cotización interna"
únicamente mirando si `P_COD_USUARIO_DESTINO` y `P_MENSAJE` llegan no nulos -- ambos parámetros se
reutilizan también para reasignar el ticket y dejar comentarios en flujos que no tienen nada que
ver con cotizar (el guardado general de edición, `BTN_GUARDAR_INFO_CLICK`). Ver proposal.md - Why
para el detalle del bug observado.

## Goals / Non-Goals

**Goals:**
- Que la decisión de "este mensaje es una cotización interna" sea explícita en la firma del SP, no
  inferida de otros parámetros con otro propósito.
- No romper a ninguno de los 6 consumidores relevados que no se tocan en este change.

**Non-Goals:**
- No se toca el flujo de finalización de ticket (`PROC_CERRAR_TICKET_PORTAL`) ni el botón
  "Finalizar" -- ya está correctamente aislado del guardado general (ver proposal.md - Why).
- No se revisa si `abm/detalleTicket` (el formulario orientado al cliente) comparte el mismo patrón
  de bug -- queda fuera de alcance de la tarea original (ver tasks.md).
- No se reestructura `PROC_INS_MEN_TICKET_PORTAL` en un SP público + privado(s) siguiendo el patrón
  `PROC_*`/`PRV_*` de `firebird-conventions` -- ese SP ya existe con su forma actual (contrato de
  retorno `OK`/`ERROR_MSG`, no `RESULTADO`/`MENSAJE_ERROR`) y tocar esa estructura excede el alcance
  de este bugfix puntual.

## Decisions

### Parámetro explícito `P_ES_COTIZACION_INTERNA` en vez de inferencia implícita
Se agrega `P_ES_COTIZACION_INTERNA SMALLINT DEFAULT 0` a la firma de `PROC_INS_MEN_TICKET_PORTAL`
y se gatea el bloque que arma el hito Markdown de cotización (líneas ~424-467 del SP actual,
hoy condicionado solo a `P_COD_USUARIO_DESTINO IS NOT NULL`) a
`P_ES_COTIZACION_INTERNA = 1 AND P_COD_USUARIO_DESTINO IS NOT NULL`.

**Alternativas consideradas:**
- *Dejar de enviar `P_COD_USUARIO_DESTINO` desde `BTN_GUARDAR_INFO_CLICK`*: descartada -- ese
  parámetro ahí representa legítimamente "a qué usuario se reasigna/notifica el ticket" (el select
  "Asignado a"), un concepto distinto de "esto es una cotización"; quitarlo rompería la reasignación
  de usuario en el guardado general.
- *Nuevo SP dedicado para cotización interna, separado de `PROC_INS_MEN_TICKET_PORTAL`*: descartada
  para este change -- duplicaría la lógica de inserción de mensaje/hito ya compartida (categoría de
  mensaje, `DET_RECLAMOS_CLIENTES`, etc.) y excede el alcance de un bugfix; queda como mejora futura
  si se decide separar completamente ambos flujos.
- **Elegida**: parámetro booleano explícito con `DEFAULT 0` -- cambio mínimo, compatible con los 5
  consumidores que no se tocan (siguen sin pasar el parámetro, heredan el default = comportamiento
  actual correcto para ellos), y deja la intención ("esto es una cotización interna") explícita en
  la firma en vez de inferida.

### Dónde se envía `P_ES_COTIZACION_INTERNA = 1`
Solo `enviarCotizacionInterna()` (evento `FORM_SCRIPTS` de `abm/detalleTicketInterno`, el handler
del botón "Enviar Cotización Interna") pasa a enviar `P_ES_COTIZACION_INTERNA: 1`. Es el único punto
del sistema que debe poder marcar `ES_COTIZACION_INTERNA = 1` (ver spec modificada
`detalle_ticket_interno/envio-cotizacion-interna`, requirement "Exclusividad del envío de
cotización interna").

## Risks / Trade-offs

- **[Riesgo] Agregar un parámetro de entrada a un SP invocado desde 6 puntos distintos es, por
  tabla de riesgo de `jkmate-propose`, clasificación ALTO** → Mitigación: `DEFAULT 0` hace que
  todo invocador que no pase el parámetro nuevo mantenga exactamente el comportamiento actual (no
  hay invocador hoy que dependa de que la rama de cotización se dispare sin querer -- eso es
  justamente el bug que se corrige). Verificar en `apply` que el webservice registrado también
  acepte el parámetro como opcional (sin romper invocaciones existentes que no lo envían).
- **[Riesgo] El guardado general (`BTN_GUARDAR_INFO_CLICK`) no se modifica, pero su corrección
  depende enteramente de un cambio en una capa distinta (el SP)** → Mitigación: cubierto por la
  spec `detalle_ticket_interno/guardado-edicion-ticket-sin-efectos-colaterales` con escenarios que
  deben validarse manualmente (o con Playwright si el formulario ya tiene specs e2e) después de
  aplicar el script de BD, no solo revisando el JS.
- **[Riesgo] `abm/detalleTicket` (cliente) y `abm/pruebaAdjuntos` podrían compartir el mismo patrón
  de bug sin que este change lo cubra** → Mitigación: queda anotado en proposal.md - Impact; no se
  investiga ni se corrige acá por estar fuera del alcance de la tarea JKmate #6330 (ver tasks.md -
  Fuera de alcance).

## Migration Plan

1. Escribir el script de `ALTER PROCEDURE` en
   `db-scripts/detalleTicketInterno/pendientes/` (no ejecutar directo -- ver tasks.md).
   Mostrárselo al desarrollador y esperar confirmación explícita antes de aplicarlo.
2. Una vez confirmado y aplicado, registrar `@P_ES_COTIZACION_INTERNA` en el webservice vía MCP
   (`agregar_parametro_webservice`) y actualizar el SSQL.
3. Editar `enviarCotizacionInterna()` para enviar el flag nuevo.
4. Compilar y previsualizar `abm/detalleTicketInterno` (`compilar_y_previsualizar`).
5. Verificar manualmente (o con Playwright) los escenarios de ambas specs antes de dar el change
   por terminado.

No se requiere rollback de datos: el `DEFAULT 0` hace que, ante un rollback del script SQL (volver
a la versión anterior del SP), el único efecto sea que `enviarCotizacionInterna()` empiece a enviar
un parámetro que el SP viejo ignora (Firebird no falla por un parámetro posicional de más si el
rollback también revierte el webservice) -- documentar igual que un rollback debe revertir las tres
piezas juntas (SP, webservice, evento) para no dejar el sistema en un estado intermedio.
