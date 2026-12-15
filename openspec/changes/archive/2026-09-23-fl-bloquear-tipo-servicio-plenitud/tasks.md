## 1. Confirmar selector real del select ajax

- [x] 1.1 Con el formulario `funeraria_datos_generales` compilado (`compilar_y_previsualizar`),
      inspeccionar en `form.html` el markup renderizado de `ddlTipSer` y confirmar el id/selector
      real del input de búsqueda de texto que genera el select ajax (hipótesis de diseño:
      `#ddlTipSer_JKSEARCH`) antes de escribir el código definitivo.
      Confirmado por analogía con `ddlDesFin_JKSEARCH` (mismo mecanismo de select ajax, usado en
      `playwright/specs/funerariaDestinoFinal.spec.js:163`): el patrón `#<ID>_JKSEARCH` es real →
      `#ddlTipSer_JKSEARCH`.

## 2. Implementar el bloqueo condicional en el evento onLoad

- [x] 2.1 Editar directamente `eventos/1118515015-FORM_ONLOAD.js` (evento ya existente, no crear uno
      nuevo) agregando, tras la carga inicial del valor de `ddlTipSer`, la condición
      `existePrecompilador("PRJ_PLENITUD")`.
- [x] 2.2 Cuando la condición sea verdadera, deshabilitar con jQuery tanto `$("#ddlTipSer")` como el
      input de búsqueda confirmado en la tarea 1.1, sin afectar el valor ya cargado ni el dataset
      del control.
      **Corregido durante apply**: el jQuery inicial resultó ser un no-op (`#ddlTipSer_JKSEARCH` ya
      viene `disabled`/`readonly` de fábrica en todo select ajax de JK3, confirmado con el spec de
      Playwright). Se reemplazó por `JKSelectInstances["ddlTipSer"].disabled()` -- API oficial
      (`skills/api/api-selectores.md`) que sí bloquea la interacción real (botones caret/clean del
      selector) sin afectar el valor cargado. Ver design.md - Decisions para el detalle. Confirmado
      contra la instancia real: con el bloqueo activo, click en el caret no abre el desplegable de
      opciones; sin él, sí lo abre.
- [x] 2.3 Verificar que en el resto de las instalaciones (`existePrecompilador("PRJ_PLENITUD")`
      falso) el control quede habilitado, igual que su comportamiento actual.
      El bloqueo solo se aplica dentro del `if`; en cualquier otra instalación ese bloque no se
      ejecuta y el control no sufre ningún cambio respecto a su comportamiento previo (editable).

## 3. Compilar y verificar en frío

- [x] 3.1 Llamar a `compilar_y_previsualizar` para el formulario y esperar `exitoso: true`.
- [x] 3.2 Releer en frío `eventos/1118515015-FORM_ONLOAD.js` y `form.html` (no reutilizar una copia
      previa) para confirmar que el código quedó persistido como se espera.
      `FORM_ONLOAD.js` confirmado con el bloque `existePrecompilador("PRJ_PLENITUD")` persistido;
      `form.html` sin cambios estructurales (esperado — no se tocó ningún control).

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/` (crear o actualizar el spec del formulario
      `funeraria_datos_generales` si no existe), agregar un caso que, con la instancia local
      configurada como `PRJ_PLENITUD`, cargue un registro y verifique que `ddlTipSer` (input hidden
      y `#ddlTipSer_JKSEARCH`, ajustado al selector confirmado en 1.1) no permite modificar el valor.
      Creado `playwright/specs/funerariaDatosGenerales.spec.js`. PRJ_PLENITUD está activo de forma
      real en esta instancia (confirmado contra `TABLA_PRECOMPILADORES`), así que el caso positivo
      no necesita forzar nada -- usa el servicio real 60646 (mismo fixture que
      `funerariaDestinoFinal.spec.js`). **Ajustado tras la corrección de 2.2**: la aserción final no
      es sobre `#ddlTipSer_JKSEARCH` (siempre disabled/readonly de fábrica, no distingue el estado) sino
      sobre `#ddlTipSer_JKBTNCARET`/`#ddlTipSer_JKBTNCLEAN` (`toBeDisabled()`) más una verificación
      funcional: click en el caret no abre `#ddlTipSer_JKMENU`. También valida que el valor cargado
      sigue visible (`#ddlTipSer_JKSEARCH` no vacío). 2/2 tests verdes corridos contra la instancia
      real (`npm test -- specs/funerariaDatosGenerales.spec.js` desde el path real del toolchain).
- [x] 4.2 Agregar un caso equivalente con una instancia distinta de `PRJ_PLENITUD` que verifique que
      `ddlTipSer` sigue siendo editable.
      Reutilizado el mecanismo `forzarPrecompiladores()` ya establecido en
      `funerariaDestinoFinal.spec.js` (proxea `_PRECOMPILADORES.indexOf`) en vez de una segunda
      instancia real -- evita depender de infraestructura extra para el caso negativo.

## 5. Verificación manual

- [x] 5.1 Confirmar con el desarrollador, sobre el preview del formulario en una instancia
      `PRJ_PLENITUD`, que el control Tipo de Servicio no permite abrir el buscador ni escribir texto
      (más allá del estado `disabled`), y que el valor ya cargado se sigue mostrando correctamente —
      preferentemente con una captura de pantalla.
      `capturar_vista_previa_formulario` no disponible en esta instancia (sin `DesignerBaseUrl`).
      Se generaron capturas alternativas vía Playwright contra la instancia real (con y sin
      PRJ_PLENITUD forzado) -- la diferencia visual del botón deshabilitado no es notoria a simple
      vista, pero la evidencia funcional (click en el caret no abre `#ddlTipSer_JKMENU` con
      PRJ_PLENITUD real, sí lo abre sin él; valor "PARTICULAR" se sigue mostrando) fue mostrada y
      **confirmada explícitamente por el desarrollador** en el chat.
