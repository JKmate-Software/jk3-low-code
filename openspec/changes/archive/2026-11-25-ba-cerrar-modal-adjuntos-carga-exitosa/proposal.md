**Tarea JKmate:** #6943 — Cerrar modal de adjuntos automáticamente al completar carga exitosa

## Why

En `abm/misTareas`, `abm/detalleTicketInterno` y `abm/detalleTicket`, el modal de adjuntar archivo/s
permanece abierto después de que la carga termina con éxito, obligando al usuario a cerrarlo a mano
en cada una de las tres pantallas. Es fricción repetida en un flujo que ya terminó.

## What Changes

- En `abm/misTareas`, `abm/detalleTicketInterno` y `abm/detalleTicket`, al agregar correctamente al
  menos un archivo a la grilla de adjuntos staged (dentro de `agregarArchivoDesdeAdjunto()`, disparado
  por seleccionar/soltar un archivo en el input del modal), ocultar el modal (`#modal-adjuntar-archivos-
  tarea` en misTareas, `#modal-adjuntar-archivos` en los otros dos) automáticamente. El cierre ocurre
  al confirmarse el agregado a la grilla (staging), **no** al confirmarse el guardado/subida real en
  el backend (`SET_ARCHIVO_ASIGNACION` / `Insertar_Archivo_SAC_Recl`) — pedido explícito del
  desarrollador tras revisar el comportamiento esperado en vivo.
- Si ningún archivo del lote pasó la validación de extensión (todos cayeron en
  `erroresExtension`), el modal permanece abierto y se sigue mostrando el `BSAlert` existente sin
  cambios — no tiene sentido cerrar un modal donde no se agregó nada.
- `abm/detalleTicketInterno` y `abm/detalleTicket` mantienen el patrón de réplica manual ya existente
  entre sí (comentado en el código como "mantener en sync"): el cambio se aplica igual en los dos
  archivos.
- No se modifica ningún adjunto disparado fuera de estos modales (p.ej. pegar una imagen en el
  textarea de comentario, que no abre el modal), ni la lógica de validación o formatos permitidos.
- En `abm/detalleTicketInterno` y `abm/detalleTicket`, la grilla de adjuntos staged (envuelta en el
  panel `PANEL - #CONTROL_FORM_17042286` en `detalleTicketInterno` y `PANEL - #CONTROL_FORM_1704294`
  en `detalleTicket`) ya se ocultaba/mostraba según tenga filas vía `actualizarContadorAdjuntos()`,
  pero esa función solo se invocaba al agregar/borrar un adjunto o al guardar, nunca al abrir el
  modal -- si el modal se reabría con la grilla vacía, el panel podía quedar visible por un estado
  anterior no resincronizado. Se agrega la llamada a `actualizarContadorAdjuntos()` también en el
  handler de apertura del modal (`BUTTON_ADJ_ARCHIVOS_CLICK` y, en `detalleTicketInterno`, también
  `BUTTON_ADJ_ARCHIVOS_INTERNO_CLICK`) para que la grilla arranque oculta si no tiene adjuntos
  staged y se sincronice correctamente en cada apertura. `misTareas` no está afectado por este punto
  (no reportado ahí).

## Capabilities

### New Capabilities
- `misTareas/cierre-automatico-modal-adjuntos`: cierre automático de `#modal-adjuntar-archivos-tarea`
  al agregarse correctamente al menos un adjunto de tarea a la grilla de staging.
- `detalle_ticket_interno/cierre-automatico-modal-adjuntos`: cierre automático de
  `#modal-adjuntar-archivos` al agregarse correctamente al menos un adjunto a la grilla de staging del
  ticket.
- `detalle_ticket/cierre-automatico-modal-adjuntos`: mismo comportamiento que la anterior, replicado en
  `detalleTicket` siguiendo la convención de sincronización manual ya existente entre ambos formularios.

### Modified Capabilities
(ninguna — las capabilities existentes relacionadas, `misTareas/modal-adjuntos-detalle-tarea`,
`misTareas/recarga-adjuntos-modal-tras-subir` y `detalle_ticket_interno/modal-adjuntar-archivo-sin-boton`,
describen apertura/tamaño/recarga del modal; el cierre automático post-éxito es un requisito nuevo que
no reemplaza ninguno de los que ya documentan, por eso se modela como capability nueva en cada
formulario en vez de editar esas. El fix de sincronización de la grilla vacía al abrir el modal se
agrega como requisito adicional dentro de `detalle_ticket_interno/cierre-automatico-modal-adjuntos` y
`detalle_ticket/cierre-automatico-modal-adjuntos` -- es parte del mismo flujo de apertura/cierre del
modal de adjuntos que ya cubren esas capabilities, no una capability aparte.)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js` (función
    `agregarArchivoDesdeAdjunto`, ~línea 2951).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (función
    `agregarArchivoDesdeAdjunto`, ~línea 1844).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-17042174-BUTTON_ADJ_ARCHIVOS_CLICK.js`
    y `170421176-17042178-BUTTON_ADJ_ARCHIVOS_INTERNO_CLICK.js` (agregan `actualizarContadorAdjuntos()`
    tras el `.show()` del modal).
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js` (función
    `agregarArchivoDesdeAdjunto`, ~línea 1291).
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-1704283-BUTTON_ADJ_ARCHIVOS_CLICK.js`
    (agrega `actualizarContadorAdjuntos()` tras el `.show()` del modal).
- **Tools MCP para el cambio estructural**: ninguna — el cambio es edición directa del `.js` de un
  evento ya existente en los tres formularios (no crea/modifica/elimina controles, columnas ni
  eventos nuevos). Por protocolo del repo, de todos modos corresponde correr
  `compilar_y_previsualizar` en cada formulario después de editar su `.js`.
- **Cambios de BD**: sin cambios de esquema — no hay DDL ni INSERT nuevo, el cambio es puramente de
  comportamiento del modal en el cliente.
- **Dependencias nuevas**: ninguna — no se introduce ningún webservice/browser/reporte nuevo en
  `dependencias/dependencias.json`.
