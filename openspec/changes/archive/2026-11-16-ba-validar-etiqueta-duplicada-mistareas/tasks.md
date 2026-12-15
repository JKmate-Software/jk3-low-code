## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER PROCEDURE PROC_INS_ETIQUETA_TAREAS` en
  `db-scripts/misTareas/pendientes/alter-proc-ins-etiqueta-tareas-validar-duplicado.sql`,
  agregando la validación de nombre duplicado de forma global (sin filtrar por `COD_USUARIO`)
  antes del `INSERT`: si ya existe una etiqueta con el mismo nombre, sin importar el usuario que
  la haya creado, el procedure debe salir con `RESULTADO = 0` y `MENSAJE_ERROR` descriptivo (ej.
  "Ya existe una etiqueta con ese nombre"), sin ejecutar el alta — manteniendo el contrato
  `RESULTADO`/`MENSAJE_ERROR` ya vigente y sin agregar `WHEN ... DO` ni
  `IN AUTONOMOUS TRANSACTION DO`. Verificar leyendo el script escrito y confirmando que el
  `ALTER PROCEDURE` conserva la firma de parámetros actual del procedure (ningún parámetro
  agregado/quitado/renombrado) y que la validación de duplicado NO filtra por `COD_USUARIO`.
- [x] 1.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script. Si el agente
  puede ejecutarlo (`query_database` del MCP `jk3-*`), ejecutarlo tras la confirmación y mover el
  archivo a `db-scripts/misTareas/aplicados/<AAAAMMDD>-alter-proc-ins-etiqueta-tareas-validar-duplicado.sql`.
  Si no puede, esperar a que el desarrollador confirme que lo aplicó manualmente y recién entonces
  mover el archivo. Verificar que `extract_ddl` sobre `PROC_INS_ETIQUETA_TAREAS` refleje la
  validación agregada.

## 2. JS del evento (misTareas)

- [x] 2.1 Editar directamente `crearEtiquetaPersonal()` en `170421183-FORM_SCRIPTS.js` (evento ya
  existente, no requiere `crear_evento_control`) para que, al recibir de
  `WebserviceJKMT.Ejecutar` una respuesta con `RESULTADO = 0` por nombre duplicado, muestre el
  `MENSAJE_ERROR` con `BSNotify` (tipo error) en lugar de `BSAlert`. Verificar leyendo el archivo
  editado y confirmando que el resto de las validaciones existentes (nombre vacío, hex inválido)
  no cambiaron de comportamiento.
- [x] 2.2 En el handler de `BTN_CREAR_ETIQUETA_CLICK`, deshabilitar el control (`.prop('disabled',
  true)` vía jQuery) inmediatamente al click, antes de invocar `WebserviceJKMT.Ejecutar`, y
  volver a habilitarlo (`.prop('disabled', false)`) tanto en el callback de éxito como en el de
  error de esa llamada. Verificar leyendo el archivo editado y confirmando que la rehabilitación
  ocurre en ambos callbacks (éxito y error), no solo en uno.
- [x] 2.3 Llamar `compilar_y_previsualizar` tras los cambios de 2.1/2.2 (obligatorio aunque sea
  edición de un evento ya existente), esperar `exitoso: true`, y luego releer en frío
  `170421183-FORM_SCRIPTS.js` (buscando la función puntual, no listando el árbol completo) para
  confirmar que el contenido compilado coincide con lo editado.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar/crear `playwright/specs/mistareas.spec.js` cubriendo: alta de etiqueta con
  nombre duplicado entre las propias etiquetas del usuario (se muestra notificación de error vía
  `BSNotify` y la etiqueta no se duplica en el listado); alta de etiqueta con un nombre ya usado
  por OTRO usuario distinto (debe rechazarse igual, porque la validación es global y no por
  usuario); y que `BTN_CREAR_ETIQUETA_CLICK` queda deshabilitado inmediatamente tras el click y
  rehabilitado al terminar la llamada (tanto en el caso de éxito como en el de error). Verificar
  corriendo la spec contra la instancia local y confirmando que los tres casos pasan.

## 4. Verificación manual

- [x] 4.1 Confirmar con el desarrollador, mediante captura o descripción explícita, que un doble
  click rápido en "Crear etiqueta" con un nombre no duplicado solo genera una etiqueta (no dos),
  caso de timing que la spec de Playwright puede no reproducir de forma confiable.
