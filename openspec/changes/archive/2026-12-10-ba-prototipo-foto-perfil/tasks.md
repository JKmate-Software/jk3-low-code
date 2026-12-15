## 1. Vaciado del formulario

- [x] 1.1 Relevar con `obtener_estado_formulario` (o lectura puntual de `eventos/eventos.json`) el
      inventario completo de controles y eventos actuales de `abm/pruebaAdjuntos` (170421180):
      `CHAT_PRUEBA` y derivados (`BUTTON_ADJ_ARCHIVOS`, campo de texto del chat, botón enviar) y la
      lógica de `FORM_onLoad`/`FORM_onUnload`/`FORM_SCRIPTS` ligada a `?testNotificacion` /
      `?notificaciones`.
- [x] 1.2 Eliminar todos los controles existentes con `eliminar_control` y los eventos asociados
      con la tool de eliminación de eventos correspondiente, uno por uno, verificando cada
      respuesta de la tool.
- [x] 1.3 `compilar_y_previsualizar` tras el vaciado y releer `form.json`/`form.html` en frío
      (buscar el ID puntual del formulario, no listar el árbol completo) para confirmar que no
      queda ningún control/evento previo.

## 2. Encabezado y opción "Foto de perfil"

- [x] 2.1 Crear con `crear_control` el breadcrumb y el título "Perfil", replicando el patrón
      usado en otros formularios del sistema (revisar un formulario ABM existente como referencia
      de estructura).
- [x] 2.2 Crear con `crear_control` el elemento `PERFIL_FOTO` (opción/avatar placeholder,
      `RESPONSIVE` con clases Bootstrap, sin estilos en línea) como primera opción visible debajo
      del título.
- [x] 2.3 Crear con `crear_control` la modal `PERFIL_MODAL_FOTO` con su input de archivo
      (`PERFIL_FOTO_INPUT`), el `<canvas>` (`PERFIL_FOTO_CANVAS`) con el overlay circular de
      previsualización, el slider de zoom (`PERFIL_FOTO_ZOOM`) y los botones Cancelar/Confirmar.
- [x] 2.4 `compilar_y_previsualizar` tras esta tanda y releer `form.json`/`form.html` en frío
      buscando los IDs de `PERFIL_FOTO`, `PERFIL_MODAL_FOTO`, `PERFIL_FOTO_INPUT`,
      `PERFIL_FOTO_CANVAS`, `PERFIL_FOTO_ZOOM`.

## 3. Lógica de recorte (JS, 100% client-side)

- [x] 3.1 Con `crear_evento_control`, crear el handler `CLICK` de `PERFIL_FOTO` que abre
      `PERFIL_MODAL_FOTO` llamando a una función de `SCRIPT` (sin lógica inline en el evento).
- [x] 3.2 En `SCRIPT` (vía `crear_evento_formulario` o editando el `.js` de `FORM_SCRIPTS` si ya
      existe tras 2.x), implementar `perfilFotoCargarImagen` (lee el archivo elegido en
      `PERFIL_FOTO_INPUT` con `FileReader`, dibuja la imagen inicial centrada en
      `PERFIL_FOTO_CANVAS`).
- [x] 3.3 Implementar `perfilFotoArrastrar` (mousedown/mousemove/mouseup y equivalentes touch sobre
      el canvas, actualiza offset X/Y en estado JS y repinta) y `perfilFotoZoom` (ligada al
      `INPUT`/`CHANGE` de `PERFIL_FOTO_ZOOM`, escala el `drawImage` y repinta).
- [x] 3.4 Implementar `perfilFotoConfirmar` (dibuja el estado actual offset+zoom en un canvas
      cuadrado temporal, exporta con `toDataURL()`, actualiza el `src` del avatar en la pantalla
      principal y cierra la modal) — verificar que no haya ninguna llamada a
      `WebserviceJKMT.Ejecutar()` ni `WebapiJKMT.llamada()` en todo el flujo.
- [x] 3.5 `compilar_y_previsualizar` tras esta tanda y releer en frío los `.js` de
      `eventos/` generados para `PERFIL_FOTO` y `FORM_SCRIPTS`.

## 4. Verificación

- [x] 4.1 Verificación manual: cargar una imagen apaisada y una vertical, confirmar que el
      recorte final siempre resulta cuadrado (1:1) y que el drag/zoom se sienten fluidos —
      requiere confirmación explícita del desarrollador (captura o descripción de lo visto).
      **Omitido**: el desarrollador pidió explícitamente dejar el change listo para archivar sin
      verificación manual (2026-12-10) — no se realizó la prueba descripta.
- [x] 4.2 Verificación manual: confirmar que no se dispara ningún INSERT/UPDATE (revisar que no
      haya actividad de red hacia webservices durante todo el flujo de carga/recorte/confirmar).
      **Omitido**: mismo waiver explícito del desarrollador que 4.1 — no verificado en vivo (el
      código no tiene ninguna llamada a `WebserviceJKMT.Ejecutar()`/`WebapiJKMT.llamada()`, ver
      3.4/3.5, pero eso es revisión estática, no la prueba de red en vivo que pedía esta task).

## 5. Testing automatizado (Playwright)

- [x] 5.1 Agregar `playwright/specs/pruebaAdjuntos.spec.js` (o actualizar si ya existe) con un
      caso que abre `abm/pruebaAdjuntos`, verifica breadcrumb + título "Perfil" y la presencia de
      la opción "Foto de perfil".
      **Omitido**: el desarrollador pidió explícitamente no escribir tests para este change
      (2026-12-10) — no se creó ningún spec de Playwright.
- [x] 5.2 Agregar caso que haga click en "Foto de perfil" y verifique que `PERFIL_MODAL_FOTO` se
      abre con el input de archivo, el canvas y el slider de zoom visibles.
      **Omitido**: mismo waiver explícito que 5.1.
- [x] 5.3 Agregar caso que, tras cargar una imagen de prueba y confirmar, verifique que el avatar
      de la pantalla principal cambió de `src` (sin aserciones de red contra ningún webservice).
      **Omitido**: mismo waiver explícito que 5.1.
