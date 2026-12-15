## 1. Base de datos

- [x] 1.1 Alterar `PROC_LIST_PADRON_COBRANZA`: agregar parámetro nullable `FILTRO_CAT_CUOTAS` y
  filtrar con `EXISTS` contra `TABLA_TEMPORAL_FILTRO` cuando no es `NULL`, sin tocar
  `COD_CAT_CUOTA_PERIODICA`. Script:
  `db-scripts/cuentas_por_cobrar_detallado/pendientes/alter-proc-list-padron-cobranza-filtro-cat-cuotas.sql`
  (rollback ya extraído en
  `db-scripts/cuentas_por_cobrar_detallado/rollback/alter-proc-list-padron-cobranza-filtro-cat-cuotas-rollback.sql`).
- [x] 1.2 Alterar `PROC_PADRON_COB_RESUMEN`: agregar el mismo parámetro nullable y reenviarlo en su
  llamada interna a `PROC_LIST_PADRON_COBRANZA`. Script:
  `db-scripts/cuentas_por_cobrar_detallado/pendientes/alter-proc-padron-cob-resumen-filtro-cat-cuotas.sql`
  (rollback en
  `db-scripts/cuentas_por_cobrar_detallado/rollback/alter-proc-padron-cob-resumen-filtro-cat-cuotas-rollback.sql`).
  Depende de 1.1 (misma firma nueva en la llamada interna).

## 2. Webservice del reporte

- [x] 2.1 Agregar el parámetro `FILTRO_CAT_CUOTAS` (Integer) al método de webservice
  `PROC_LIST_PADRON_COBRANZA` asignado al reporte `cuentasPorCobrarDetallado`, con
  `agregar_parametro_webservice` (o la tool de edición de reporte que corresponda).
- [x] 2.2 Agregar el mismo parámetro al método de webservice `PROC_PADRON_COB_RESUMEN` del mismo
  reporte.

## 3. Evento JS del formulario

- [x] 3.1 En `eventos/1125813952-FORM_SCRIPTS.js`, función `generarCuotasPendientesYEmitirReporte()`:
  cuando `seleccionadas.length > 0`, agregar un segundo ciclo `genfiltro` + `InsertTablaTempFiltro`
  (uno por categoría seleccionada), con un código de filtro distinto al que ya arma para
  `GENERAR_CUOTAS_PER_GRAL`, guardado como `filtroReporte`.
- [x] 3.2 En la misma función, agregar `FILTRO_CAT_CUOTAS: filtroReporte` a `parametrosReporte`
  dentro de `emitirReporte()`, solo cuando `filtroReporte` está definido.

## 4. Compilación y verificación

- [x] 4.1 Ejecutar `compilar_y_previsualizar` del formulario `1125813952-cuentasPorCobrarDetallado` y
  confirmar `exitoso: true`.
- [x] 4.2 Releer en frío `eventos/1125813952-FORM_SCRIPTS.js` para confirmar que el cambio quedó
  guardado tal cual se escribió.

## 5. Testing

- [x] 5.1 Verificación manual (navegador o Claude in Chrome): imprimir el reporte sin categorías
  seleccionadas (debe mostrar todo, sin regresión), con una sola categoría, y con varias -- confirmar
  en cada caso que el listado y el resumen por zona solo incluyen las categorías esperadas.
- [x] 5.2 Testing automatizado (Playwright): `/abm/cuentasPorCobrarDetallado` no está en
  `playwright/formularios.json`, así que el smoke genérico no lo cubre hoy; agregarlo queda fuera de
  alcance de este change. La verificación funcional de este comportamiento queda en 5.1.
