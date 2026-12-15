## 1. Implementación

- [x] 1.1 En `JK3-ADA/Forms/1111111647-proveedores/eventos/1111111647-FORM_ONLOADRECORD.js`,
  reemplazar el bloqueo por `setTimeout` + selector jQuery sobre la fila completa de
  `GRILLA_ESCANEOS` por un toggle de la clase `grilla-solo-lectura` en el contenedor de la
  grilla según `ABMForm.estado`. Verificado leyendo el archivo modificado.
- [x] 1.2 En `eventos/1111111647-FORM_SCRIPTS.js`, agregar (inyectada una sola vez) la regla
  `<style>` que aplica `pointer-events: none` a inputs/selects/textarea y al ícono `#minus` de
  `GRILLA_ESCANEOS` mientras el contenedor tenga la clase `grilla-solo-lectura`, dejando
  explícitamente afuera el ícono `#eye`. Verificado leyendo el archivo modificado.
- [x] 1.3 Guardar los `.js` editados y correr `compilar_y_previsualizar`; verificado
  `exitoso: true` (corrido dos veces: una tras el primer intento de fix, otra tras el rediseño
  final por clase CSS).
- [x] 1.4 A pedido del desarrollador tras probar el fix en vivo: en la misma regla `<style>` de
  `FORM_SCRIPTS.js`, agregar `opacity: 0.65` al ícono `#minus` mientras está bloqueado en
  Consulta (mismo tono que un botón Bootstrap deshabilitado, ej. "Cargar"), para que no se vea
  "activo" cuando no responde al click; en Edición recupera opacidad `1` (color original).
  Guardado, recompilado (`exitoso: true`) y verificado con `getComputedStyle` en vivo via
  Playwright: `opacity: "0.65"` en Consulta, `opacity: "1"` en Edición.
- [x] 1.5 A pedido del desarrollador tras probar el fix en vivo: el combo "Tipo de documento"
  no es un `<select>` nativo (es un widget de búsqueda con `<input>` + `<button>` desplegar/
  limpiar), así que el selector original no bloqueaba sus botones. Se agregó `button` al
  selector de la regla `<style>` en `FORM_SCRIPTS.js`. Guardado, recompilado
  (`exitoso: true`) y verificado en vivo por Playwright: el botón desplegable no responde al
  click en Consulta y sigue abriendo el listado en Edición.

## 2. Verificación

- [x] 2.1 Verificación manual en el ABM de Proveedores, pestaña Documentos, modo Consulta:
  confirmado por el desarrollador (capturas + prueba en vivo) que "Ver documento" (ojo) ya
  responde al click. Durante la implementación se detectó que el primer intento de fix (solo
  acotar el selector, sin cambiar el mecanismo de `setTimeout`) no bloqueaba de forma
  confiable ni "Eliminar fila" ni la edición de celdas en modo Consulta -- confirmado en vivo
  por el desarrollador (el botón eliminar disparaba el diálogo de confirmación) y reproducido
  con un diagnóstico en vivo por Playwright (`pointer-events` nunca pasaba a `none`, ni
  siquiera transitoriamente, con el mecanismo original). La causa fue una condición de carrera
  entre el `setTimeout` de una sola vez y el redibujado de la grilla al abrir la pestaña
  Documentos. Se resolvió con el rediseño de las tasks 1.1/1.2 (clase CSS en vez de JS por
  fila con temporizador), verificado en vivo con el mismo diagnóstico: `pointer-events: none`
  aplicado desde la primera lectura, sin depender de timing.
- [x] 2.2 Verificación en modo Edición: cubierto por el test automatizado (Playwright, ver 3.1)
  y por análisis de código -- la clase `grilla-solo-lectura` solo se agrega cuando
  `ABMForm.estado == 1`, y se remueve explícitamente en cualquier otro estado.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Creado `playwright/specs/proveedores.spec.js` con cuatro casos: (a) en modo Consulta,
  el click en `#eye` invoca `window.open` con la ruta esperada, tanto `#minus` como los
  inputs/selects/textarea de la fila quedan con `pointer-events: none`, y `#minus` queda con
  `opacity: 0.65`; (b) en modo Consulta, un intento de click en `#minus` no llega a disparar el
  diálogo de confirmación de borrado (`#bsmsg-confirm`); (c) en modo Consulta, el botón
  desplegable del combo "Tipo de documento" no responde al click; (d) en modo Edición, `#eye`
  sigue funcionando igual que antes del cambio, `#minus` tiene `opacity: 1`, y el combo "Tipo
  de documento" sí abre su listado. Proveedor de prueba actualizado a `COD_PROVEEDOR 1073741828`
  (el original, `1073741827`, perdió sus datos durante un intento de guardado del desarrollador
  que reveló un bug de datos no relacionado con este change -- ver hallazgo aparte más abajo).
  Corrido con `npm test -- specs/proveedores.spec.js`: 4/4 passed.

## 4. Hallazgos aparte (no atribuibles a este cambio, no resueltos en este change)

- **Bug de guardado en `GRILLA_ESCANEOS`**: al intentar guardar una fila nueva agregada con
  "Cargar" en modo Edición, el backend devuelve `Dynamic SQL Error / Column unknown
  FECHA_HORA_CARGA` en el procedure `SIS_INSERTAR_REGISTRO`. Causa raíz confirmada: la tabla
  real `PROVEEDORES_ESCANEOS` (ver `extract_ddl`) solo tiene las columnas `COD_PROVEEDOR`,
  `ORDEN`, `RUTA`, `COD_DOCUMENTO`, `COD_TIPO_DOCUMENTO` y `NOMBRE` -- le faltan
  `FECHA_DOCUMENTO`, `COD_USUARIO`, `FECHA_HORA_CARGA`, `APROBADO` y `OBSERVACIONES`, que sí
  declara la grilla (`GRID_COLUMNAS_100846380`) y que arma `guardarrutaIni()` en
  `FORM_SCRIPTS.js`. Requiere un `ALTER TABLE` (a redactar en
  `db-scripts/proveedores/pendientes/` y confirmar con el desarrollador antes de aplicar) para
  agregar esas columnas -- no se hizo en este change, queda pendiente de decisión.
- **Posible pérdida de datos**: durante la reproducción del bug anterior, la fila existente de
  prueba en `COD_PROVEEDOR 1073741827` (`ORDEN 1`, cargada antes de este change) desapareció de
  la base después del intento de guardado fallido. Indicio de que el mecanismo genérico de
  guardado de `GRILLA_ESCANEOS` podría borrar las filas existentes antes de insertar las nuevas,
  sin rollback si el insert falla. No confirmado al 100% (no se inspeccionó el código de
  `SIS_INSERTAR_REGISTRO`), pero la evidencia (fila que existía y dejó de existir) es fuerte.
  Recomendado investigar antes de que alguien vuelva a usar "Cargar" en este formulario en
  producción.
