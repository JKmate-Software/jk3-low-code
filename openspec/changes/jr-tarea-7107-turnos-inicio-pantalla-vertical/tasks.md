# Tasks

## 1. Preparación

- [ ] 1.1 Leer en frío `JK3-ADA/Forms/100385071-turnos_inicio/form.json` y guardar el `TEXTO` actual de `CONTROL_FORM_100381983` y el `RESPONSIVE` de `CONTROL_FORM_100382777` / `CONTROL_FORM_100382778` en `openspec/changes/jr-tarea-7107-turnos-inicio-pantalla-vertical/estado-previo.md` (base del rollback). Se verifica con el archivo creado y con el `TEXTO` copiado completo.
- [ ] 1.2 Confirmar la versión de Bootstrap que carga la plantilla 10008 (HTML renderizado o vista previa) y elegir `col-xl-*` (BS4/5) o `col-lg-*` (BS3). Se verifica dejando la versión encontrada y la clase elegida anotadas en `estado-previo.md`.

## 2. Layout por RESPONSIVE

- [ ] 2.1 `modificar_control` sobre `CONTROL_FORM_100382777`: `RESPONSIVE` = `col-md-12 col-xl-7` (o `col-lg-7` según 1.2). Se verifica con la respuesta exitosa de la tool.
- [ ] 2.2 `modificar_control` sobre `CONTROL_FORM_100382778`: `RESPONSIVE` = `col-md-12 col-xl-5` (o `col-lg-5` según 1.2). Se verifica con la respuesta exitosa de la tool.

## 3. CSS vertical

- [ ] 3.1 `modificar_control` sobre `CONTROL_FORM_100381983`: `TEXTO` = `TEXTO` original de 1.1 + bloque `<style>@media (orientation: portrait) {...}</style>` según design.md Decisión 2 (imagen acotada, `.btn-turno` a ancho completo y más grande, `.modal-dialog` más ancho, `.botonm` de 2 por fila). Se verifica con la respuesta exitosa de la tool.

## 4. Compilación y verificación

- [ ] 4.1 `compilar_y_previsualizar` (formId 100385071) y esperar `exitoso: true`.
- [ ] 4.2 Verificación en frío de `form.json`: `CONTROL_FORM_100382777` y `CONTROL_FORM_100382778` con el `RESPONSIVE` nuevo, y `TEXTO` de `CONTROL_FORM_100381983` que contenga íntegro el original de 1.1 más el bloque `@media`.
- [ ] 4.3 Verificación en frío de `form.html`: los `div` de 100382777 y 100382778 con las clases nuevas, el bloque `@media (orientation: portrait)` presente, y los `<script>` de qz-tray / jsrsasign y el logo intactos.

## 5. Testing

- [ ] 5.1 Testing automatizado (Playwright): `turnos_inicio` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`) sin spec nuevo. Correr `npm test -- -g "turnos_inicio"` y verificar que pase.
- [ ] 5.2 Verificación manual en vertical 1080x1920 (el desarrollador, con captura o descripción explícita): imagen arriba y botonera debajo, a ancho completo; logo, imagen y 3 botones visibles sin scroll; botones grandes y legibles; un toque en CLIENTE EXISTENTE genera e imprime el turno.
- [ ] 5.3 Verificación manual del modal en vertical (el desarrollador): con un tipo que tenga subtipos (`Get_Tipos_Turnos_Det` con resultados), la botonera `.botonm` de `DIVTIPOS` se ve de a 2 por fila y sin desbordar `MODBOT`.
- [ ] 5.4 Verificación manual en horizontal 1920x1080 (el desarrollador): imagen y botonera lado a lado, con los mismos tamaños que antes del cambio.

## Workflow follow-up

- Archivar el change con `jkmate-archive` una vez confirmada la verificación manual.
- Enviar `turnos_inicio` a la central (`jkmate-form-checkout`) cuando termine también el resto del trabajo pendiente en ese formulario (los avances previos y el texto blanco de la tarea #7107).
