## 1. Estructura (HTMLBOX)

- [x] 1.1 Con `modificar_control` sobre `CONTROL_FORM_10001873` (propiedad `TEXTO`, enviando el HTML completo
  actual con los cambios): corregir "Eliger imagen existente" a "Elegir imagen existente", agregar dentro de esa
  opción la leyenda "Formatos permitidos: PNG, JPG o BMP" (en el `label.vc` que hoy está vacío) y agregar
  `accept=".png,.jpg,.jpeg,.bmp"` al `input#fotoarchivo`. Verificar: la respuesta de la tool es exitosa y el resto
  del HTML/CSS no cambió (comparar contra el `TEXTO` original de `form.json`).
- [x] 1.2 Con `modificar_control` sobre `CONTROL_FORM_10001875` (propiedad `TEXTO`, HTML completo): cambiar
  `canvas.toDataURL('image/webp')` por `canvas.toDataURL('image/png')` en `screenshotButton.onclick`.
  Verificar: la respuesta es exitosa y el resto del `<script>`/`<style>` está intacto.

## 2. Eventos (FORM_SCRIPTS)

- [x] 2.1 En `eventos/1000110206-FORM_SCRIPTS.js` (evento existente, se reescribe el archivo completo): agregar
  `obtenerBase64(dataUrl)` (substring desde la primera `,`) y `esImagenPermitida(file)` (MIME `image/png`,
  `image/jpeg`, `image/bmp`, `image/x-ms-bmp`, o la extensión `.png/.jpg/.jpeg/.bmp` si `type` viene vacío).
  Verificar: releer el archivo en frío y confirmar que siguen todas las funciones originales
  (`CargarDatosSistemaActual`, `abrirmodal`, `abrirventana`, `btnvolver`, `CargarImagenCliente`, `guardarfoto`,
  `EnviarFotoaBase`, el handler `change` y las llamadas iniciales `$("#titulo_form")`/`DATOSLOGIN()`).
- [x] 2.2 En `$("#fotoarchivo").change`: si `!esImagenPermitida(file)`, mostrar
  `BSAlert('Formato no permitido. Formatos permitidos: PNG, JPG o BMP')`, limpiar el input (`.val('')`) y salir sin
  llamar a `SetFotoCliente`. Reemplazar el `split('data:image/png;base64,')` por `obtenerBase64` (la línea vieja
  queda comentada con la fecha) y no llamar a `EnviarFotoaBase` si el base64 está vacío. Verificar con la relectura
  en frío del archivo.
- [x] 2.3 En `guardarfoto()`: usar `obtenerBase64` en lugar del `split` por prefijo PNG y no llamar a
  `EnviarFotoaBase` si el base64 está vacío. Verificar con la relectura en frío del archivo.

## 3. Compilación y verificación

- [x] 3.1 `compilar_y_previsualizar` del formulario `1000110206` y esperar `exitoso: true`.
- [x] 3.2 Lectura en frío: en `form.json`, buscar `CONTROL_FORM_10001873` (leyenda, "Elegir", `accept`) y
  `CONTROL_FORM_10001875` (`image/png`). En `form.html`, confirmar que `input#fotoarchivo` tiene el `accept` y
  que se ve la leyenda.

## 4. Testing automatizado (Playwright)

- [x] 4.1 ~~`cambiarfoto` ya está en `playwright/formularios.json`, así que el smoke genérico lo cubre y no hay spec
  que escribir. Correr `npm test -- -g "cambiarfoto"` y verificar que pasa (el formulario abre y sus controles
  responden).~~ **Anulada por el desarrollador (2026-11-05).** El smoke en DESARROLLO falla por errores de consola
  ajenos al change (`CallWebService is not defined`, desde `api/apiJKMT.js`, y `reCAPTCHA has already been rendered`).
  La validación queda a cargo de la verificación manual (grupo 5).

## 6. Pantalla de cargando (alcance agregado el 2026-11-05)

- [x] 6.1 Crear con `crear_control` un control "Pantalla de cargando" (`COD_TIPO_CONTROL` 38) en la raíz del
  formulario, con `ID` `spinnerFoto`. Verificar: la respuesta trae el `controlId` real.
- [x] 6.2 En `eventos/1000110206-FORM_SCRIPTS.js` (archivo completo): mostrar el spinner en el handler `change`
  después de validar el tipo (antes de `FileReader`) y en `guardarfoto()` antes de enviar. Ocultarlo en los
  callbacks de éxito y error de `CargarImagenCliente`, en el callback de error de `EnviarFotoaBase`, en el caso
  `RESULTADO === null` y en las salidas tempranas con base64 vacío. Verificar: releer en frío y confirmar que
  siguen todas las funciones originales; persistencia en `PROCESOS_SISTEMAS_EVENTOS`.
- [x] 6.3 `compilar_y_previsualizar` (`exitoso: true`) y releer en frío: el control aparece en `form.json` y su
  HTML en `form.html`, y el selector que usa el JS coincide con el HTML renderizado.

## 5. Verificación manual

Cada ítem necesita la confirmación del desarrollador, preferentemente con captura. Depende de un cliente logueado
(`COD_CLIENTE_LOGIN`) y de un archivo o cámara reales, que el smoke no cubre.

- [x] 5.1 Se ve la leyenda "Formatos permitidos: PNG, JPG o BMP" y la opción dice "Elegir imagen existente".
  (Confirmado por el desarrollador el 2026-11-05: "quedó perfecto".)
- [x] 5.2 Subir un JPG: la foto de perfil cambia y se mantiene al recargar el formulario. (Confirmado por el
  desarrollador el 2026-11-05.)
- [x] 5.3 Subir un PNG y un BMP: las dos fotos se guardan y se muestran. (Ambos confirmados por el desarrollador
  el 2026-11-05.)
- [x] 5.4 Elegir un archivo no admitido (por ejemplo `.gif` o `.pdf`, cambiando el filtro del diálogo): aparece el
  `BSAlert` y la foto anterior no cambia. (Confirmado por el desarrollador el 2026-11-05.)
- [ ] 5.5 Cámara: tomar una foto y presionar "Listo". La foto nueva se guarda y se muestra (requiere navegador con
  cámara y permiso). **Bloqueada (2026-11-05):** el desarrollador reporta que la cámara no funciona. Queda
  pendiente de validar con el cliente si la opción "Cámara" se mantiene (y se investiga la falla) o se elimina.
  No se archiva el change hasta resolverlo.
- [x] 5.6 Pantalla de cargando: al subir una imagen válida, el spinner aparece durante la demora y desaparece
  cuando se muestra la foto. Con un formato no admitido no aparece. (Confirmado por el desarrollador el
  2026-11-05 para subida de archivo; el caso de la cámara depende de la 5.5.)
