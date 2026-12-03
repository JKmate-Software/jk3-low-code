## 1. Preparación

- [x] 1.1 Confirmar que `1002011568` sigue tomado en DESARROLLO (`JK3-ADA/Forms/1002011568-asignacion_procesos_usuarios/`
  existe) y copiar `eventos/1002011568-FORM_SCRIPTS.js` al scratchpad como respaldo; verificar que la copia tiene las
  326 líneas actuales.
- [x] 1.2 Armar el dato de prueba en DESARROLLO desde la propia ficha (no por SQL): un usuario con un mismo proceso en
  dos sucursales, una guardada con "Autoriza" y otra sin; verificar con `SELECT` por `firebird-desarrollo` sobre
  `ESTACIONES_PROCESO_EJECUTA` que quedó un 1 y un 0. Si la ficha no lo permite por el bug de la tarea 2.1, dejarlo
  para después de 2.1.
  Resuelto sin armar datos: DESARROLLO ya tiene casos mixtos (AARAUJO, proceso 1 "PRUEBA" con autoriza en 2 de 9
  sucursales; proceso 2 "Nota de pedido" en 1 de 8). El caso de más de 5 (4.4) se arma en esa task.

## 2. JS de `eventos/1002011568-FORM_SCRIPTS.js` (evento existente: edición del `.js` completo y relectura en frío)

- [x] 2.1 `obtenerDatosSelsGrilla`: leer `$("#id-checkbox-" + sels[i])` en lugar de `$("#id-checkbox-" + i)`, dejando
  la línea anterior comentada con fecha; verificar releyendo el archivo que solo cambió esa condición.
- [x] 2.2 `SeleccionarItemsEnGrilla`, rama `GRILLA_PROCESOS`: agrupar por `COD_PROCESO` (todas las filas con
  `AUTORIZA == 1`), `FuncionesGrillas.seleccionar` una vez por proceso y tildar `#id-checkbox-<index>` al final solo
  para los procesos con todas en 1 (design.md, decisión 2); comentar el bloque anterior con fecha. Verificar releyendo
  el archivo.
- [x] 2.3 `ActualizarGrillas`: dejar un único llamado a `SeleccionarItemsEnGrilla('GRILLA_PROCESOS', dataSet)`
  (comentar el segundo, por `AUTORIZA`) y, al final de la consulta con datos, llamar a `armarAvisoAutorizaMixto(dataSet)`.
  Verificar releyendo el archivo.
- [x] 2.4 Nueva función `armarAvisoAutorizaMixto(dataSet)` en el mismo `FORM_SCRIPTS`: agrupa por
  `COD_USUARIO` + `COD_PROCESO`, arma las líneas con plantilla `[MARCADOR]` + `.replace()` y los textos exactos del
  spec (lista de sucursales hasta 5; más de 5, solo la cantidad) y muestra un único `BSAlert` solo si hay casos
  mixtos. Nota: el guion largo "–" se escribe como `&ndash;` (la base guarda el JS en ISO8859_1, que no lo
  tiene; `BSAlert` lo renderiza como "–"). Verificar releyendo el archivo que los textos coinciden carácter a carácter con el spec, que usa `let`,
  jQuery y líneas ≤ 120.
- [x] 2.5 Releer en frío el `.js` completo contra la copia de 1.1: no falta código fuera de las funciones tocadas y lo
  reemplazado quedó comentado (no borrado).

## 3. Compilación

- [x] 3.1 `compilar_y_previsualizar(1002011568)` y verificar `exitoso: true`; releer en frío `form.json` y confirmar que
  los eventos `FORM_SCRIPTS` y `100201459` siguen declarados (no hay cambios estructurales).
  Resultado: `exitoso: true`; `FORM_SCRIPTS`/`FORM_ONLOAD`/`ACTUALIZAR_CLICK`/`GUARDAR_CLICK` en `form.json`; el script
  `100201459` es de columna (ORDEN 3, columna Autoriza) y figura en `eventos/eventos.json`.

## 4. Pruebas

- [x] 4.1 Confirmar en runtime qué `inicializarGrillaProcesos` gana (la del formulario o la del script del control
  `GRILLA_PROCESOS`): la columna "Autoriza" de `GRILLA_PROCESOS` muestra checkboxes con id `id-checkbox-<fila>`. Si
  gana la del control, parar y consultar al desarrollador antes de seguir.
  Resultado (Playwright ad hoc, 2026-12-02): gana la del formulario; la columna Autoriza tiene `id-checkbox-<fila>`.
  Observación: la grilla tiene 13 procesos y solo 10 checkboxes en el DOM (pagina de a 10); los procesos de la página 2
  no se pueden mostrar ni leer al guardar. Se resuelve en el grupo 6.
- [x] 4.2 Escenarios de "Check Autoriza al consultar" y "Aviso" del spec con el dato de 1.2: consultar solo por usuario
  (proceso seleccionado, check sin tildar, aviso con `marcado solo en <sucursal> (1 de 2 sucursales).`); consultar por
  usuario + sucursal con 1 (check tildado, sin aviso); consultar por usuario + sucursal con 0 (sin tildar, sin aviso).
  Resultado con AARAUJO: solo usuario → ningún check, aviso `PRUEBA: marcado solo en ADMINISTRACION, AYOLAS (2 de 9
  sucursales).` + `Nota de pedido: marcado solo en AYOLAS (1 de 8 sucursales).`; + AYOLAS → PRUEBA y Nota de pedido
  tildados, sin aviso; + SAN LORENZO → ninguno, sin aviso. Sin errores de JS.
- [x] 4.3 Escenarios de "Guardar Autoriza en el proceso tildado": con usuario + sucursal fijos, seleccionar dos procesos
  y tildar solo el de más abajo; guardar y verificar con `SELECT` por `firebird-desarrollo` que solo ese quedó con
  `AUTORIZA_AUTOMATICO = 1`.
  Hecho con AARAUJO @ AYOLAS: tildado solo "Remision orden compra" (4.ª fila) → `obtenerDatosSelsGrilla` devolvió [7] y
  la base quedó con 1 solo en el proceso 7; restaurado después (1 y 2 en 1). La variante con el buscador pasa a 6.5.
- [x] 4.4 Escenario "Más de 5 sucursales marcadas": con el usuario de prueba en 8 sucursales (6 con 1), consultar solo
  por usuario y verificar la línea `marcado en 6 de 8 sucursales.`. Restaurar el dato de prueba al terminar.
  Hecho sin grabar datos: `armarAvisoAutorizaMixto` con un dataset simulado de 8 sucursales (6 en 1) en la ficha real →
  `- AARAUJO &ndash; PRUEBA: marcado en 6 de 8 sucursales.`

## 5. Cierre

- [x] 5.1 Enviar el formulario a la central con `jkmate-form-checkout` (operación "Enviar", con su confirmación) y
  verificar que la carpeta deja de estar en `JK3-ADA/Forms/`.
  Hecho 2026-12-02: enviado y liberado en central y local, sin dependencias tomadas; enviado con 4.3 (buscador) y la
  verificación visual del aviso pendientes, a pedido del desarrollador.
- [x] 5.2 Dejar anotado en el change que el pase a Plenitud va con el próximo despliegue (mismo bug en plenitud-prod).
  Anotado: pasar a Plenitud el evento `FORM_SCRIPTS` de 1002011568 (versión con `armarAvisoAutorizaMixto`) en el próximo
  despliegue; plenitud-prod tiene la versión vieja con el bug (`$("#id-checkbox-"+i)`). El pase debe llevar la versión
  final del grupo 6 (estado en memoria), no la enviada en 5.1.

## 6. Paginado y buscador de `GRILLA_PROCESOS` (estado de "Autoriza" en memoria, design.md decisión 6)

- [x] 6.1 Volver a tomar `1002011568` con `jkmate-form-checkout` (con su confirmación) y copiar
  `eventos/1002011568-FORM_SCRIPTS.js` al scratchpad como respaldo; verificar que es la versión enviada en 5.1 (contiene
  `armarAvisoAutorizaMixto`).
  Hecho 2026-12-02: tomado de nuevo (SOLICITUD APROBADA); respaldo en el scratchpad igual a la versión enviada en 5.1.
- [x] 6.2 En `FORM_SCRIPTS`: mapa `COD_PROCESO → marcado`, evento `change` delegado sobre ids `^id-checkbox-\d+$` que lo
  actualiza, función que aplica el mapa a los checks visibles, y manejador `draw.autoriza` de la tabla de
  `GRILLA_PROCESOS` enganchado (con `off`/`on`) después de cada `llenarGrilla` de procesos. Verificar con
  
ode --check` y relectura en frío.
- [x] 6.3 Adaptar `SeleccionarItemsEnGrilla` (carga el mapa con el criterio "todas" y lo aplica), `obtenerDatosSelsGrilla`
  con `esAutoriza` (lee del mapa los procesos seleccionados) y `limpiarFormulario` (vacía el mapa); lo reemplazado queda
  comentado con fecha. Verificar con 
ode --check`, que no falta código respecto del respaldo de 6.1 y que la versión
  nueva llegó a la base (`PROCESOS_SISTEMAS_EVENTOS`, evento 1030 más reciente).
- [x] 6.4 `compilar_y_previsualizar(1002011568)` y verificar `exitoso: true`; releer en frío `form.json`.
  Resultado: `exitoso: true`; evento 1030 versión 173500 en la base (con `autorizaMarcado` y `draw.dt.autoriza`); sin
  código perdido respecto del respaldo (367 líneas originales presentes, sin cambios o comentadas).
- [x] 6.5 Pruebas en DESARROLLO (Playwright ad hoc, spec temporal que se borra al terminar), con los escenarios del
  requisito "Autoriza en cualquier página o filtrado por el buscador": proceso en la página 2 tildado al pasar de
  página; tildar en la página 2 y guardar desde la página 1; tildar, ocultar con el buscador y guardar; destildar en la
  página 2 y guardar. Verificar cada guardado con `SELECT` por `firebird-desarrollo` y restaurar los datos al terminar.
  Repetir los escenarios de 4.2 para confirmar que no cambiaron.
  Hecho 2026-12-02 con AARAUJO @ AYOLAS y el proceso 34 "Factura JK3" (fila 11, página 2), verificando con `SELECT`:
  tildar 34 en la página 2 y guardar desde la 1 → 34 en 1; consultar solo usuario → 34 tildado al pasar a la página 2;
  destildarlo en la página 2 y guardar → 34 en 0; tildar 4 y ocultarlo con el buscador ("Factura") → 4 en 1. Datos
  restaurados (1 y 2 en 1, 4/7/8 en 0, sin 34; 1@47 sin tocar). 4.2 repetido igual. Sin errores de JS; smoke OK.
- [x] 6.6 Enviar el formulario con `jkmate-form-checkout` (con su confirmación); el desarrollador lo pasa a plenitud-test
  y valida: HPOSADA solo usuario → página 2 con Orden Compra Masiva, Orden de compra, Remisión y Recepción tildados; y
  EUSME (guardar desde otra página y restaurar).
  Envío hecho 2026-12-02 (liberado en central y local, sin dependencias). Pendiente: pase a plenitud-test y validación
  del desarrollador.
  Validado 2026-12-02 en plenitud-test por el desarrollador: HPOSADA (página 2 tildada) y EUSME OK. Tras la prueba,
  EUSME quedó con 29/30/32/33 en sus 20 sucursales (29, 32 y 33 en 1; 30 en 0), distinto del estado inicial (30/32/33
  en BUENAVENTURA y RIONEGRO, todo en 0).

## Testing automatizado (Playwright)

`asignacion_procesos_usuarios` (1002011568) ya está en `playwright/formularios.json` (ritual smoke genérico, sin
`specPuntual`): se corre con 
pm test -- -g "asignacion_procesos_usuarios"` y verifica que la ficha carga sin errores
después del cambio. No se escribe spec puntual: los escenarios dependen de datos de estaciones armados a mano.

## Testing con Claude in Chrome

Para 4.2–4.4, si está disponible: ejercitar la ficha en la instancia de DESARROLLO (consultar, leer el aviso, guardar)
y contrastar con `SELECT` sobre `ESTACIONES_PROCESO_EJECUTA`. Complementa la verificación manual.

## Verificación manual

- Visual del aviso (`BSAlert`): saltos de línea correctos y texto legible. Requiere confirmación del desarrollador,
  preferentemente con captura.
  2026-12-02, plenitud-test: el desarrollador confirmó OK la consulta de HPOSADA (solo usuario, + MEDELLIN, + RIONEGRO) y el
  aviso con formato de cantidad (`marcado en 17 de 18 sucursales.`). Formato con lista confirmado OK con EUSME (tres líneas `marcado solo en RIONEGRO (1 de 2 sucursales).`).
  Con HPOSADA, en la página 2 de GRILLA_PROCESOS los procesos 29, 30, 32 y 33 aparecieron SIN tildar estando en 1:
  origina el grupo 6.

## 7. Indicador de carga al guardar (design.md decisión 7)

- [x] 7.1 Volver a tomar `1002011568` con `jkmate-form-checkout` (con su confirmación) y respaldar `FORM_SCRIPTS.js` y
  `100201465-GUARDAR_CLICK.js` en el scratchpad; verificar que `FORM_SCRIPTS` es la versión del grupo 6
  (contiene `autorizaMarcado`).
- [x] 7.2 Nueva función `guardarAsignaciones(...)` en `FORM_SCRIPTS` con la grabación actual (borrado + inserción,
  mensajes finales y `limpiarFormulario`), con `hideLoading()` en `finally` antes de los mensajes; `GUARDAR_CLICK` deja
  las validaciones, llama a `showLoading()` y a `setTimeout(guardarAsignaciones, 50)`, con el código movido comentado
  con fecha. Verificar con 
ode --check` de cada `.js`, relectura en frío, sin código perdido y versiones nuevas en
  la base.
- [x] 7.3 `compilar_y_previsualizar(1002011568)` y verificar `exitoso: true`; releer en frío `form.json`.
- [x] 7.4 Pruebas en DESARROLLO (Playwright ad hoc, spec temporal que se borra): guardar con datos válidos →
  `#loading-layer` visible durante la grabación y oculto al terminar, mensaje `Datos actualizados correctamente.`, y la
  base igual que antes del guardado (mismo conjunto, AARAUJO @ AYOLAS); guardar sin procesos → solo el mensaje de
  validación, sin capa. Repetir un escenario de 6.5 (tildar en la página 2 y guardar) y restaurar los datos.
  Hecho 2026-12-02 (eventos en base: FORM_SCRIPTS 173507, GUARDAR_CLICK 356078; compilación OK). Secuencia registrada al
  guardar: `showLoading` → borrado con `#loading-layer` visible y un cuadro ya dibujado → `hideLoading` → mensaje; capa
  oculta al final. Sin procesos: solo `Debe seleccionar al menos un proceso.`. Error simulado en el borrado: la capa
  se oculta y sale `Ocurrió un error al querer guardar los datos.`, sin grabar. Tildar 34 en la página 2 → 1; datos de
  AARAUJO restaurados. Smoke OK.
- [x] 7.5 ~~Enviar el formulario y validar el indicador en plenitud-test.~~ Reemplazada por el grupo 8: el desarrollador
  pidió usar el control "Pantalla de cargando" (tipo 38) en lugar de `showLoading()`; esta versión no se valida.
  Envío hecho 2026-12-02 (liberado en central y local, sin dependencias). Pendiente: pase a plenitud-test y validación.

## 8. Spinner con el control "Pantalla de cargando" (design.md decisión 7)

- [x] 8.1 Volver a tomar `1002011568` con `jkmate-form-checkout` (con su confirmación) y respaldar `FORM_SCRIPTS.js` y
  `100201465-GUARDAR_CLICK.js`; verificar que son las versiones del grupo 7 (contienen `guardarAsignaciones`).
- [x] 8.2 `crear_control` con `COD_TIPO_CONTROL` 38 ("Pantalla de cargando"), `ID` `spinner`, en la raíz del formulario,
  `RESPONSIVE` `col-md-12`, último orden.
- [x] 8.3 En `GUARDAR_CLICK` reemplazar `showLoading()` por `$("#spinner").show()` y en `guardarAsignaciones` (FORM_SCRIPTS)
  `hideLoading()` por `$("#spinner").hide()`, dejando lo anterior comentado con fecha. Verificar con `node --check`,
  relectura en frío, sin código perdido y versiones nuevas en la base.
- [x] 8.4 `compilar_y_previsualizar(1002011568)` y verificar `exitoso: true`; releer en frío `form.json` (control `spinner`
  tipo 38 en la raíz) y `form.html` (elemento con `id="spinner"` oculto por defecto).
- [x] 8.5 Pruebas en DESARROLLO (Playwright ad hoc, spec temporal que se borra): guardado válido con `#spinner` visible
  durante la grabación y oculto al terminar; sin procesos → sin spinner; error simulado → spinner oculto; tildar en la
  página 2 y guardar; restaurar los datos de AARAUJO; smoke OK.
  Hecho 2026-12-02: control `spinner` creado (1117412578, tipo 38, raíz, `col-md-12`; quedó ORDEN 7, no último, sin
  efecto porque es una capa `position: fixed` oculta por defecto). Compilación OK; `form.html` con `<div id="spinner"
  style="display: none; ... position: fixed ...">`. Guardado: `#spinner` visible durante el borrado (cuadro dibujado)
  y oculto al mostrar el mensaje, en éxito y con error simulado; sin procesos no aparece; página 2 OK; datos de
  AARAUJO restaurados; smoke OK. Una corrida de Playwright falló sin detalle y pasó al repetirla (transitorio).
- [x] 8.6 Enviar el formulario con `jkmate-form-checkout` (con su confirmación); el desarrollador lo pasa a plenitud-test
  (estructura + eventos, por el control nuevo) y valida el spinner al guardar.
  Envío hecho 2026-12-02 (liberado en central y local, sin dependencias). Pasado a plenitud-test y validado por el desarrollador 2026-12-02.
