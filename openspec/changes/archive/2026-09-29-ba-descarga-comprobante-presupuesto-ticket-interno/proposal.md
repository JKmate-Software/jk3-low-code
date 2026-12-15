**Tarea JKmate:** #6192 — Mis tickets (interno): ver comprobante del presupuesto como en la vista del cliente

## Why

En la pantalla interna de detalle de ticket (`abm/detalleTicketInterno`) el listado de
presupuestos asociados solo muestra estado/número/importe, sin forma de ver o descargar el
comprobante. Del lado cliente (`abm/detalleTicket`) ese mismo listado ya tiene un botón de
descarga que abre el comprobante en PDF. El equipo interno necesita la misma posibilidad para no
depender de acceder a la vista del cliente para revisar un presupuesto puntual.

## What Changes

- Agregar en cada tarjeta de presupuesto de `abm/detalleTicketInterno` un botón con ícono de
  descarga (mismo patrón visual que `abm/detalleTicket`: clase `icon-download`), que abre/descarga
  el comprobante del presupuesto en PDF.
- Replicar en `cargarPresupuesto()` de `abm/detalleTicketInterno` el guardado de cada presupuesto
  en un diccionario indexado por `${COD_TALONARIO}_${NRO_COMPROBANTE}` (como ya hace
  `abm/detalleTicket`), necesario para que el botón pueda recuperar los datos del presupuesto al
  hacer click.
- Agregar una función equivalente a `verFactura(cod)` de `abm/detalleTicket`: genera un filtro
  (`generarFiltro`), guarda el filtro temporal asociado al comprobante
  (`insertTablaTempFiltroCompAdicional`), obtiene el formato del comprobante
  (`PROC_GET_FORMATO_COMPROBANTE` con `USA_SEMITEMPORAL: 1`) y despacha el resultado con
  `procesarDestinoReporte` para abrir/descargar el PDF, igual que en el cliente.

## Capabilities

### New Capabilities
- `detalle_ticket_interno/descarga-comprobante-presupuesto`: botón de descarga del comprobante de
  un presupuesto listado en el detalle interno de un ticket, replicando el comportamiento ya
  existente en la vista del cliente.

### Modified Capabilities
(ninguna — no se modifica el comportamiento de ninguna capability ya documentada, se agrega una
funcionalidad nueva sobre un listado existente)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421176-detalleTicketInterno` —
  `eventos/170421176-FORM_SCRIPTS.js`, función `cargarPresupuesto()` (agregar botón + diccionario
  de datos por clave) y una función nueva equivalente a `verFactura()`.
- **Tools MCP para el cambio estructural**: ninguna — no se agrega ni modifica ningún control del
  diseño del formulario (el listado ya es HTML dinámico generado por JS dentro de un control
  existente); solo se edita el `.js` de un evento ya existente (`SCRIPT`/`FORM_SCRIPTS`).
- **Cambios de BD**: sin cambios de esquema. No se crea ni modifica ningún procedure/tabla — se
  reutilizan los SP `insertTablaTempFiltroCompAdicional` y `PROC_GET_FORMATO_COMPROBANTE`, ya
  existentes y en uso del lado cliente.
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`** de
  `170421176-detalleTicketInterno` (hoy no linkeadas en este formulario, sí en
  `170421168-detalleTicket`):
  - `insertTablaTempFiltroCompAdicional`
  - `PROC_GET_FORMATO_COMPROBANTE`
  - `generarFiltro`: usado por `verFactura()` en el cliente pero **no** aparece declarado en
    `dependencias.json` de ningún formulario relevado — probablemente un webservice
    público/global que no requiere declaración explícita. Confirmar con el desarrollador antes de
    asumirlo así, y decidir en `apply` si corresponde linkearlo igual o dejarlo sin declarar tal
    como está del lado cliente (ver design.md).
- **Reportes/browsers**: sin cambios — el flujo usa `procesarDestinoReporte`, una función global de
  la plataforma (no un evento propio del formulario), igual que del lado cliente.
