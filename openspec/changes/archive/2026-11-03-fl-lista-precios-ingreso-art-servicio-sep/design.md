## Context

Ver `proposal.md` - Why. Investigación puntual contra DESARROLLO:
- `agregarIndividual(COD_ARTICULO, PRECIO_VENTA)` en `100384964-FORM_SCRIPTS.js` invoca
  `Insertar_Art_Ind` sin `COD_PLAN_VENTA_MODELO` — nunca lo envía, en ninguno de sus 3 puntos de
  llamada (`CONTROL_FORM_100381411_CLICK.js`, `CONTROL_FORM_100381412_CLICK.js`, selección múltiple en
  grilla dentro de `FORM_SCRIPTS.js`).
- El formulario ya tiene un control `DDLLISPRE` (lista de precios) con su propio evento
  `DDLLISPRE_ONSELECTITEM.js`, que filtra la grilla de artículos (`PROC_GET_ARTICULOS_LISPRECIO`) y
  queda seleccionado en pantalla (`$("#ddlLisPre").val()`) durante toda la sesión de carga de
  artículos — es la misma fuente de "lista de precios activa" que ya usa `Get_Lista_Pre_Art_Boton`
  (`BTNBUSCAR_CLICK.js`).
- `JKMT_DONDE_SE_USA('PROC_INGRESO_ARTS_SERVICIO_SEP', ...)` reporta un consumidor en `abm/llamada_art`
  que no se pudo confirmar: grep directo sobre el JS vigente de `llamada_art` (los 27 archivos de
  `eventos/`, incluido el control `BTNAGREGARARTIND_CLICK.js` cuyo nombre sugiere alta individual) no
  encontró ninguna referencia a `Insertar_Art_Ind`. Se trata como posible falso positivo (limitación
  documentada de la búsqueda de texto sobre versiones viejas de eventos) y no bloquea el change: el
  parámetro nuevo es nullable, así que aunque ese consumidor exista y no lo envíe, el comportamiento
  para esa vía no cambia.

## Goals / Non-Goals

**Goals:**
- El alta individual de artículo en `funeraria_art` pesifica según la lista de precios seleccionada en
  pantalla, sin exigir que el artículo tenga un plan de venta modelo asociado.
- Sin romper ningún llamador existente del webservice `Insertar_Art_Ind` (parámetro nuevo nullable).

**Non-Goals:**
- Tocar `PROC_INSERT_ART_SSEP_X_PLA_MOD2` ni `PROC_REEMPLAZAR_ART_SERV_SEP` — ninguno de los dos recibe
  hoy `COD_LISTA_PRECIO_ARTICULO`, y agregarlo no fue pedido; quedan resolviendo moneda solo por plan de
  venta modelo, como ya hacían.
- Confirmar o descartar en forma concluyente el consumidor reportado en `abm/llamada_art` por
  `JKMT_DONDE_SE_USA` — no cambia la decisión de implementación (parámetro nullable, sin impacto en
  llamadores que no lo envíen).
- Tocar `PROC_COTIZAR_MONEDA`, `TABLA_PRECOMPILADORES` ni el `ROUND` agregado por
  `fl-redondeo-montos-pesificados-uf` — se preservan tal cual.

## Decisions

**D1 — Agregar `COD_LISTA_PRECIO_ARTICULO INTEGER` al final de la firma de
`PROC_INGRESO_ARTS_SERVICIO_SEP`, nullable, sin `DEFAULT`.** Mismo criterio que el resto del change
`fl-pesificar-articulos-sepelio-uf` (parámetros de moneda siempre nullable, nunca `DEFAULT`, para que un
llamador que no lo envíe mantenga exactamente el comportamiento actual). Alternativa descartada:
agregarlo en otra posición de la firma — sin beneficio, y el mapeo JS→webservice es por nombre de
parámetro (`@COD_LISTA_PRECIO_ARTICULO`), no por posición, así que la posición es irrelevante para los
llamadores.

**D2 — Resolución combinada: lista de precios tiene prioridad sobre plan de venta modelo.**
`COD_MONEDA_EFECTIVA = COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, COD_MONEDA_PLAN, MONEDA_COR)` — mismo
orden de prioridad (detalle de lista > lista > plan > corriente) que ya usa `PROC_INSERT_CALL_CEN_ART`
en `llamada_art` para su propio `COALESCE` combinado. Alternativa descartada: priorizar el plan de venta
modelo sobre la lista de precios — no hay ningún caso de negocio relevado donde un artículo individual
tenga ambos simultáneamente con monedas distintas; se prioriza la lista de precios por ser la fuente
más específica del artículo puntual que se está cargando.

**D3 — Solo tocar `agregarIndividual()`, no otras funciones de `FORM_SCRIPTS.js`.** Es la única función
que invoca `Insertar_Art_Ind`; se le agrega una clave más al objeto de parámetros
(`COD_LISTA_PRECIO_ARTICULO: $("#ddlLisPre").val()`), sin cambiar su firma JS (`COD_ARTICULO`,
`PRECIO_VENTA`) ni ninguno de sus 3 puntos de llamada.

## Risks / Trade-offs

- [El consumidor no confirmado en `abm/llamada_art` (ver Context) podría ser real y depender de un
  comportamiento que este change no contempla] → Mitigación: el parámetro es nullable y al final de la
  firma; si ese consumidor existe y no lo envía, sigue sin pesificar exactamente como hoy — cero
  regresión posible para ese caso, se confirme o no su existencia.
- [Un artículo con lista de precios Y plan de venta modelo simultáneos, en monedas distintas, ahora
  puede pesificar distinto a como lo hacía antes de este change (antes solo miraba el plan)] →
  Mitigación: no se identificó un caso de negocio real donde esto ocurra (lista de precios y plan de
  venta modelo suelen ser mutuamente excluyentes en el flujo de alta individual vs. masiva); si aparece
  uno, revisar la prioridad de la Decisión D2.

## Migration Plan

Un solo script (`PROC_INGRESO_ARTS_SERVICIO_SEP`, `CREATE OR ALTER`) + un cambio de webservice vía
`agregar_parametro_webservice` + edición directa del evento `agregarIndividual()` ya existente. Sin
dependencias entre sí más que el orden lógico: procedure y webservice primero, JS después (para que
`$("#ddlLisPre").val()` tenga a quién enviárselo). Rollback: estado previo de
`PROC_INGRESO_ARTS_SERVICIO_SEP` ya lo tiene `fl-redondeo-montos-pesificados-uf` en
`db-scripts/funeraria_art/rollback/` (dos versiones: la del `ROUND` y la original) — se extrae una
tercera con el estado inmediatamente anterior a este change.
