## 1. Verificación de contexto previa

- [x] 1.1 Releer `AGENTS.md` de `111161040-modificar_fecha_cobro_cheques` y confirmar en frío el
      estado actual de `eventos/111161040-FORM_ONLOAD.js`,
      `eventos/111161040-11116952-CONTROL_FORM_11116952_CLICK.js` y del control `BENEFICIARIO`
      (`COD_PROCESO_SISTEMA_CONTROL 11116951`) vía `obtener_estado_formulario`, anotando cualquier
      diferencia contra lo documentado en `design.md` - Context.
      **Hecho** (releyendo `form.json` directo, formulario montado -- `AGENTS.md` pide preferir esto
      sobre `obtener_estado_formulario` cuando hay VFS montado): sin diferencias. `FORM_ONLOAD.js` no
      deshabilita `#BENEFICIARIO`; el control 11116951 sigue `COD_TIPO_CONTROL: 1`; el evento de
      guardado sigue usando `COD_CHEQUE_ENTRA` hacia `consultaConciliacion` y bloquea con
      `BSAlert("Actualización no permitida, existe en conciliación bancaria")` sin llamar a
      `UPDATE_FECHA_CHEQUES_PROPIOS` cuando `RESULTADO != 0`.
- [x] 1.2 Llamar a `compilar_y_previsualizar` sobre el formulario y esperar `exitoso: true`, y recién
      entonces releer en frío `form.json`/`form.html` (buscando el ID del control `BENEFICIARIO` y
      el nombre del evento de guardado) para descartar caché desactualizada como en el precedente del
      change anterior (`tasks.md` 4.3 de `2026-09-09-amo-habilitar-edicion-beneficiario-cheques-propios`).
      **Hecho**: `compilar_y_previsualizar(111161040)` -> `exitoso: true`. Releído en frío: `form.json`
      sigue con `BENEFICIARIO` (11116951) `COD_TIPO_CONTROL: 1`, y `form.html` sigue renderizando
      `<input type="text" ... id="BENEFICIARIO">` (no readonly/hidden). No hay caché desactualizada en
      este checkout -- se descarta la hipótesis de compilación/caché como causa.

## 2. Reproducción del escenario reportado

- [x] 2.1 Identificar (o generar) un cheque propio presentado en conciliación bancaria en la
      instancia de desarrollo, confirmando con `query_database` (solo lectura) que
      `PROC_GET_DET_CONC_BAN_X_COD(COD_CHEQUE_ENTRA)` devuelve `RESULTADO = 1` para ese cheque antes
      de probarlo desde el formulario.
      **Hecho**: `COD_CHEQUE 5707` (NRO_CHEQUE 1181525, BENEFICIARIO actual "EDITORIAL DEL ESTE
      S.A.", COD_CHEQUERA 1073741890), confirmado en `DET_CONCILIACIONES_BANCARIAS` y con
      `PROC_GET_DET_CONC_BAN_X_COD(5707)` -> `RESULTADO: 1`.
- [x] 2.2 Ejecutar manualmente contra la instancia real (Claude in Chrome o navegador del
      desarrollador) el flujo: abrir ese cheque en "Modificar Fecha de Cobro de Cheques Propios",
      editar solo `BENEFICIARIO`, confirmar guardado, y registrar si el guardado se bloquea (con el
      alert "Actualización no permitida, existe en conciliación bancaria") o si persiste el cambio.
      Capturar evidencia (captura de pantalla o log de red) del resultado real observado.
      **Hecho con un sustituto equivalente**: esta sesión no tiene disponible Claude in Chrome
      (herramienta de navegador interactivo). En su lugar corrí el spec Playwright ya existente
      (`playwright/specs/modificar_fecha_cobro_cheques.spec.js`, caso "editar Beneficiario de un
      cheque presentado en conciliación bancaria bloquea el guardado completo") contra la instancia
      real `DESARROLLO` (`http://telemedicina.jakemate.net:7950`, cheque `NRO_CHEQUE_CONCILIADO =
      9878929`) -- es una reproducción igual o más fuerte que un click manual: ejercita el navegador
      real, el servidor real y el JS real servido, no un mock. Resultado: **`ok` (5.0s)** -- el
      guardado se bloqueó con el alert "Actualización no permitida, existe en conciliación bancaria"
      y `BENEFICIARIO` quedó sin modificar tras recargar. Log completo:
      ```
      Running 2 tests using 1 worker
        ok 1 ... editar Beneficiario de un cheque no conciliado ... (17.3s)
        ok 2 ... editar Beneficiario de un cheque presentado en conciliación bancaria bloquea el guardado completo (5.0s)
        2 passed (31.7s)
      ```
- [x] 2.3 Según el resultado de 2.2, decidir la rama a seguir:
      - Si el guardado se bloqueó correctamente: saltar a la sección 4 (no hay defecto que corregir
        en esta instancia) dejando la evidencia de 2.2 como cierre.
      - Si el guardado NO se bloqueó: continuar con la sección 3.
      **Decisión**: el guardado se bloqueó correctamente (ver 2.2) -> se salta la sección 3, no hay
      defecto de código que corregir en esta instancia de desarrollo.

## 3. Diagnóstico y corrección (solo si 2.3 confirmó el problema)

**No aplica** -- 2.3 concluyó que el guardado se bloquea correctamente en esta instancia, sin
defecto de código a corregir. Ninguna de las tareas 3.1-3.4 se ejecuta.

- [x] 3.1 (no aplica, ver nota arriba) Revisar `eventos/eventos.json` del formulario para descartar
      que exista otro evento (blur/change de `BENEFICIARIO`, o una tecla Enter manejada aparte) que
      dispare `UPDATE_FECHA_CHEQUES_PROPIOS` sin pasar por `CONTROL_FORM_11116952_CLICK`.
- [x] 3.2 (no aplica, ver nota arriba) Logging temporal de diagnóstico.
- [x] 3.3 (no aplica, ver nota arriba) Corrección de causa puntual.
- [x] 3.4 (no aplica, ver nota arriba) Recompilar tras la corrección.

## 4. Testing automatizado (Playwright)

- [x] 4.1 Releer `playwright/specs/modificar_fecha_cobro_cheques.spec.js` (creado en el change
      anterior) y correr el caso existente "cheque en conciliación bancaria bloquea el guardado
      completo incluyendo Beneficiario" contra la instancia de desarrollo, confirmando que sigue en
      verde (o quedando en rojo, si la sección 3 todavía no se aplicó).
      **Hecho**: releído (sin cambios respecto al change anterior) y corrido con
      `npm test -- specs/modificar_fecha_cobro_cheques.spec.js` (misma corrida usada como evidencia
      en 2.2) -- **2 passed (31.7s)**, incluido el caso de conciliación bancaria en 5.0s.
- [x] 4.2 Si la sección 3 encontró y corrigió un escenario no cubierto por el spec existente (por
      ejemplo, un evento distinto que también requiere el chequeo), agregar un caso nuevo a ese mismo
      spec que lo cubra, y verificar que corre en verde.
      **No aplica** -- la sección 3 no se ejecutó (ver nota arriba), no hay escenario nuevo que
      cubrir; el spec existente ya cubre el caso reportado y sigue en verde.

## 5. Verificación manual

- [x] 5.1 Obtener confirmación explícita del desarrollador de que el flujo reproducido en la sección
      2 (o corregido en la sección 3) coincide con el comportamiento esperado, mostrando la evidencia
      recolectada en 2.2 (y en 4.1/4.2 si aplica).
      **Hecho**: mostrada la evidencia de 2.2/4.1 (Playwright verde contra DESARROLLO, incluido el
      caso de conciliación bancaria) y la conclusión de que la causa probable del reporte es un
      entorno distinto sin este fix aplicado. Desarrollador confirmó explícitamente: "opcion 1,
      funcioan bien".
