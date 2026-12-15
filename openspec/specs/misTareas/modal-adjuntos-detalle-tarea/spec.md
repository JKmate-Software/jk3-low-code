# modal-adjuntos-detalle-tarea Specification

## Purpose

Mueve la carga de adjuntos del modal de detalle de tarea a un modal separado, siguiendo el mismo
patrón de interacción que ya usa `detalleTicket`, con contador visible en el botón de adjuntar.

## Requirements

### Requirement: Modal separado para adjuntos

El flujo de carga de adjuntos (panel `CONTROL_FORM_17042425` con `#INPUT_ADJ`, y listado en panel
`CONTROL_FORM_17042421`/grilla `CONTROL_FORM_17042422`) SHALL vivir dentro de un modal independiente
(`#modal-adjuntar-archivos-tarea`) que se abre desde `#BUTTON_ADJ_ARCHIVOS`, en vez del flujo inline
anterior (toggle de `d-none`) — mismo patrón visual que el modal de adjuntos de `detalleTicket`
(`modal-adjuntar-archivos`). Los controles originales se reutilizan tal cual dentro del nuevo modal,
sin recrearlos con IDs nuevos. El botón `#BTN_AGREGAR_AD` ya NO SHALL existir en el DOM: al elegir
uno o más archivos en `#INPUT_ADJ` (selección manual o drag & drop), `agregarArchivoDesdeAdjunto`
SHALL dispararse automáticamente, sin requerir ningún paso manual intermedio.

#### Scenario: Abrir el modal de adjuntos
- **WHEN** el usuario presiona `#BUTTON_ADJ_ARCHIVOS` dentro del detalle de tarea
- **THEN** se abre `#modal-adjuntar-archivos-tarea` (no el flujo inline anterior) donde se puede
  seleccionar y subir un archivo, y ver el listado de adjuntos ya cargados

#### Scenario: Seleccionar un archivo dispara la carga automáticamente
- **WHEN** el usuario elige un archivo compatible (jpg/jpeg/png/pdf/txt) en `#INPUT_ADJ`
- **THEN** `agregarArchivoDesdeAdjunto` se ejecuta automáticamente y el archivo se agrega a la
  grilla `CONTROL_FORM_17042422`, sin que exista ni haya que presionar ningún botón "Agregar"

#### Scenario: Seleccionar varios archivos en una misma acción
- **WHEN** el usuario elige más de un archivo compatible en una misma selección (o los arrastra y
  suelta juntos) sobre `#INPUT_ADJ`
- **THEN** todos los archivos compatibles se procesan y agregan a la grilla en la misma operación

#### Scenario: Archivo con extensión no permitida
- **WHEN** el usuario elige un archivo cuya extensión no está entre jpg/jpeg/png/pdf/txt
- **THEN** el sistema muestra el mensaje de error correspondiente y el archivo no se agrega a la
  grilla `CONTROL_FORM_17042422`

#### Scenario: Falla parcial en una selección múltiple
- **WHEN** dentro de una misma selección de varios archivos, uno falla al cargarse (extensión no
  permitida u otro error)
- **THEN** los demás archivos de esa misma selección se siguen cargando con normalidad, y al
  finalizar el sistema informa al usuario cuáles archivos no se pudieron cargar

### Requirement: Panel de adjuntos oculto hasta tener contenido

El panel `data-nombre_control="PANEL - #CONTROL_FORM_17042421"` (grilla de adjuntos) SHALL
permanecer oculto mientras la grilla `CONTROL_FORM_17042422` no tenga ninguna fila cargada, y SHALL
mostrarse automáticamente apenas se cargue el primer adjunto.

#### Scenario: Modal sin adjuntos cargados
- **WHEN** se abre `#modal-adjuntar-archivos-tarea` y la grilla `CONTROL_FORM_17042422` no tiene
  filas
- **THEN** el panel `CONTROL_FORM_17042421` permanece oculto

#### Scenario: Se carga el primer adjunto
- **WHEN** se agrega la primera fila a la grilla `CONTROL_FORM_17042422` (antes vacía)
- **THEN** el panel `CONTROL_FORM_17042421` pasa a mostrarse automáticamente

#### Scenario: Se eliminan todos los adjuntos cargados
- **WHEN** el usuario elimina la última fila restante de la grilla `CONTROL_FORM_17042422`
- **THEN** el panel `CONTROL_FORM_17042421` vuelve a ocultarse

### Requirement: Input de archivo con estilo dropzone en col-12

`#INPUT_ADJ` SHALL ocupar `col-12` y SHALL usar la clase CSS reutilizable de dropzone definida en
`portal_de_tickets/dropzone-input-file-reutilizable`, mostrando ícono de nube/upload, el texto
"Elegí un archivo o arrastralo y soltalo aquí", el subtexto "Formatos permitidos: JPG, PNG, PDF,
TXT" y un botón "Buscar archivos", sin mencionar ningún límite de tamaño en MB.

#### Scenario: Render del input de adjuntos
- **WHEN** se abre `#modal-adjuntar-archivos-tarea`
- **THEN** `#INPUT_ADJ` se muestra en una fila `col-12` con el estilo dropzone (ícono, texto
  principal, subtexto de formatos permitidos, botón "Buscar archivos"), sin ningún texto de límite
  de tamaño en MB

### Requirement: Contador de adjuntos sincronizado

El botón `#BUTTON_ADJ_ARCHIVOS` del modal principal SHALL mostrar un contador (`#adjuntos-contador`,
clase `.contador-adjuntos`) con la cantidad de adjuntos staged en la grilla de "nuevos a enviar"
(`CONTROL_FORM_17042422`) todavía no enviados con `BUTTON_ENVIAR`, SIN incluir los adjuntos ya
persistidos del ticket (`GET_ARCHIVO_ASIGNACION`, listados en `#contenedor-adjuntos-ticket` /
panel `CONTROL_FORM_17042421`). El contador SHALL actualizarse al agregar o quitar un adjunto
staged en el modal, sin esperar un round-trip al servidor, y SHALL volver a 0 después de cada envío
(la grilla de staging se limpia tras enviar).

#### Scenario: Abrir el modal con adjuntos ya persistidos y sin agregar nuevos
- **WHEN** el usuario abre `#modal-adjuntar-archivos-tarea` de una tarea que ya tiene adjuntos
  persistidos (`GET_ARCHIVO_ASIGNACION` devuelve resultados) y no agrega ningún adjunto nuevo
- **THEN** `#adjuntos-contador` muestra 0

#### Scenario: Agregar un adjunto en el modal (todavía no enviado)
- **WHEN** el usuario selecciona un archivo y presiona "Agregar" dentro del modal de adjuntos,
  habiendo N adjuntos staged previos (con o sin adjuntos ya persistidos del ticket)
- **THEN** `#adjuntos-contador` muestra N+1, sin esperar a enviar el mensaje

#### Scenario: Quitar un adjunto staged
- **WHEN** el usuario quita un adjunto de la grilla de staging (`CONTROL_FORM_17042422`), habiendo
  N adjuntos staged
- **THEN** `#adjuntos-contador` muestra N-1, sin verse afectado por la cantidad de adjuntos ya
  persistidos del ticket

#### Scenario: Enviar los adjuntos staged
- **WHEN** el usuario presiona `#BUTTON_ENVIAR` con adjuntos staged en el modal
- **THEN** cada adjunto se persiste vía `SET_ARCHIVO_ASIGNACION`, la grilla de staging se vacía, y
  `#adjuntos-contador` vuelve a 0
