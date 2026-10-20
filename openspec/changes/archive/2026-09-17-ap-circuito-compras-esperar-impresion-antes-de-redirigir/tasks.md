## 1. Preparación

- [x] 1.1 Tomar en inspección los tres formularios (`tomar_formulario_inspeccion`) si no están ya
      tomados en esta instancia: `1002011537-ordenescompra`, `1002011641-generar_orden_compra`,
      `1002011643-recepcion_mercaderia`.
- [x] 1.2 Releer `AGENTS.md` de cada uno de los tres formularios antes de tocar nada dentro de ellos.
- [x] 1.3 Confirmar que los 5 puntos siguen donde dice `proposal.md` — Impact buscando
      `ReporteJKMT.stimulsoft` en `eventos/` de los tres formularios. Los números de línea de la
      tabla son del momento de la propuesta; anclarse a la función/evento que contiene cada
      llamado, no al número (ver design.md — R4).

## 2. ordenescompra (1002011537)

- [x] 2.1 En `eventos/1002011537-FORM_SCRIPTS.js`, declarar la función `volverACircuitosPosibles()`
      con el cuerpo que hoy está repetido inline (lectura de `$("#perfil")` y
      `$("#perfil_JKSEARCH")` + asignación de `location.href` a
      `/abm/circuitosposibles?VCODPERFIL=...&VDESPERFIL=...`), según design.md — D2.
- [x] 2.2 En la función `continuarGuardarOrdenCompra` del mismo archivo, encadenar
      `ReporteJKMT.stimulsoft(reporteJK3, parametros, '', false).then(volverACircuitosPosibles,
      volverACircuitosPosibles);` y eliminar el bloque de navegación que hoy corre suelto después
      del llamado.
- [x] 2.3 En la función `imprimirComprobante` del mismo archivo, aplicar el mismo encadenado sobre
      `ReporteJKMT.stimulsoft(resultados[0].REPORTE_JK3, JSON.parse(resultados[0].JSON_PARAMETROS),
      '', false)` y eliminar su bloque de navegación suelto.
- [x] 2.4 Verificar que la rama de error de `PROC_GET_FORMATO_COMPROBANTE` (`RESULTADO == "0"`, que
      hoy solo hace `BSAlert(resultados[0].MENSAJE_ERROR)`) siga navegando a `circuitosposibles`,
      como exige el requirement "El operador vuelve a circuitosposibles aunque el reporte falle" de
      `specs/ordenescompra/impresion-comprobante-generado/spec.md`.
- [x] 2.5 Llamar `compilar_y_previsualizar` para `1002011537-ordenescompra` y esperar
      `exitoso: true`.
- [x] 2.6 Verificación en frío: releer `eventos/1002011537-FORM_SCRIPTS.js` desde disco (no confiar
      en el estado previo) y confirmar que quedaron los dos `.then(...)` y ningún `location.href` a
      `circuitosposibles` suelto inmediatamente después de un `stimulsoft`.

## 3. generar_orden_compra (1002011641)

- [x] 3.1 En `eventos/1002011641-FORM_SCRIPTS.js`, declarar la función `volverACircuitosPosibles()`
      con el mismo cuerpo y nombre que en el punto 2.1 (una copia por formulario: no hay lugar común
      donde compartirla, ver design.md — Non-Goals).
- [x] 3.2 En `eventos/1002011641-100202461-BTNACEPTAR_CLICK.js`, encadenar
      `.then(volverACircuitosPosibles, volverACircuitosPosibles)` al `ReporteJKMT.stimulsoft(...)`
      del callback de `getFormatoImpresion` y eliminar el bloque de navegación inline que le sigue.
- [x] 3.3 En `eventos/1002011641-100202462-BTNCANCELAR_CLICK.js`, aplicar el mismo cambio sobre su
      `ReporteJKMT.stimulsoft(...)` del callback de `getFormatoImpresion`.
- [x] 3.4 NO tocar el `location.href` de la rama "`COD_FORMATO_IMPRESION_WEB3` vacío" dentro del
      `BSAlert` de `BTNACEPTAR_CLICK`: ahí no hay impresión que esperar, y el defecto de que esa
      rama no corte el flujo está declarado fuera de alcance en `proposal.md`.
- [x] 3.5 Llamar `compilar_y_previsualizar` para `1002011641-generar_orden_compra` y esperar
      `exitoso: true`.
- [x] 3.6 Verificación en frío: releer los dos `.js` de eventos desde disco y confirmar el
      encadenado, y que la función auxiliar quedó declarada en el `FORM_SCRIPTS` del formulario.

## 4. recepcion_mercaderia (1002011643)

- [x] 4.1 En `eventos/1002011643-FORM_SCRIPTS.js`, declarar la función `volverACircuitosPosibles()`
      con el mismo cuerpo y nombre que en 2.1 y 3.1.
- [x] 4.2 En `eventos/1002011643-100202447-BTNGENERARORDENCOMPRA_CLICK.js`, encadenar
      `.then(volverACircuitosPosibles, volverACircuitosPosibles)` al
      `ReporteJKMT.stimulsoft('ReporteNotaPedido', parametros, '', false)` dentro del callback del
      `BSAlert` de éxito, y eliminar el bloque de navegación inline que le sigue.
- [x] 4.3 NO tocar `eventos/1002011643-FORM_SCRIPTS.js:669`: ese `ReporteJKMT.stimulsoft` no tiene
      navegación después y está explícitamente fuera de alcance.
- [x] 4.4 Llamar `compilar_y_previsualizar` para `1002011643-recepcion_mercaderia` y esperar
      `exitoso: true`.
- [x] 4.5 Verificación en frío: releer `eventos/1002011643-100202447-BTNGENERARORDENCOMPRA_CLICK.js`
      desde disco y confirmar el encadenado, y que el llamado de `FORM_SCRIPTS.js:669` quedó intacto.

## 5. Verificación manual

Este change **no lleva testing automatizado**: el entorno no está preparado para correr Playwright,
así que el desarrollador decidió explícitamente verificar solo a mano. No es un olvido — no hay ni
debe buscarse un spec en `playwright/specs/` para estos tres formularios. Por eso la verificación
manual cubre acá todo lo observable, no solo lo que no se puede automatizar.

Cada ítem exige confirmación del desarrollador: captura, o descripción explícita de lo que vio.

- [x] 5.1 `ordenescompra`: grabar una orden de compra, responder "No" al `BSConfirm` de adjuntar
      archivos, y confirmar que **ambas cosas** ocurren — se abre la pestaña con el visor del reporte
      **y** la pestaña original termina en `/abm/circuitosposibles` con `VCODPERFIL` y `VDESPERFIL`.
- [x] 5.2 `ordenescompra`, caso de error: con un comprobante cuyo talonario no resuelve reporte
      (`PROC_GET_FORMATO_COMPROBANTE` devuelve `RESULTADO = 0`), confirmar que se muestra el
      `BSAlert` con `MENSAJE_ERROR` y que la navegación a `/abm/circuitosposibles` ocurre igual.
- [x] 5.3 `generar_orden_compra`: confirmar, para `BTNACEPTAR` y para `BTNCANCELAR` del modal
      `MODAL_COMP` por separado, que el visor abre antes de navegar a `/abm/circuitosposibles`.
- [x] 5.4 `recepcion_mercaderia`: al confirmar el `BSAlert` de éxito de `BTNGENERARORDENCOMPRA`,
      confirmar que abre el visor de `ReporteNotaPedido` antes de navegar a `/abm/circuitosposibles`.
- [x] 5.5 Con la consola del navegador abierta durante los recorridos anteriores, confirmar que no
      aparece ningún unhandled rejection proveniente de `conSpinnerResport` — es la comprobación
      directa de la decisión D1 de design.md: que `.then(fn, fn)` está consumiendo el rechazo, y no
      `.finally()`.
- [x] 5.6 Verificación del riesgo R1 (bloqueador de popups): si en alguno de los recorridos el visor
      NO abre, mirar si aparece el ícono de popup bloqueado en la barra de direcciones. Si aparece,
      R1 quedó confirmado: **parar**, reportárselo al desarrollador y acordar con él el plan B
      documentado en design.md — D4/R1 (`modal = true` + navegación en `hidden.bs.modal` de
      `#modal-reporte`) como change aparte. NO implementarlo dentro de este change sin ese acuerdo.
- [x] 5.7 Confirmar que el reporte que abre es el esperado y que su contenido se renderiza
      correctamente en los tres formularios — el contenido visual del `.mrt` solo se puede validar
      mirándolo.
