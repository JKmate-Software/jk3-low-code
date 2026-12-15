## 1. Procedure PROC_GET_DET_PEND_COB_SERV_SEP

- [x] 1.1 Redactar el `CREATE OR ALTER PROCEDURE PROC_GET_DET_PEND_COB_SERV_SEP` con los nuevos
      campos de salida `COD_CREDITO INTEGER`, `ESTADO_DEUDA VARCHAR(50)` e `ID_FILA INTEGER`
      (`COALESCE(COD_CREDITO, -COD_SERVICIO_SEPELIO)`), y el nuevo agrupamiento: rama de
      comprobantes directos sin crédito agrupada por `COD_SERVICIO_SEPELIO` (como hoy, sin
      `COD_CREDITO`/`ESTADO_DEUDA`), rama de cuotas impagas agrupada por
      `(COD_SERVICIO_SEPELIO, COD_CREDITO)` con `ESTADO_DEUDA` resuelto vía
      `CREDITOS.COD_ESTADO_DEUDA -> ESTADOS_DEUDAS.ESTADO`. Escribir el script en
      `db-scripts/funeraria_calendario_cierre/pendientes/<fecha>-agregar-estado-deuda-det-pend-cob.sql`
      — no ejecutarlo directo contra la base.
- [x] 1.2 Mostrarle el script completo al desarrollador y esperar su confirmación explícita antes
      de aplicarlo.
- [x] 1.3 Una vez confirmado: aplicarlo contra la base (vía `query_database` si el agente puede
      ejecutar DDL tras la confirmación) o esperar a que el desarrollador lo aplique manualmente y
      lo confirme. Recién entonces mover el archivo de `pendientes/` a `aplicados/` con el prefijo
      de fecha (`AAAAMMDD-agregar-estado-deuda-det-pend-cob.sql`).

## 2. Grilla gridDetallePendCobro

- [x] 2.1 Agregar la columna visible "Estado de Deuda" (`CAMPO: ESTADO_DEUDA`) a
      `gridDetallePendCobro` (`COD_PROCESO_SISTEMA_CONTROL 11258263`) con la tool MCP
      `agregar_columna_grilla`.
- [x] 2.2 Agregar la columna oculta `ID_FILA` (`CLAVE_PRIMARIA: 1`) con `agregar_columna_grilla`.
- [x] 2.3 Quitar `CLAVE_PRIMARIA` de la columna existente `COD_SERVICIO_SEPELIO`
      (`CONTROL_GRID_11258263_5`) con `modificar_columna_grilla`, dejándola oculta e informativa.
- [x] 2.4 Compilar y verificar: `compilar_y_previsualizar` sobre el formulario, esperar
      `exitoso: true`, y releer en frío `form.json`/`form.html` buscando puntualmente
      `CONTROL_GRID_11258263` para confirmar que las columnas `ESTADO_DEUDA` e `ID_FILA` existen
      con las propiedades esperadas y que `COD_SERVICIO_SEPELIO` ya no tiene `CLAVE_PRIMARIA: 1`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/funeraria_calendario_cierre.spec.js` con un caso que abra la
      modal de "Pendiente de Cobro" y verifique que la grilla `gridDetallePendCobro` muestra la
      columna "Estado de Deuda".
- [x] 3.2 Cubrir el caso de un servicio con un único crédito con cuotas impagas: una sola fila con
      `ESTADO_DEUDA` resuelto.
- [ ] 3.3 Cubrir el caso de un servicio con deuda por comprobante directo sin crédito: la fila
      correspondiente muestra `ESTADO_DEUDA` vacío.
      **Bloqueada (sin datos reales):** verificado contra PLENITEST (2026-10-20) que
      `PROC_GET_DET_PEND_COB_SERV_SEP` devuelve 0 filas de rama A (comprobante directo,
      `COD_CREDITO IS NULL`, `PENDIENTE = 1`) para la fecha usada en el resto del spec
      (`2025-05-13`) ni para ninguna otra combinación — existen 215 comprobantes sin crédito no
      anulados, pero ninguno con `PENDIENTE = 1` hoy. El desarrollador decidió dejarla sin cubrir en
      vez de fabricar un caso o testear sin dato real — revisar si en el futuro aparece un caso real
      en la instancia.

## 4. Verificación manual

- [x] 4.1 Verificar contra datos reales de la instancia un servicio con más de un crédito con
      cuotas impagas (ej. servicio con créditos `16603`/`17377` o `18860`/`18862`, usados en el
      análisis de este change): confirmar que aparecen como filas separadas en la grilla, cada una
      con su propio monto y estado de deuda, sin que ninguna se pise con la otra. Requiere
      confirmación del desarrollador, preferentemente con una captura de la modal.
      **Verificado:** captura de la modal contra PLENITEST (servicio código `103`, créditos
      `16603`/`17377`) muestra dos filas separadas, cada una con MONTO `$ 5.923.500,00` y
      `ESTADO_DEUDA: ACTIVO`, sin pisarse. Confirmado explícitamente por el desarrollador
      (2026-10-20).
