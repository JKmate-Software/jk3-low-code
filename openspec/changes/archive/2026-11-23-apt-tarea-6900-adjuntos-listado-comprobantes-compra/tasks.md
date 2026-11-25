# Tasks

Formulario: `JK3-ADA/Forms/1002011577-listado_comprobantes_compra/` (leer su `AGENTS.md` antes de tocar).
Sin scripts de BD: no hay nada en `db-scripts/listado_comprobantes_compra/`.

## 1. Dependencias

- [x] 1.1 Linkear `guardarArchivoCompProv` y `eliminarArchivoCompProv` con `linkear_webservice_formulario`
  (formId `1002011577`); verificar con `listar_webservices_del_formulario` que aparecen (16 en total) y que
  `dependencias/dependencias.json` los lista tras compilar.

## 2. JS de adjuntos (`eventos/1002011577-FORM_SCRIPTS.js`)

Editar el `.js` existente escribiendo el archivo completo y releyéndolo en frío contra el original (no debe
perderse código fuera de las funciones de adjuntos). Decisiones en `design.md`.

- [x] 2.1 `subirArchivoAdjunto`: usar `guardarArchivoCompProv` con `RUTA: resultado.URL` (sin `&...`), refrescar
  la grilla y limpiar en el callback de éxito, `BSAlert` ante error o `RESULTADO != 1`. Verificar: no queda
  ninguna referencia a `guardarArchivosComprobantesFormCompCompras` (grep).
- [x] 2.2 `eliminarArchivoAdjunto`: usar `eliminarArchivoCompProv`, mostrar de nuevo `ARCHIVOS_ADJUNTOS` al
  confirmar y al cancelar. Verificar: no queda referencia a `eliminarArchivosComprobantesFormCompCompras`.
- [x] 2.3 `enviarArchivoAdjunto`: validar archivo seleccionado y contenido leído antes de subir;
  `limpiarModal` resetea `contenidoarchivo`/`nombrearchivo`/`extensionarchivo`; nombre tomado de
  `nombrearchivo`. Verificar en el código que `SUBIR_ARCHIVO` sin selección no llega a `WebapiJKMT.llamada`.
- [x] 2.4 `inicializarGrillaArchivosAdjuntos`: `limpiarGrilla("GRILLA_ARCHIVOS")` siempre antes de llenar;
  `visualizarArchivoAdjunto`/`descargarArchivoAdjunto` usan la fila de la grilla y la URL
  `WebapiJKMT.webservice + "/" + RUTA`; `download` = último tramo de `RUTA`.
- [x] 2.5 Enganchar `hidden.bs.modal` de `#ARCHIVOS_ADJUNTOS` a `limpiarModal` sin duplicar handlers ni
  limpiar en los cierres transitorios (confirmación de borrado, `MODAL_ARCHIVO`).
- [x] 2.6 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.html` que el
  script compilado contiene `guardarArchivoCompProv`, `eliminarArchivoCompProv` y no los nombres viejos.
  _Nota (apply): `form.html` de este formulario no embebe los eventos (tampoco traía los nombres viejos);
  se verificó la versión persistida vía VFS: `FORM_SCRIPTS` COD_MODIFICACION 4 e `INPUTFILETOLOAD_CHANGE`
  COD_MODIFICACION 2 contienen los nombres nuevos y ninguno viejo; `dependencias.json` lista ambos webservices._

## 3. Pruebas funcionales en DESARROLLO

- [x] 3.1 Testing con Claude in Chrome (formulario en DESARROLLO, un comprobante de prueba sin adjuntos):
  agregar PDF, imagen y XML; ver y descargar cada uno (nombre/extensión y contenido correctos); quitar uno de
  varios, quitar el último, cancelar un borrado; subir sin archivo; cancelar con archivo seleccionado y abrir
  otro comprobante; abrir un comprobante sin adjuntos después de uno con adjuntos. Confirmar cada alta/baja con
  `SELECT` sobre `ARCHIVOS_COMP_PROVEEDORES` por `firebird-desarrollo` (RUTA sin `&`). Dejar evidencia (GIF o
  capturas) y borrar desde el propio formulario los adjuntos de prueba al terminar.
  _Resultado (2026-11-23, comprobantes 22906/22905): OK todos los escenarios. Altas PDF/XML/PNG (708-710,
  RUTA sin `&`), ver/descargar con URL `WebapiJKMT.webservice/...` HTTP 200 y contenido correcto, quitar 1
  de 3, quitar el último (grilla vacía), cancelar borrado (modal visible, 3 filas), subir sin archivo (también
  tras una subida), cancelar con archivo y abrir otro comprobante, cierre con la X. El listado no trajo filas
  con el usuario de prueba: el modal se abrió con `verArchivoAdjunto(<cod>)`, lo mismo que llama el botón de
  la fila. Un PNG de 67 bytes hizo fallar `recibirarchivobase64` (MimeDetective) y el error se mostró con
  `BSAlert` sin registrar nada. Adjuntos de prueba borrados desde el formulario (0 filas en la BD).
  Evidencia: GIF `t6900_adjuntos_listado_comprobantes_compra.gif` (descargas del navegador)._
- [x] 3.2 Verificación manual (desarrollador): subir un archivo grande (> 10 MB) y confirmar con captura o
  descripción qué pasa (límite del servidor, mensaje visible). No automatizable: depende de la configuración
  del servidor de archivos.
  _Descartada por el desarrollador (2026-11-23): no es necesaria para este change._

## 4. Testing automatizado (Playwright)

- [x] 4.1 `listado_comprobantes_compra` ya está en `playwright/formularios.json` (ritual smoke genérico): correr
  `npm test -- -g "listado_comprobantes_compra"` y verificar que pasa (carga sin errores de consola). No se
  escribe spec puntual: el flujo de adjuntos sube archivos reales al servidor y queda cubierto por 3.1.
  _Pendiente (2026-11-23): falla `La grilla #2 está visible pero no renderizó ninguna columna.` Es la tabla
  de pie (scrollFoot, sin `thead`) que DataTables genera para `GRILLA_EMPRESAS`: falso positivo de
  `helpers/smoke.js` (`verificarGrillas`), ajeno a este change._
  _Derivada por el desarrollador a la tarea #6902 (change aparte); no bloquea este change._

## Workflow follow-up

- Responder la tarea #6900 con el diagnóstico (proposal.md) y el resultado de las pruebas.
- Archivar con `jkmate-archive`.
