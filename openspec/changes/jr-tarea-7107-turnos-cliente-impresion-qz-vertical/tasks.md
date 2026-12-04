# Tasks

## 1. Preparación

- [ ] 1.1 Leer en frío `JK3-ADA/Forms/100385072-turnos_cliente/form.json` y `eventos/100385072-FORM_SCRIPTS.js` y guardar en `openspec/changes/jr-tarea-7107-turnos-cliente-impresion-qz-vertical/estado-previo.md` el `RESPONSIVE` de `CONTROL_FORM_100382006` / `CONTROL_FORM_100382003`, el `TEXTO` de `CONTROL_FORM_100381990` y de `CONTROL_FORM_100382779`, y el `FORM_SCRIPTS` completo. Se verifica con el archivo creado y su contenido completo.

## 2. Impresión QZ Tray

- [ ] 2.1 Reescribir completo `eventos/100385072-FORM_SCRIPTS.js` (edición directa del evento existente) según design.md Decisión 1: agregar arriba `CERTIFICADO`, `LLAVE_PRIVADA`, `qz.security.*`, `pad` y `toHex` copiados de `eventos/100385071-FORM_SCRIPTS.js` de `turnos_inicio`; dejar `tipoB` y `generarTurno` sin cambios; comentar la `ImprimirT` Zebra con su encabezado de reemplazo; agregar la nueva `ImprimirT` QZ (`POS-80C`, ESC/POS, `.then` -> `location.href = "/abm/turnos_inicio"`, `.catch` -> `BSAlert` con `NRO_TICKET`). Se verifica releyendo en frío el `.js`: `generarTurno` idéntico al original, bloques copiados idénticos a los de `turnos_inicio` y una sola `ImprimirT` activa.
- [ ] 2.2 `modificar_control` sobre `CONTROL_FORM_100382779`: `TEXTO` = `<img>` del logo original + `<script>` de `qz-tray@2.2.4` y `jsrsasign@11.1.0` (design.md Decisión 2), sin los de BrowserPrint/DevDemo. Si la tool falla por `PROC_UPD_PROC_SIST_CONT_TEXTO_U`, dejar el `TEXTO` en un archivo para pegar desde el IDE de JK3 y esperar la confirmación del desarrollador. Se verifica con la respuesta de la tool o con la confirmación.

## 3. Layout y CSS vertical

- [ ] 3.1 `modificar_control` sobre `CONTROL_FORM_100382006`: `RESPONSIVE` = `col-md-12 col-xl-3`. Se verifica con la respuesta exitosa de la tool.
- [ ] 3.2 `modificar_control` sobre `CONTROL_FORM_100382003`: `RESPONSIVE` = `col-md-12 col-xl-6`. Se verifica con la respuesta exitosa de la tool.
- [ ] 3.3 `modificar_control` sobre `CONTROL_FORM_100381990`: `TEXTO` = `TEXTO` original + bloque `@media (orientation: portrait)` de design.md Decisión 4. Ante el mismo error que 2.2, el mismo procedimiento. Se verifica con la respuesta de la tool o con la confirmación.

## 4. Compilación y verificación

- [ ] 4.1 `compilar_y_previsualizar` (formId 100385072) y esperar `exitoso: true`.
- [ ] 4.2 Verificación en frío de `form.json`: `RESPONSIVE` nuevos en 100382006 y 100382003; `TEXTO` de 100381990 = original + `@media`; `TEXTO` de 100382779 con el logo y los dos `<script>` de CDN (sin contar los `\r\n` del IDE).
- [ ] 4.3 Verificación en frío de `form.html`: clases nuevas en los `div` de 100382006 y 100382003, `@media` presente, `<script>` de `qz-tray` y `jsrsasign` presentes y sin `BrowserPrint.js`; confirmar que esos `<script>` quedan antes del punto donde se inyecta `FORM_SCRIPTS`. Si no, aplicar la alternativa de design.md Decisión 2 (inicializar `qz.security` desde `FORM_ONLOAD`), recompilar y reverificar.

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): `turnos_cliente` está en `playwright/formularios.json`. Correr `npm test -- -g "turnos_cliente" --project=DESARROLLO` y verificar que pase. Ojo: el ritual genérico tipea en `txtNroDoc`, que es un campo de texto, así que debería encontrar al menos un control. Si falla por algo ajeno al change, reportarlo sin marcar.
- [ ] 5.2 Verificación manual de impresión (el desarrollador, en la estación con QZ Tray y `POS-80C`): sacar un turno de cliente desde `turnos_cliente`; el ticket sale igual que el de `turnos_inicio` y la pantalla vuelve a `turnos_inicio`.
- [ ] 5.3 Verificación manual del error (el desarrollador): con QZ Tray cerrado, sacar un turno; aparece un `BSAlert` con el error y el número de turno, y la pantalla se queda en `turnos_cliente`.
- [ ] 5.4 Verificación manual en vertical 1080x1920 (el desarrollador): logo y ATRÁS arriba, teclado debajo de a 3 por fila, todo visible sin scroll; la botonera del modal de a 2 por fila.
- [ ] 5.5 Verificación manual en horizontal 1920x1080 (el desarrollador): igual que antes del cambio.

## Workflow follow-up

- Archivar con `jkmate-archive` una vez confirmadas las verificaciones manuales.
- Enviar `turnos_cliente` a la central (`jkmate-form-checkout`) cuando esté terminado también el texto blanco de la tarea #7107.
