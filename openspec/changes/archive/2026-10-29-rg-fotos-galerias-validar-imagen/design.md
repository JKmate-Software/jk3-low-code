## Context

Fotos Galerías carga una foto en tres pasos: elegir el archivo (`inputFileToLoad`, su `change` lee el
archivo a `contenidoarchivo` en base64), apretar `btnSubir` (`subirArchivo("ruta_imagen")`, llamada
asíncrona a `WebapiJKMT.llamada` → `archivos/recibirarchivobase64`) y apretar Guardar. Hoy:

- `FORM_ONBEFOREINSERTRECORD` / `FORM_ONBEFOREUPDATERECORD`: `verificarControlCombo(); return true;`.
  `verificarControlCombo()` quita el `name` de `select_galeria` si vale `0`, así que el insert llega sin
  `ID_GALERIA` y también falla en la base (`NOT NULL`).
- `subirArchivo()` solo define `completado` (no `error`) y no valida `resultado.URL`.
- El botón Guardar del ABM es `#boton-barra-guardar` (`api/cABMForm.js`).
- `WebapiJKMT.llamada` admite `error` (`api/cWebapiJKMT.js`): se invoca si el servidor responde con error o
  si la llamada AJAX falla.
- En DESARROLLO cada evento de formulario tiene 23 filas idénticas en `PROCESOS_SISTEMAS_EVENTOS`; la
  compilación usa la última versión (fuera de alcance depurarlas).

## Goals / Non-Goals

**Goals:** ver specs (`galerias_imagenes_mov/validacion-imagen`).

**Non-Goals:**
- Subida automática al elegir el archivo (se mantiene el botón Subir).
- Cambiar `FOLDER: "telemedicina"`, pasar `select_galeria` a SELECT AJAX (CTRL-01) o depurar eventos
  duplicados.
- Cambios en BD o en el CRM.

## Decisions

1. **Validación en una función de `FORM_SCRIPTS` (`validarAntesDeGuardar()`)**, llamada desde los dos
   `onBefore*`: los eventos solo llaman funciones (convención JS). Orden: primero galería, luego imagen; un
   solo mensaje por intento. `verificarControlCombo()` se deja de necesitar para el caso `0` (se corta
   antes), pero se mantiene la llamada para no cambiar comportamiento en otros casos.
   - Alternativa descartada: `REQUERIDO = 1` en los controles con `modificar_control`. Cambia estructura,
     y `ruta_imagen` se completa por código; el mensaje genérico no explica que falta apretar Subir.
2. **Deshabilitar con `.prop("disabled", true/false)`** sobre `#boton-barra-guardar` y `#btnSubir`, y
   rehabilitar en una función común llamada desde `completado` y `error`. Evita guardar mientras la subida
   está en curso.
3. **Validar `resultado.URL`** en `completado`: si viene vacío o no viene, se trata como error (aviso, sin
   tocar `ruta_imagen`/`miniatura`).
4. **Validar archivo elegido al Subir**: si `contenidoarchivo` está vacío, aviso y no se llama al servidor
   (hoy se mandaría `ARCHIVO` vacío).
5. Mensajes con `BSAlert`, nunca `alert()`. Textos: "Seleccioná una galería.", "Primero subí la imagen.",
   "Seleccioná una imagen para subir.", "No se pudo subir la imagen. Intentá de nuevo."

## Risks / Trade-offs

- [`#boton-barra-guardar` podría no existir o tener otro id en alguna versión del ABM] → `.prop` sobre un
  selector vacío no falla; la validación de `onBefore*` sigue cubriendo el guardado sin ruta.
- [En modificación, una foto vieja con ruta cargada no se ve afectada] → solo se exige ruta no vacía.
- [El `change` de `inputFileToLoad` lee el archivo de forma asíncrona; si se aprieta Subir antes de que
  termine, `contenidoarchivo` puede estar vacío] → la validación del punto 4 avisa en vez de subir vacío.
- [Eventos duplicados en `PROCESOS_SISTEMAS_EVENTOS`] → editar el `.js` crea una nueva versión; verificar
  tras compilar que `form.html` tenga el código nuevo.

## Migration Plan

Publicar el formulario a los clientes con el procedimiento habitual. Rollback: volver a escribir el código
anterior de los tres eventos (queda en `PROCESOS_SISTEMAS_EVENTOS`).
