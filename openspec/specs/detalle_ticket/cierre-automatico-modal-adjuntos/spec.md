# detalle_ticket/cierre-automatico-modal-adjuntos Specification

## Purpose

Cierra automáticamente el modal de adjuntar archivos del ticket apenas un archivo se agrega
correctamente a la grilla de adjuntos staged, replicando en `detalleTicket` el mismo comportamiento
que `detalle_ticket_interno/cierre-automatico-modal-adjuntos` define para `detalleTicketInterno`.

## Requirements

### Requirement: Cierre automático del modal de adjuntar archivos del ticket
Cuando `agregarArchivoDesdeAdjunto()` agrega correctamente al menos un archivo a la grilla de
adjuntos staged (`CONTROL_FORM_1704290`), el sistema SHALL ocultar el modal `#modal-adjuntar-archivos`
automáticamente, sin requerir que el usuario lo cierre a mano. El cierre ocurre al confirmarse el
agregado a la grilla, no al confirmarse el guardado real posterior (`guardarAdjuntosReclamo()` /
`Insertar_Archivo_SAC_Recl`, disparado recién al enviar el mensaje).

#### Scenario: Agregar un adjunto válido al ticket
- **WHEN** el usuario selecciona o suelta un archivo con extensión permitida en
  `#modal-adjuntar-archivos` y `agregarArchivoDesdeAdjunto()` lo agrega a la grilla de staging
- **THEN** el sistema oculta `#modal-adjuntar-archivos` automáticamente

#### Scenario: Ningún archivo del lote pasa la validación de extensión
- **WHEN** el usuario selecciona uno o más archivos y todos caen en `erroresExtension` (ninguno se
  agrega a la grilla)
- **THEN** el sistema muestra el `BSAlert` de formato incompatible existente y
  `#modal-adjuntar-archivos` permanece visible, sin cerrarse

### Requirement: Sincronizar la visibilidad de la grilla de adjuntos al abrir el modal
Al abrir `#modal-adjuntar-archivos` (`BUTTON_ADJ_ARCHIVOS_CLICK`), el sistema SHALL volver a
sincronizar la visibilidad del panel que envuelve la grilla de adjuntos staged
(`PANEL - #CONTROL_FORM_1704294`, controlado por `actualizarContadorAdjuntos()`) contra el estado real
de `CONTROL_FORM_1704290`, en vez de confiar en el último estado que haya quedado de una apertura
anterior.

#### Scenario: Abrir el modal sin adjuntos staged
- **WHEN** el usuario abre `#modal-adjuntar-archivos` y la grilla de adjuntos staged está vacía
- **THEN** el panel que envuelve la grilla permanece/queda oculto (`d-none`)

#### Scenario: Abrir el modal con adjuntos ya staged
- **WHEN** el usuario abre `#modal-adjuntar-archivos` y la grilla de adjuntos staged ya tiene al menos
  una fila
- **THEN** el panel que envuelve la grilla se muestra (`d-block`)
