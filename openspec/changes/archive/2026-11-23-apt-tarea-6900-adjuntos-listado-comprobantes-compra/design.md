# Design

## Context

Diagnóstico y motivación: ver `proposal.md`. Todo el flujo de adjuntos vive en
`eventos/1002011577-FORM_SCRIPTS.js` (l. 300-545) más los eventos de controles `INPUTFILETOLOAD_CHANGE`,
`SUBIR_ARCHIVO_CLICK`, `ACEPTAR_CLICK`, `CANCELAR_CLICK` y `CERRAR_MODAL_CLICK`, que solo llaman funciones.
La subida física usa `WebapiJKMT.llamada` → `archivos/recibirarchivobase64` (`FOLDER: "telemedicina"`), que
devuelve `URL` relativa (`Files/attachments/telemedicina/<HASH>.<ext>`). Ese mismo mecanismo y carpeta usan
los formularios de órdenes de compra que hoy cargan los 672 adjuntos existentes.

`eventos/1002011577-100201539-2-FORM_SCRIPTS.js` es otro script (grillas de empresas/sucursales), no se toca.

## Goals / Non-Goals

**Goals:** que agregar, ver, descargar y quitar funcionen con los objetos de BD existentes, y que el modal no
arrastre estado entre comprobantes.

**Non-Goals:** guardar el nombre original del archivo; mover los archivos a otra carpeta que
`telemedicina`; limpiar archivos huérfanos ya subidos al servidor; límite de tamaño propio (rige el del
servidor); tocar los otros formularios que usan la tabla.

## Decisions

1. **Reutilizar `guardarArchivoCompProv` / `eliminarArchivoCompProv`** en vez de crear webservices con los
   nombres que el JS esperaba. Exponen los mismos SPs con los mismos parámetros (`COD_COMPROBANTE_PROVEEDOR`,
   `RUTA`, `OBSERVACIONES`, `COD_USUARIO` / `COD_ARCHIVO_COMP_PROVEEDOR`, verificados en
   `PARAMS_METODOS_WEBSERV`) y ya existen en producción, así que el pase no requiere alta de webservices.
   Alternativa descartada: `crear_webservice_desde_procedure` generaría `PROC_GUARDAR_ARCHIVO_COMP_PROV`, un
   tercer webservice sobre el mismo SP.
2. **`RUTA` = `resultado.URL`** tal cual, sin `&<cod>_<nombre>`. Mantiene un único formato en la tabla y hace
   innecesario el `split("&amp;")` al leer (se puede dejar defensivo, no rompe). Decisión del desarrollador:
   el nombre descargado es el del servidor.
3. **Descarga**: `href = WebapiJKMT.webservice + "/" + RUTA`, mismo armado que la lupa; `download` = último
   tramo de `RUTA` (no depender del literal `telemedicina`). Ver y descargar usan la fila ya cargada en
   `GRILLA_ARCHIVOS` (`FuncionesGrillas.data`) en lugar de volver a consultar el webservice por índice.
4. **Grilla**: `inicializarGrillaArchivosAdjuntos` siempre hace `limpiarGrilla` antes de llenar, y vacía si
   no hay filas.
5. **Selección**: `limpiarModal` también resetea `contenidoarchivo`, `nombrearchivo` y `extensionarchivo`;
   `enviarArchivoAdjunto` valida que haya archivo y contenido leído antes de llamar a `WebapiJKMT.llamada`
   (si la lectura no terminó, `BSAlert` pidiendo reintentar). `subirArchivoAdjunto` toma el nombre del
   archivo de `nombrearchivo` en vez de `substring(12)` sobre `C:\fakepath\`.
6. **Cierre por la X** del modal: se engancha `hidden.bs.modal` de `#ARCHIVOS_ADJUNTOS` a `limpiarModal`
   (con `.off().on()` en la función de apertura para no duplicar el handler), salvo cuando el cierre es
   transitorio (confirmación de borrado, modal `MODAL_ARCHIVO`).
7. **Errores**: `callbackError` con `BSAlert` en todas las llamadas; `RESULTADO != 1` de los SPs (no traen
   `MENSAJE_ERROR`) se informa con un mensaje genérico. El refresco de la grilla tras guardar se hace en el
   callback de éxito, no después de la llamada.
8. **Borrado**: el modal se oculta para mostrar `BSConfirm` y se vuelve a mostrar tanto al confirmar como al
   cancelar (callback de cancelación de `BSConfirm`; si la firma no lo admite, no ocultar el modal).

## Risks / Trade-offs

- [Firma de `BSConfirm` sin callback de cancelación] → verificar en runtime; alternativa: no ocultar el modal.
- [`WebapiJKMT.webservice` distinto del host de archivos en algún entorno] → es el mismo armado que la lupa,
  que hoy funciona; se prueba en DESARROLLO con Claude in Chrome.
- [Archivo subido y registro fallido deja huérfano en el servidor] → se acepta; se avisa al usuario.

## Migration Plan

Solo JS + dos links de webservices. En el pase a producción viajan el formulario y su
`dependencias.json`; los webservices ya existen allí. Rollback: versión anterior del evento
(`COD_MODIFICACION` previo).
