## MODIFIED Requirements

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

## ADDED Requirements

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
