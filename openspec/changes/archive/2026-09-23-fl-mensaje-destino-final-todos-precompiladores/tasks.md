## 1. Revertir Santa Rosa al texto fijo y mover el mensaje diferenciado al resto de los precompiladores

- [x] 1.1 En `guardarF()` (`100384967-funeraria_des_fin/eventos/100384967-FORM_SCRIPTS.js`, bloque
      ~427-444), dentro del `if (existePrecompilador("PRJ_SANTA_ROSA")) { ... }`, reemplazar la
      construcción de `mensajeDestFin` (que hoy distingue alta/modificación) por el texto fijo --
      `agregarMensajeModSepelio($("#lblCodSerSep").val(), _cod_usuario, "Modificar destino final")`
      -- volviendo exactamente al comportamiento previo al change `2026-09-21-fl-mensaje-guardado-
      destino-final` (Tarea JKmate #6087).
- [x] 1.2 Agregar un `else` inmediatamente después de ese `if`, que ejecute la lógica de mensaje
      diferenciado que se está quitando de la rama de Santa Rosa (misma condición
      `esAltaDestinoFinal`, mismo formato de mensaje de alta -- "Alta destino final: ... - Fecha
      salida compromiso: ... - Fecha logística salida: ..." -- y de modificación -- "Modificar
      destino final" --, mismo `agregarMensajeModSepelio(...)`), para cualquier otro precompilador o
      ausencia de precompilador.

## 2. Testing automatizado (Playwright)

- [x] 2.1 En `playwright/specs/funerariaDestinoFinal.spec.js`, en el test `'guardar destino final
      simulando primera carga inserta un mensaje con destino y fechas'` (línea ~153): cambiar
      `forzarPrecompiladores(page, ['PRJ_SANTA_ROSA'])` por `forzarPrecompiladores(page, [])` --
      con el nuevo comportamiento, el mensaje diferenciado de alta (destino + fechas) ya NO ocurre
      bajo PRJ_SANTA_ROSA, sino para cualquier otro caso. Reescribir el comentario (líneas 153-158)
      que hoy explica que forzar PRJ_SANTA_ROSA es "lo único que hace que guardarF() entre al
      bloque" -- ya no es así: ahora forzar una lista vacía es lo que hace entrar al `else` con el
      mensaje diferenciado.
- [x] 2.2 Agregar un nuevo test que confirme que Santa Rosa preserva el texto fijo incluso en
      "primera carga": forzar `forzarPrecompiladores(page, ['PRJ_SANTA_ROSA'])`, simular
      `jsonData.COD_ENTIDAD_DESTINO = null` (mismo mecanismo que el test de alta), guardar, y
      verificar que el payload de `Insertar_Mensaje_x_Fuente` contiene `'Modificar destino final'` y
      NO contiene el nombre del destino ni las fechas (a diferencia del caso sin PRJ_SANTA_ROSA).
- [x] 2.3 El test `'modificar un destino final ya cargado mantiene el mensaje de modificacion'`
      (línea ~188) sigue forzando `['PRJ_SANTA_ROSA']` y sigue esperando `'Modificar destino final'`
      -- sin cambios, ya que el texto de modificación bajo Santa Rosa no varía. Agregar un caso
      equivalente con `forzarPrecompiladores(page, [])` para confirmar que el `else` también
      produce `'Modificar destino final'` en el caso de modificación fuera de Santa Rosa.
