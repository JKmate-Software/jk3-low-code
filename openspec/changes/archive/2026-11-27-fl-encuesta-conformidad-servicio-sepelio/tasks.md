## 1. Catálogo de escalas de respuesta cerrada

- [x] 1.1 Aplicar `db-scripts/formulario_servicio_sepelios/pendientes/01-catalogo-escalas-respuesta-cerrada.sql`
      (2 tablas nuevas `ESCALAS_RESPUESTA_CERRADA`/`ESCALAS_RESPUESTA_CERRADA_OPC` + 2 escalas de
      catálogo cargadas: 5 niveles de satisfacción y Sí/Parcialmente/No) tras confirmación explícita
      del desarrollador, en DESARROLLO.

## 2. Plantilla de encuesta y preguntas

- [x] 2.1 Aplicar `db-scripts/formulario_servicio_sepelios/pendientes/02-formulario-encuesta-conformidad-servicio.sql`
      (requiere 1.1 ya aplicado) tras confirmación explícita del desarrollador, en DESARROLLO: nueva
      plantilla `CONFORMIDAD DEL SERVICIO` (`COD_FORMULARIO=26`, macro `CONFSERV`), 10 temas
      (`COD_TEMA` 21-30), 10 preguntas (`COD_ITEM_TEMA` 167-176: 6 `Menu` contra el catálogo de
      escalas, 1 `Lógico`, 2 `Memo`) y su `FORMULARIO_TEMAS_ITEMS_TEMAS` (orden 1 a 10).
      Aplicado en dos partes: bloques 1-2 (plantilla + temas) en un intento previo, bloques 3-5
      (ítems + enlace + generadores) manualmente por el desarrollador el 2026-11-04. Script en
      `db-scripts/formulario_servicio_sepelios/aplicados/20261104-formulario-encuesta-conformidad-servicio.sql`.
- [x] 2.2 Releer con `query_database` (o `obtener_estado_formulario`/`consultar_pedido_formulario`
      si aplica) que `FORMULARIO_TEMA_ITEMS_CONFIG` (`COD_FORMULARIO=26`), las 10 filas de `TEMAS`/
      `ITEMS_TEMAS`/`FORMULARIO_TEMAS_ITEMS_TEMAS` y las 2 escalas de catálogo quedaron como se
      definió en los scripts — no asumir éxito solo porque `execute-query` no reportó error.
      Verificado 2026-11-04 vía `mcp__firebird-desarrollo__execute-query`: las 10 filas de `ITEMS_TEMAS`,
      las 10 de `FORMULARIO_TEMAS_ITEMS_TEMAS` y los generadores `GEN_TEMAS`=30/`GEN_ITEMS_TEMAS`=176
      coinciden exactamente con el script (la plantilla y los 10 `TEMAS` ya habían quedado bien del
      intento previo).

## 3. Verificación funcional

- [x] 3.1 Verificación manual: con un `SERVICIO_SEPELIO` de prueba, agregar la plantilla
      `CONFORMIDAD DEL SERVICIO` desde `formulario_servicio_sepelios`, completar las 10 preguntas
      (una de cada tipo: `Menu` 5 niveles, `Menu` Sí/Parcialmente/No, `Lógico`, `Memo`) y guardar sin
      error de JS en consola.
      Confirmado por el desarrollador 2026-11-04: guardó correctamente. En el camino se detectó que
      `TIPO='Menu'` dependía de `PROC_GET_LIST_VAL_ITEM_TEMA` (procedure del motor
      `generador_automatico_formularios`, no de este change), inexistente en DESARROLLO — el
      desarrollador lo creó manualmente; verificado contra los ítems 167/168 que devuelve
      `VALOR`/`TEXTO` correctos y en el orden esperado.
- [ ] 3.2 Verificación manual: confirmar con `query_database` que `HIST_FORM_TEMAS_ITEMS_TEMAS`
      quedó con `VALOR_NUM` = `ORDEN` de la opción elegida en cada pregunta `Menu` (score 1-5 o 1-3)
      y `VALOR_CHAR` con su texto, y que los `Memo`/`Lógico` guardaron `VALOR_CHAR`/`VALOR_BOOLEAN`
      correctamente, vía `PROC_GET_RESP_FORM_HIST_SERVSEP` para ese `COD_FORM_HIST_SERV_SEP`.
- [ ] 3.3 Verificación manual: confirmar que un `SERVICIO_SEPELIO` nuevo NO trae adjunta esta
      plantilla automáticamente (alta manual, `POR_DEFECTO_SERV_SEP=0`).

## 4. Testing automatizado (Playwright)

`formulario_servicio_sepelios` ya está en `playwright/formularios.json` — el spec genérico de smoke
(`playwright/specs/_smoke.spec.js`) ya lo cubre (abre y sus controles responden); este change no
agrega controles ni eventos al formulario (es catálogo/datos), así que no hace falta un spec nuevo.
Correr `npm test -- -g "formulario_servicio_sepelios"` para confirmar que el smoke sigue en verde
después de aplicar los scripts de BD.
