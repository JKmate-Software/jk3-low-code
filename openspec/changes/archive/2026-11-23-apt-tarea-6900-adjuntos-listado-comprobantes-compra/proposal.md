**Tarea JKmate:** #6900 -- Revisar adjuntos (agregar, ver, quitar) en listado de comprobantes de compra 1002011577

# Proposal

## Why

En `abm/listado_comprobantes_compra` (1002011577) no se puede agregar ni quitar adjuntos de un
comprobante de proveedor: el JS llama a los webservices `guardarArchivosComprobantesFormCompCompras` y
`eliminarArchivosComprobantesFormCompCompras`, que **no existen** ni en DESARROLLO ni en `tepic-prod`
(verificado en `METODOS_WEBSERVICES`). De los 672 registros de `ARCHIVOS_COMP_PROVEEDORES`, ninguno tiene
el formato de RUTA que arma este formulario (`URL&<cod>_<nombre>`): todos vienen de órdenes de compra /
nota de pedido. Ver y descargar sí leen datos, pero tienen defectos propios (ver "What Changes").

## What Changes

Diagnóstico por operación (evidencia en `eventos/1002011577-FORM_SCRIPTS.js`):

| Operación | Estado | Causa |
|---|---|---|
| Agregar | **No funciona** | `subirArchivoAdjunto` (l. 439) llama a `guardarArchivosComprobantesFormCompCompras`, inexistente. Además el archivo ya quedó subido al servidor por `WebapiJKMT.llamada` (archivo huérfano). |
| Quitar | **No funciona** | `eliminarArchivoAdjunto` (l. 461) llama a `eliminarArchivosComprobantesFormCompCompras`, inexistente. |
| Ver (lupa) | Funciona | `window.open(WebapiJKMT.webservice + "/" + RUTA)` con RUTA relativa (`Files/attachments/...`). |
| Descargar | Defectuoso | `descargarArchivoAdjunto` (l. 508) usa la RUTA relativa sin el prefijo `WebapiJKMT.webservice`: resuelve contra el host del formulario, no del servidor de archivos. |
| Grilla del modal | Defectuoso | `inicializarGrillaArchivosAdjuntos` (l. 397) no limpia la grilla si no hay adjuntos: al quitar el último, o al abrir un comprobante sin adjuntos tras cerrar el modal con la X, quedan filas de otro comprobante. |
| Selección de archivo | Defectuoso | `limpiarModal` no resetea `contenidoarchivo`/`extensionarchivo`: "Subir" sin archivo seleccionado reenvía el anterior; tampoco valida que la lectura (`FileReader`) haya terminado. |
| Quitar → cancelar | Defectuoso | El modal `ARCHIVOS_ADJUNTOS` se oculta antes del `BSConfirm` y no se vuelve a mostrar si el usuario cancela. |

Cambios:

- Agregar y quitar pasan a usar los webservices existentes `guardarArchivoCompProv` y
  `eliminarArchivoCompProv` (mismos SPs `PROC_GUARDAR_ARCHIVO_COMP_PROV` / `PROC_ELIMINAR_ARCHIVO_COMP_PROV`
  y mismos parámetros), linkeados al formulario.
- La RUTA se guarda como la URL devuelta por el servidor, igual que los otros formularios que escriben en
  la tabla. El archivo descargado conserva la extensión correcta y el nombre del servidor (decisión del
  desarrollador: no se guarda el nombre original).
- Descarga con la URL completa; grilla limpia cuando no hay adjuntos; validación de archivo seleccionado y
  leído antes de subir; reset del estado al cerrar/cancelar; reapertura del modal al cancelar el borrado;
  avisos de éxito/error visibles.

## Capabilities

### New Capabilities
- `listado_comprobantes_compra/adjuntos-comprobante`: agregar, ver, descargar y quitar archivos adjuntos de
  un comprobante de proveedor desde el listado de comprobantes de compra.

### Modified Capabilities
_(ninguna)_

## Impact

- **Formulario**: `JK3-ADA/Forms/1002011577-listado_comprobantes_compra/` — solo JS:
  `eventos/1002011577-FORM_SCRIPTS.js` (funciones de adjuntos) y, si hace falta,
  `eventos/1002011577-100201558-INPUTFILETOLOAD_CHANGE.js`. Sin cambios de controles.
- **Tools MCP**: `linkear_webservice_formulario` (×2) y `compilar_y_previsualizar`. Sin
  `crear_control`/`crear_evento_*`.
- **BD**: sin cambios de esquema ni de SPs; sin scripts en `db-scripts/`.
- **Dependencias** (`dependencias/dependencias.json`): se agregan `guardarArchivoCompProv` y
  `eliminarArchivoCompProv`.
- **Objetos existentes modificados**: ninguno (se reutilizan webservices sin cambiarlos). Consumidores
  actuales, solo como referencia (`JKMT_DONDE_SE_USA`): `guardarArchivoCompProv` → `abm/ordenescompra`,
  `abm/generar_orden_compra`, `abm/autorizacion_nota_pedido`; `eliminarArchivoCompProv` →
  `abm/generar_orden_compra`, `abm/autorizacion_nota_pedido`. No se ven afectados.
- **Datos**: los adjuntos cargados en este formulario quedan visibles también desde órdenes de compra y
  viceversa (misma tabla, mismo formato de RUTA), que es el comportamiento buscado.
