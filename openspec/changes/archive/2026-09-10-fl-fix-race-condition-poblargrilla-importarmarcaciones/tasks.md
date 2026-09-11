## 1. Implementación JS (evento existente)

- [x] 1.1 En `eventos/1112514008-FORM_SCRIPTS.js` (donde vive `PoblarGrilla` del formulario
  `ImportarMarcaciones`, módulo `MOD_PERSON`), agregar estado de carga con coalescing: una variable
  (ej. `cargandoGrillaImp`) que indique si hay una llamada en curso, y una variable de "recarga
  pendiente" (ej. `recargaPendienteParams`) que guarde los parámetros de la última invocación
  recibida mientras `cargandoGrillaImp` es `true`. Ambas variables deben declararse a nivel de
  módulo, arriba de todo en el archivo -- el mismo patrón que ya usan `filaSeleccionada`,
  `arraySeleccionados` y `tiposRegistro` en ese archivo -- no como variables locales a la función, o
  el guard nunca persistiría entre llamadas. Si `PoblarGrilla` se invoca con
  `cargandoGrillaImp` en `true`, no disparar `WebserviceJKMT.Ejecutar`: solo actualizar
  `recargaPendienteParams` y salir. Dentro de ambos callbacks (éxito y error), resetear
  `cargandoGrillaImp` a `false` primero, y recién después chequear si `recargaPendienteParams` tiene
  un valor pendiente; si lo tiene, limpiarlo y volver a invocar `PoblarGrilla` con esos parámetros --
  el orden importa: si `cargandoGrillaImp` todavía fuera `true` al reinvocar, la recarga pendiente
  se volvería a encolar en lugar de disparar la llamada real, tragándose a sí misma y dejando la
  grilla con datos desactualizados. Es edición directa del `.js` de un evento ya existente -- no
  requiere ninguna tool MCP de creación de eventos.
- [x] 1.2 Mover `$("#spinner").hide()` desde justo después de invocar `WebserviceJKMT.Ejecutar`
  hacia adentro de ambos callbacks (éxito y error), para que el spinner quede visible durante toda
  la llamada asíncrona.
- [x] 1.3 Verificar que el resto de la lógica de `PoblarGrilla` (mapeo de `TIPO_RESGISTRO`,
  `LlenarResultados`, `pintarFilas`) permanece sin cambios funcionales.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Crear/actualizar `playwright/specs/importarMarcaciones.spec.js` con un caso que
  intercepte/demore la respuesta de red de `WS_PROC_GET_HORARIOS_IMP` (para garantizar una ventana
  de solapamiento determinística en vez de depender del timing real, que puede no reproducir el
  overlap si la respuesta vuelve muy rápido en el entorno de test) y dispare la carga de
  `GRILLA_IMP` (equivalente a `PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', ..., 'GRILLA_IMP')`) varias
  veces seguidas sin esperar respuesta, verificando que no se produce ningún error de consola
  (`Cannot read properties of null (reading 'parentNode')`) ni la grilla queda rota.
- [x] 2.2 Cubrir en el mismo spec el caso de una invocación normal (una sola carga) para confirmar
  que la grilla sigue poblándose correctamente tras el fix.
- [x] 2.3 Cubrir el caso de coalescing: usando el mismo mock de red demorado del punto 2.1 para
  controlar el timing, disparar una invocación de `PoblarGrilla`, y mientras sigue pendiente,
  disparar una segunda invocación con parámetros distintos (simulando un refresco necesario, ej.
  post-guardado); verificar que al completarse la primera se dispara automáticamente una única
  recarga adicional y que `GRILLA_IMP` termina mostrando el resultado correspondiente a los
  parámetros de la segunda invocación, no datos desactualizados de la primera.

## 3. Testing con Claude in Chrome (complementario)

- [x] 3.1 Reproducir manualmente contra una instancia real, antes del fix, el error original
  (tres invocaciones seguidas de `PoblarGrilla`) para confirmar la reproducción documentada en el
  análisis de la tarea #5965. Cubierta por la reproducción ya documentada en `proposal.md` (sección
  Why), hecha durante la exploración previa a este change, antes de que existiera el fix -- no se
  revirtió el fix ya aplicado en vivo para re-verificarla en esta sesión (decisión del
  desarrollador).
- [x] 3.2 Repetir la misma secuencia después de aplicado el fix y confirmar en la consola del
  navegador que ya no aparece el error y que `GRILLA_IMP` muestra los datos esperados. Verificado
  con Claude in Chrome contra la instancia real PLENITEST (`ImportarMarcaciones`, usuario
  `jakemate`): `PROC_GET_HORARIOS_IMP` no existe en la base de PLENITEST (confirmado vía
  `query_database` contra `RDB$PROCEDURES`), así que se stubeó `WebserviceJKMT.Ejecutar` solo para
  `WS_PROC_GET_HORARIOS_IMP` con una respuesta demorada (1.5s) y datos sintéticos -- mismo criterio
  que ya usan los specs de Playwright, aplicado a nivel de cliente JS en vez de red porque la
  herramienta de browser no tiene interceptación de red. Se dispararon 3 invocaciones sincrónicas
  de `PoblarGrilla` sin esperar respuesta (igual que `Procesar()`): solo 1 llamada real al
  webservice salió de inmediato, la 2da y 3ra quedaron coalescidas y dispararon una única recarga
  automática al completarse la primera (2 llamadas reales en total, no 3), cero errores en consola
  (ni `parentNode` ni ningún otro), grilla final con las 2 filas esperadas y paginación de
  DataTables funcionando con normalidad.
