## 1. Impacto y diagnóstico del dato faltante ("Destrabó el más viejo")

- [x] 1.1 Apenas `query_database` (MCP `jk3-CREAR`) esté disponible (al escribir esta propuesta
      devuelve error de forma consistente), correr
      `SELECT * FROM JKMT_DONDE_SE_USA(PROC_GET_DASH_DES_RECONOC, NULL, NULL, NULL)` y agregar cada
      consumidor encontrado a la sección Impact de `proposal.md` con su riesgo clasificado, antes de
      tocar el SP.
- [x] 1.2 Correr `SELECT * FROM PROC_GET_DASH_DES_RECONOC(0)` vía `query_database` contra datos
      reales y verificar puntualmente `TICKET_VIEJO_COD_RECLAMO`: si vuelve `-1`, correr manualmente
      la sub-query de `TICKET_VIEJO_*` (líneas 75-91 de
      `db-scripts/dashboardDesarrollo/aplicados/20260918-PROC_GET_DASH_DES_RECONOC_mejor_dev_por_tareas.sql`)
      sin el `FIRST 1`/filtro de fecha para confirmar si existe algún ticket que cumpla el criterio
      de negocio (cerrado/finalizado con último detalle en los últimos 7 días) en los datos reales
      actuales, o si el criterio nunca matchea con el volumen real de tickets cerrados por semana.
- [x] 1.3 Con el resultado de 1.2, clasificar la causa: (a) bug real en la query (JOIN/condición
      incorrecta que descarta filas que sí deberían matchear) o (b) criterio de negocio
      correcto pero sin datos que lo satisfagan en el período real -- documentar cuál de las dos es
      en `design.md` antes de pasar a la sección 2.

## 2. Fix del dato faltante

- [x] 2.1 **N/A** -- 1.3 confirmó causa (b), no (a) (ver `design.md`): no hay bug de query, así que
      no corresponde ningún `ALTER PROCEDURE`. Si 1.3 confirma (a) un bug de query: escribir el
      `ALTER PROCEDURE` corregido en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_RECONOC_fix_ticket_viejo.sql`
      (siguiendo el naming/contrato de `firebird-conventions` -- mismo `RETURNS`, sin contrato
      `RESULTADO`/`MENSAJE_ERROR` por ser un `PROC_GET_*` de lectura) y esperar confirmación
      explícita del desarrollador antes de aplicarlo. Una vez confirmada la aplicación (por el
      desarrollador o por este agente vía `query_database` tras esa confirmación), mover el archivo a
      `db-scripts/dashboardDesarrollo/aplicados/` con prefijo `AAAAMMDD-`.
- [x] 2.2 Si 1.3 confirma (b) ausencia real de datos: no hay bug de SQL que corregir -- en su lugar,
      editar directamente `pintarReconocimientoSemana` en
      `eventos/170421184-FORM_SCRIPTS.js` (evento ya existente, se edita el `.js` directo, sin
      `crear_evento_control`) para que, cuando `TICKET_VIEJO_COD_RECLAMO === -1`, el sub-bloque
      "Destrabó el más viejo" muestre un estado explícito de "sin datos en el período" (mismo
      criterio que ya usa el sub-bloque de racha para su caso `-1`, líneas 63-65) en vez de quedar
      con el placeholder vacío del mockup.
- [x] 2.3 Verificar el fix elegido (2.1 o 2.2) corriendo de nuevo `PROC_GET_DASH_DES_RECONOC(0)` vía
      `query_database` y confirmando que `TICKET_VIEJO_*` trae el valor esperado (dato real, o el
      nuevo estado explícito de "sin datos") según el caso.

## 3. Diagnóstico de la demora (+30 segundos)

- [x] 3.1 Con Playwright o Claude in Chrome contra la instancia real, medir el tiempo de respuesta de
      cada una de las 6 llamadas a `WebserviceJKMT.Ejecutar` del `FORM_ONLOAD` (usar
      `read_network_requests` o los tiempos de red del navegador) y confirmar que
      `PROC_GET_DASH_DES_RECONOC` es efectivamente el único que tarda +30 segundos frente al resto.
      **Confirmado en vivo (2026-09-18, Claude in Chrome, usuario BAUTISTAR contra
      `http://telemedicina.jakemate.net:19080/abm/dashboardDesarrollo`)**: de los 10 POST a
      `/webservice/wsmetodo` que dispara el `FORM_ONLOAD` (incluye llamadas adicionales del portal,
      no solo las 6 del dashboard), 9 resolvieron casi al instante; uno quedó `pending` seguido
      durante > 20s y recién resolvió entre el segundo 20 y el 30 -- confirmado por captura que el
      único bloque todavía en estado "cargando" en ese momento era "Reconocimiento de la semana"
      (`MEJOR DESARROLLADOR`/`DESTRABÓ EL MÁS VIEJO` con placeholder gris, mientras el resto del
      dashboard, incluida "RACHA SIN REAPERTURAS" del mismo bloque, ya había cargado). Confirma que
      `PROC_GET_DASH_DES_RECONOC` sigue siendo el único outlier de tiempo de carga, ahora con datos
      reales de por medio (antes de este change, con la task 2.2 ya aplicada).
- [x] 3.2 Confirmar con el desarrollador si la hipótesis de "la mezcla de tipos VARCHAR + DATE +
      INTEGER en el mismo `DATASET_PROCEDURE` es la causa" (única diferencia estructural encontrada
      en la investigación previa, nunca confirmada ni descartada formalmente) sigue siendo la más
      fuerte, o si hay indicios nuevos a partir de 3.1. **Confirmado por el desarrollador
      (2026-09-18): sigue siendo la hipótesis más fuerte** -- se sigue con ella como punto de partida
      del experimento de aislamiento (3.3), aunque 3.1 (medición en vivo de las 6 llamadas) todavía
      no se corrió -- queda agrupada con el resto del testing en vivo de este change (ver nota al
      final de la sección 5).
- [x] 3.3 Si el desarrollador confirma 3.2, probar la hipótesis de forma aislada: dar de alta un
      webservice de prueba temporal con `crear_webservice_desde_procedure` sobre una versión reducida
      del `SELECT` (solo las columnas `VARCHAR`, sin `DATE`/`INTEGER`) para confirmar si esa
      combinación puntual reproduce la demora por sí sola -- esto es un experimento de diagnóstico,
      no un cambio a aplicar en el formulario real; documentar el resultado en `design.md` y no dejar
      el webservice de prueba linkeado a ningún formulario. **Hecho, con una salvedad**: el
      desarrollador confirmó y aplicó `PROC_TEST_RECONOC_SOLO_VARCHAR.sql`; se linkeó a
      `abm/dashboardDesarrollo` (`crear_webservice_desde_procedure` no permite crear sin linkear, y
      no existe tool para desvincular/eliminar después -- confirmado explícitamente por el
      desarrollador como aceptable, ver `design.md`). Medido con `WebserviceJKMT.Ejecutar` desde
      Claude in Chrome: **191ms**.
- [x] 3.4 Documentar en `design.md` la causa confirmada de la demora (o, si no se puede aislar más sin
      acceso a los logs del motor de webservices, documentar el hallazgo con la misma evidencia que
      ya reunió la tarea #6049 y dejarlo escalado explícitamente en vez de cerrar esta parte del
      change como resuelta). **Causa confirmada**: mezclar `VARCHAR` con `DATE`/`INTEGER` en el mismo
      `DATASET_PROCEDURE` dispara la demora en el motor de webservices -- `PROC_GET_DASH_DES_RECONOC`
      (mezcla) tardó 49,5s vía `WebserviceJKMT.Ejecutar` contra 191ms de la versión solo-`VARCHAR`,
      pese a que ambas responden en milisegundos por SQL directo. Detalle completo en `design.md`.

## 4. Fix de la demora

- [x] 4.1 Según lo que confirme la sección 3, aplicar el fix -- puede ser un `ALTER PROCEDURE` (script
      en `db-scripts/dashboardDesarrollo/pendientes/`, misma condición de confirmación explícita que
      la tarea 2.1) si la causa resulta ser de datos/query, o partir
      `PROC_GET_DASH_DES_RECONOC` en dos stored procedures/webservices (uno con las columnas
      `INTEGER`/`DATE`, otro con las `VARCHAR`) si el desarrollador opta por esa partición como fix
      definitivo (ver Open Question de `design.md`) -- en ese caso, declarar ambos webservices nuevos
      **Intento 1 (split NUM/TXT) descartado -- INSUFICIENTE**: no resolvía la demora real (`NUM`
      sin VARCHAR seguía tardando ~1 minuto), refutando la hipótesis de "mezclar VARCHAR" (ver
      `design.md`).
      **Intento 2 (causa real, aplicado 2026-09-21)**: se identificó que `RACHA_DIAS_SIN_
      REAPERTURAS` es la única sub-query sin acotar por fecha (full-scan de las 132K filas de
      `DET_RECLAMOS_CLIENTES`), y que con el criterio actual de "reapertura" no hay NINGÚN ticket
      que matchee en toda la historia (siempre da `-1`) -- se paga el costo del full-scan para un
      resultado que siempre es el mismo. Se aplicó
      `db-scripts/dashboardDesarrollo/aplicados/20260921-PROC_GET_DASH_DES_RECONOC_racha_en_duro.sql`
      (confirmado y corrido por el desarrollador): vuelve a un único procedure
      `PROC_GET_DASH_DES_RECONOC` (se abandona el split), `MEJOR_DEV_*`/`TICKET_VIEJO_*` sin
      cambios, `RACHA_DIAS_SIN_REAPERTURAS` hardcodeado en `-1`. `FORM_onLoad.js` actualizado para
      volver a una sola llamada, compilado y verificado (`compilar_y_previsualizar` exitoso, lectura
      fresca del `.js` confirma el cambio).
- [x] 4.2 Verificar en vivo (Playwright o Claude in Chrome) que el tiempo de respuesta de
      `PROC_GET_DASH_DES_RECONOC` (o de los dos webservices, si se partió) queda en un rango
      comparable al resto de los 5 webservices del dashboard. **Confirmado por el desarrollador
      (2026-09-21, recarga limpia contra la instancia real)**: con `RACHA_DIAS_SIN_REAPERTURAS`
      hardcodeada, el bloque ya carga rápido -- la demora quedó resuelta.

## 5. Verificación final

- [x] 5.1 `compilar_y_previsualizar` tras cualquier cambio de JS de esta sección, y verificar con una
      lectura fresca de `eventos/170421184-FORM_onLoad.js`/`eventos/170421184-FORM_SCRIPTS.js` que los
      cambios quedaron como se describieron. **Hecho para el cambio de la sección 2**
      (`pintarReconocimientoSemana`): `compilar_y_previsualizar(170421184)` devolvió
      `exitoso: true`/`compiladoExitosamente: true`, y la lectura fresca del `.js` confirma el bloque
      `else` agregado. Si la sección 4 termina requiriendo otro cambio de JS (fix de la demora), este
      paso se repite para ese cambio antes de dar la task por completa otra vez.
- [x] 5.2 Verificación manual: abrir `abm/dashboardDesarrollo` en la instancia y confirmar que los 3
      sub-bloques de "Reconocimiento de la semana" muestran datos reales (o el estado explícito de
      "sin datos" si corresponde) y que el bloque carga en un tiempo comparable al resto del
      dashboard -- pedir captura al desarrollador o descripción explícita de lo visto.
      **Completa**: datos confirmados el 2026-09-18 (Claude in Chrome, captura guardada -- "Mejor
      Desarrollador" → FLEHMANN/29 tareas, "Destrabó el más viejo" → "Sin datos en el período",
      "Racha sin reaperturas" → "Sin reaperturas registradas"). Tiempo de carga confirmado por el
      desarrollador el 2026-09-21 tras aplicar el fix de la racha hardcodeada ("ya quedo").
- [x] 5.3 Testing automatizado (Playwright): actualizar `playwright/specs/dashboardDesarrollo.spec.js`
      agregando cobertura para el bloque "Reconocimiento de la semana" -- los 3 sub-bloques quedan
      pintados (con datos reales o el estado explícito de "sin datos", no vacíos) tras el `onLoad`, y
      el tiempo de respuesta de `PROC_GET_DASH_DES_RECONOC` no excede un umbral razonable comparado
      con los otros webservices del mismo test. **Hecho**: 3 tests nuevos (datos reales mockeados,
      estado "sin datos" mockeado, y regresión de tiempo de respuesta sin mockear contra la
      instancia real, umbral 10s vía `request().timing().responseEnd`). Corridos con
      `npm test -- specs/dashboardDesarrollo.spec.js`: **7/7 passed**, incluidos los 4 tests
      preexistentes.
