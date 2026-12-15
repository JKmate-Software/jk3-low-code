# adjuntos-comprobante Specification

## Purpose

Permite respaldar con documentación un comprobante de proveedor desde el listado de comprobantes de
compra (1002011577): agregar, ver, descargar y quitar archivos adjuntos guardados en
`ARCHIVOS_COMP_PROVEEDORES`.

## Requirements

### Requirement: Listar adjuntos del comprobante
Al pulsar el botón de adjunto de una fila de `GRILLA_RESULTADOS_COMPROBANTES`, el sistema SHALL abrir el
modal `ARCHIVOS_ADJUNTOS` con `GRILLA_ARCHIVOS` mostrando únicamente los adjuntos de ese
`COD_COMPROBANTE_PROVEEDOR`, obtenidos con `getArchivosAdjuntosFormCompCompras` (`PROC_GET_ARCHIVO_COMP_PROV`).

#### Scenario: Comprobante con adjuntos
- **WHEN** el usuario pulsa el botón de adjunto de un comprobante con dos registros en `ARCHIVOS_COMP_PROVEEDORES`
- **THEN** `GRILLA_ARCHIVOS` muestra exactamente esas dos filas con su ruta, observación y usuario

#### Scenario: Comprobante sin adjuntos después de otro con adjuntos
- **WHEN** el usuario abre los adjuntos de un comprobante con adjuntos, cierra el modal de cualquier forma y abre los de un comprobante sin adjuntos
- **THEN** `GRILLA_ARCHIVOS` aparece vacía

### Requirement: Agregar adjunto
Con un archivo seleccionado en `inputFileToLoad`, `SUBIR_ARCHIVO` SHALL subir el archivo al servidor y
registrarlo con `guardarArchivoCompProv` (`PROC_GUARDAR_ARCHIVO_COMP_PROV`), guardando en `RUTA` la URL
devuelta por el servidor, `OBSERVACIONES` de `observaciones_archivo` y el usuario logueado. Luego SHALL
refrescar `GRILLA_ARCHIVOS` y limpiar la selección.

#### Scenario: Alta exitosa
- **WHEN** el usuario selecciona un PDF, escribe una observación y pulsa `SUBIR_ARCHIVO`
- **THEN** se inserta una fila en `ARCHIVOS_COMP_PROVEEDORES` con `RUTA` = `Files/attachments/.../<nombre>.pdf` sin texto adicional, la fila aparece en `GRILLA_ARCHIVOS` y `inputFileToLoad` y `observaciones_archivo` quedan vacíos

#### Scenario: Distintos tipos de archivo
- **WHEN** el usuario sube una imagen y luego un XML al mismo comprobante
- **THEN** ambos quedan registrados y cada uno conserva su extensión en `RUTA`

#### Scenario: Subir sin archivo seleccionado
- **WHEN** el usuario pulsa `SUBIR_ARCHIVO` sin archivo seleccionado (incluso después de haber subido otro)
- **THEN** el sistema avisa con `BSAlert` que debe seleccionar un archivo y no sube ni registra nada

#### Scenario: Error al registrar
- **WHEN** la subida o `guardarArchivoCompProv` fallan
- **THEN** el usuario ve el error con `BSAlert` y la grilla no muestra un adjunto inexistente

### Requirement: Ver y descargar adjunto
La lupa de una fila de `GRILLA_ARCHIVOS` SHALL abrir ese archivo en una pestaña nueva y el botón de
descarga SHALL descargar ese mismo archivo, ambos con la URL completa del servidor de archivos
(`WebapiJKMT.webservice` + `RUTA`). El archivo descargado SHALL conservar el nombre y la extensión con que
quedó guardado en el servidor.

#### Scenario: Ver adjunto
- **WHEN** el usuario pulsa la lupa de la segunda fila
- **THEN** se abre en una pestaña nueva el archivo de la segunda fila

#### Scenario: Descargar adjunto
- **WHEN** el usuario pulsa descargar en una fila cuya `RUTA` es `Files/attachments/telemedicina/ABC.pdf`
- **THEN** se descarga `ABC.pdf` desde el servidor de archivos, con contenido válido

### Requirement: Quitar adjunto
El botón eliminar de una fila SHALL pedir confirmación y, si se confirma, borrar solo ese registro con
`eliminarArchivoCompProv` (`PROC_ELIMINAR_ARCHIVO_COMP_PROV`) y refrescar `GRILLA_ARCHIVOS`. Si se cancela,
el modal `ARCHIVOS_ADJUNTOS` SHALL seguir visible sin cambios.

#### Scenario: Quitar uno de varios
- **WHEN** el usuario confirma la eliminación de una de tres filas
- **THEN** se borra solo ese `COD_ARCHIVO_COMP_PROVEEDOR` y la grilla muestra las otras dos

#### Scenario: Quitar el último
- **WHEN** el usuario confirma la eliminación del único adjunto
- **THEN** `GRILLA_ARCHIVOS` queda vacía

#### Scenario: Cancelar la eliminación
- **WHEN** el usuario pulsa eliminar y cancela la confirmación
- **THEN** no se borra nada y el modal `ARCHIVOS_ADJUNTOS` sigue visible

### Requirement: Estado limpio al cerrar el modal
Al cerrar `ARCHIVOS_ADJUNTOS` con `ACEPTAR` o `CANCELAR`, el sistema SHALL descartar el archivo leído, la
observación y las filas de la grilla, para que no se arrastren al próximo comprobante.

#### Scenario: Cancelar con archivo seleccionado
- **WHEN** el usuario selecciona un archivo, pulsa `CANCELAR` y abre los adjuntos de otro comprobante
- **THEN** no hay archivo seleccionado y pulsar `SUBIR_ARCHIVO` avisa que falta seleccionarlo
