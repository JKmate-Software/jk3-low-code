# detalle_ticket_interno/modal-adjuntar-archivo-sin-boton Specification

## Purpose

Define el tamaño y el comportamiento de subida del modal "Adjuntar archivo" de
`detalleTicketInterno`, unificándolo con el patrón ya usado en `abm/misTareas` (upload automático,
sin botón "Agregar").

## Requirements

### Requirement: Tamaño reducido del modal de adjuntar archivo
El modal `#modal-adjuntar-archivos` (`COD_PROCESO_SISTEMA_CONTROL 17042284`) SHALL usar la clase
`modal-md` en vez de `modal-lg`.

#### Scenario: Apertura del modal de adjuntar archivo
- **WHEN** el usuario abre el modal `#modal-adjuntar-archivos` en `detalleTicketInterno`
- **THEN** el modal se renderiza con la clase `modal-md`

### Requirement: Subida automática sin botón Agregar
El modal `#modal-adjuntar-archivos` SHALL no mostrar ningún botón "Agregar"
(`#BTN_AGREGAR_ADJ`). El input file `#SUBIR_ADJUNTOS` SHALL estar ubicado directo en el
`modal-body` (`RESPONSIVE: col-12`, clase `jkmt-dropzone-file`) y, al seleccionarse un archivo,
SHALL disparar automáticamente la misma lógica de subida que hoy ejecuta el click en
`#BTN_AGREGAR_ADJ`, sin requerir una acción adicional del usuario.

#### Scenario: Selección de archivo sube automáticamente
- **WHEN** el usuario selecciona un archivo en `#SUBIR_ADJUNTOS`
- **THEN** el archivo se sube y aparece como fila nueva en la grilla de adjuntos del modal, sin que
  el usuario haya presionado ningún botón "Agregar"

#### Scenario: Botón Agregar ya no existe
- **WHEN** se visualiza el modal `#modal-adjuntar-archivos` de `detalleTicketInterno`
- **THEN** no se renderiza ningún control `#BTN_AGREGAR_ADJ`

### Requirement: Panel de adjuntos ya subidos se mantiene
El panel con la grilla de adjuntos del modal SHALL seguir mostrándose sin cambios respecto al
comportamiento actual, listando los adjuntos ya subidos al ticket.

#### Scenario: Grilla de adjuntos visible tras subir
- **WHEN** hay al menos un adjunto subido al ticket interno
- **THEN** la grilla de adjuntos del modal lo muestra como fila, dentro de su panel propio
