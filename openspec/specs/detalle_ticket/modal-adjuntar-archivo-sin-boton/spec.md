# detalle_ticket/modal-adjuntar-archivo-sin-boton Specification

## Purpose

Define el tamaño y el comportamiento de subida del modal "Adjuntar archivo" de `detalleTicket`,
unificándolo con el patrón ya usado en `abm/misTareas` (upload automático, sin botón "Agregar").

## Requirements

### Requirement: Tamaño reducido del modal de adjuntar archivo
El modal `#modal-adjuntar-archivos` (`COD_PROCESO_SISTEMA_CONTROL 1704287`) SHALL usar la clase
`modal-md` en vez de `modal-lg`.

#### Scenario: Apertura del modal de adjuntar archivo
- **WHEN** el usuario abre el modal `#modal-adjuntar-archivos` en `detalleTicket`
- **THEN** el modal se renderiza con la clase `modal-md`

### Requirement: Subida automática sin botón Agregar
El modal `#modal-adjuntar-archivos` SHALL no mostrar ningún botón "Agregar" (`#BTN_AGREGAR_AD`) ni
el panel que lo envolvía (`#1704293`). El input file `#SUBIR_ADJUNTO` SHALL estar ubicado directo
en el `modal-body` (`RESPONSIVE: col-12`, clase `jkmt-dropzone-file`) y, al seleccionarse un
archivo, SHALL disparar automáticamente la misma lógica de subida que hoy ejecuta el click en
`#BTN_AGREGAR_AD`, sin requerir una acción adicional del usuario.

#### Scenario: Selección de archivo sube automáticamente
- **WHEN** el usuario selecciona un archivo en `#SUBIR_ADJUNTO`
- **THEN** el archivo se sube y aparece como fila nueva en la grilla de adjuntos
  `#CONTROL_FORM_1704290`, sin que el usuario haya presionado ningún botón "Agregar"

#### Scenario: Botón Agregar ya no existe
- **WHEN** se visualiza el modal `#modal-adjuntar-archivos` de `detalleTicket`
- **THEN** no se renderiza ningún control `#BTN_AGREGAR_AD` ni el panel `#1704293`

### Requirement: Panel de adjuntos ya subidos se mantiene
El panel con la grilla de adjuntos (`#CONTROL_FORM_1704290`, panel `#1704294`) SHALL seguir
mostrándose sin cambios respecto al comportamiento actual, listando los adjuntos ya subidos al
ticket.

#### Scenario: Grilla de adjuntos visible tras subir
- **WHEN** hay al menos un adjunto subido al ticket
- **THEN** la grilla `#CONTROL_FORM_1704290` lo muestra como fila, dentro de su panel propio
