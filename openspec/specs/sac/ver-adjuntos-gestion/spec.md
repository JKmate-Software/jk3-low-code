# ver-adjuntos-gestion Specification

## Purpose

Permite que el operador del SAC (`100384960-sac`) vea los archivos adjuntos de una gestión desde el
link "Ver" de las grillas de adjuntos, con vista previa dentro del modal, apertura en otra pestaña y
descarga, y que reciba un aviso cuando el adjunto no tiene archivo.

## Requirements

### Requirement: "Ver" abre el modal del adjunto
El link "Ver" (columna `BTNADJ`) de las grillas `gridAdjPen`, `gridAdjHis`, `gridAdjMisPen` y
`gridAdjMisIng`, cargadas con el webservice `Get_Archivo_SAC_Recl`, SHALL abrir el modal `#modAdj` con
Bootstrap 4 y con Bootstrap 5, sin mostrar la ruta del archivo. La URL del archivo es
`<webservice>/<RUTA>`, donde `RUTA` es `ARCHIVOS_ADJUNTOS_SAC.RUTA` de la fila.

#### Scenario: Adjunto desde cualquiera de las cuatro grillas
- **WHEN** el operador abre "Documentos (n)" de una gestión desde "Pendientes del Cliente"
  (`docPendientes`), "Historial" (`docHistorial`), "Mis Pendientes" (`docMisPendientes`) o
  "Mis Ingresados" (`docMisIngresados`) y hace clic en "Ver" en una fila con `RUTA` cargada
- **THEN** se abre el modal `#modAdj` con el adjunto de esa fila
- **AND** el modal no muestra la ruta del archivo (`Files/attachments/...`)

### Requirement: Vista previa del adjunto dentro del modal
El modal `#modAdj` SHALL mostrar la vista previa según la extensión del archivo: PNG, JPG, JPEG y BMP
en `#imgPrev`; PDF y TXT en `#ifrPrev`; para cualquier otra extensión SHALL mostrar `#lblSinPrev` con
el texto "Este tipo de archivo no tiene vista previa." Solo uno de los tres elementos SHALL quedar
visible, y al abrir otro adjunto no SHALL quedar la vista previa del anterior.

#### Scenario: Imagen
- **WHEN** el operador hace clic en "Ver" en una fila cuya `RUTA` termina en `.jpeg`
- **THEN** la imagen se ve en `#imgPrev` y `#ifrPrev` y `#lblSinPrev` están ocultos

#### Scenario: PDF o TXT
- **WHEN** el operador hace clic en "Ver" en una fila cuya `RUTA` termina en `.pdf` o `.txt`
- **THEN** el archivo se ve dentro de `#ifrPrev` y `#imgPrev` y `#lblSinPrev` están ocultos

#### Scenario: Tipo sin vista previa
- **WHEN** el operador hace clic en "Ver" en una fila cuya `RUTA` termina en `.docx` o `.xlsx`
- **THEN** se ve `#lblSinPrev` con "Este tipo de archivo no tiene vista previa." y `#imgPrev` e
  `#ifrPrev` están ocultos

#### Scenario: Cambio de adjunto
- **WHEN** el operador ve un PDF, cierra el modal y hace clic en "Ver" en una imagen
- **THEN** el modal muestra la imagen y `#ifrPrev` está oculto y vacío

### Requirement: Abrir en pestaña nueva y descargar
El modal `#modAdj` SHALL tener el botón `btnVerPes` ("Ver en pestaña nueva"), que abre la URL del
archivo en una pestaña nueva, y el botón `btnDesc` ("Descargar"), que pide al navegador descargar el
archivo con un enlace con atributo `download`. Los dos botones SHALL quedar debajo de la vista previa.

#### Scenario: Botones debajo de un PDF
- **WHEN** el operador hace clic en "Ver" en una fila cuya `RUTA` termina en `.pdf`
- **THEN** `btnDesc` y `btnVerPes` se ven debajo de `#ifrPrev`

#### Scenario: Ver en pestaña nueva
- **WHEN** el operador hace clic en `btnVerPes` con un adjunto abierto en `#modAdj`
- **THEN** se abre una pestaña nueva con la URL del archivo

#### Scenario: Descargar
- **WHEN** el operador hace clic en `btnDesc` con un adjunto abierto en `#modAdj`
- **THEN** el navegador descarga el archivo (si el archivo se sirve desde otro origen que el SAC, el
  navegador puede ignorar `download` y abrirlo; ver `design.md`, Riesgos)

### Requirement: Aviso cuando el adjunto no tiene archivo
Si la fila no tiene ruta (`ARCHIVOS_ADJUNTOS_SAC.RUTA` NULL o vacía), el link "Ver" MUST NOT abrir el
modal `#modAdj` y SHALL mostrar un `BSAlert` que indique que el adjunto no tiene un archivo asociado.

#### Scenario: Adjunto de Autogestión sin archivo
- **WHEN** el operador hace clic en "Ver" en una fila de cualquiera de las cuatro grillas cuya `RUTA` es
  NULL (se dibuja en el `onclick` como texto `null`)
- **THEN** se muestra un `BSAlert` con el aviso de que el adjunto no tiene un archivo asociado
- **AND** no se abre el modal `#modAdj`
