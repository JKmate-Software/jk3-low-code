## Purpose

Mueve la carga de adjuntos del modal de detalle de tarea a un modal separado, siguiendo el mismo
patrón de interacción que ya usa `detalleTicket`, con contador visible en el botón de adjuntar.

## ADDED Requirements

### Requirement: Modal separado para adjuntos

El flujo de carga de adjuntos hoy inline (panel `CONTROL_FORM_17042425` con `#INPUT_ADJ`/
`#BTN_AGREGAR_AD`, y listado en panel `CONTROL_FORM_17042421`/grilla `CONTROL_FORM_17042422`)
SHALL reemplazarse por un modal independiente que se abre desde `#BUTTON_ADJ_ARCHIVOS`, con el
mismo patrón visual y de interacción que el modal de adjuntos de `detalleTicket`.

#### Scenario: Abrir el modal de adjuntos
- **WHEN** el usuario presiona `#BUTTON_ADJ_ARCHIVOS` dentro del detalle de tarea
- **THEN** se abre un modal separado (no el flujo inline anterior) donde se puede seleccionar y
  subir un archivo, y ver el listado de adjuntos ya cargados

### Requirement: Contador de adjuntos sincronizado

Al agregar un adjunto desde el nuevo modal, el botón `#BUTTON_ADJ_ARCHIVOS` del modal principal
SHALL mostrar/actualizar un contador con la cantidad de adjuntos de la tarea, igual que el badge de
adjuntos de `detalleTicket`.

#### Scenario: Agregar un adjunto desde el modal
- **WHEN** el usuario sube un archivo desde el modal de adjuntos y este se persiste vía
  `SET_ARCHIVO_ASIGNACION`
- **THEN** el botón `#BUTTON_ADJ_ARCHIVOS` del modal principal refleja el nuevo total de adjuntos
