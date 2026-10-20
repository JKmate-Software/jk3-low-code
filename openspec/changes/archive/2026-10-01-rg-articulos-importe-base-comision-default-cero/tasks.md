## 1. Implementación

- [x] 1.1 Editar el evento existente `JK3-ADA/Forms/1111111731-articulos/eventos/1111111731-FORM_ONAFTERNEWRECORD.js`
  agregando `$("#IMPORTE_BASE_COMISION").val(0);` junto al default de `DIAS_HABILITADOS` (edición directa del
  `.js`, sin tools de estructura). Verificar releyendo el archivo que contiene ambas líneas.
- [x] 1.2 Ejecutar `compilar_y_previsualizar` del formulario `1111111731` y verificar `exitoso: true`; luego
  buscar `IMPORTE_BASE_COMISION` en una lectura fresca de `form.html` para confirmar que el evento compilado
  incluye el default.
- [x] 1.3 En `1111111731-FORM_SCRIPTS.js`, agregar `completarImporteBaseComision()` (si `IMPORTE_BASE_COMISION`
  está vacío lo pone en `0`), invocarla en `verificarCampos()` antes de las ramas por agrupación, y comentar
  (con fecha y tarea) las dos validaciones activas "Debe ingresar un importe base comisión." (`Bienes de cambio`
  y `Servicios`). Verificar con `node --check` y `compilar_y_previsualizar` con `exitoso: true`.

## 2. Testing automatizado (Playwright)

- [x] 2.1 El formulario `articulos` ya está en `playwright/formularios.json`: correr el smoke genérico con
  `npm test -- -g "articulos"` y verificar que pasa. No se requiere spec nuevo. Corrido el 2026-10-01 contra DESARROLLO con `npm test -- specs/_smoke.spec.js -g "1111111731-articulos " --project=DESARROLLO`: falla solo por avisos de consola de la plataforma (CKEditor 4.16.0 inseguro, Google Maps API cargada dos veces), ajenos al cambio; aceptado por el desarrollador.

## 3. Verificación manual (confirmada por el desarrollador el 2026-10-01)

- [x] 3.1 Contra DESARROLLO, abrir el ABM Artículos en alta y verificar que `IMPORTE_BASE_COMISION` muestra `0`;
  guardar un artículo de `Bienes de cambio` sin tocar el campo y confirmar que no aparece el `BSAlert`
  "Debe ingresar un importe base comisión." y que `ARTICULOS.IMPORTE_BASE_COMISION = 0` (vía `query_database`).
- [x] 3.2 En alta, borrar el `0` y guardar (probar al menos con una agrupación sin validación propia, p. ej.
  `PARCELAS`): verificar que se guarda sin `BSAlert` ni error de BD y que queda `ARTICULOS.IMPORTE_BASE_COMISION = 0`.
  Repetir borrando el valor en la modificación de un artículo existente.
- [x] 3.3 Abrir en modificación un artículo real de DESARROLLO con importe distinto de 0, y luego duplicarlo:
  verificar que en ambos casos se muestra el importe original y no `0` (riesgo de design.md). Si el duplicado lo
  pisa, ajustar 1.1 para setear `0` solo si el campo está vacío y repetir 1.2.
