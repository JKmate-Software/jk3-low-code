## 1. Investigación previa (resuelta)

- [x] 1.1 Buscar con `search_objects`/texto otros consumidores de `PROC_COTIZAR_MONEDA` fuera de los 6
      procedures ya relevados en `fl-pesificar-articulos-sepelio-uf`.
      **Resultado:** encontrados 3 consumidores más: `PROC_BAJA_CONTRATOS_JK3` (baja de contratos,
      saldos a favor), `PROC_SET_SEMI_NC_FACTURA_JK3` y `PROC_UPD_SEMI_NC_FACTURA_JK3` (notas de
      crédito por anulación de factura) — ninguno relacionado con la pesificación de artículos de
      sepelio. `PROC_BAJA_CONTRATOS_JK3` ya tiene su propia condición de redondeo
      (`TABLA_PRECOMPILADORES.PRECOMPILADOR = 'PRJ_VALLE_UNIDOS'`), lo que confirmó que el nombre real
      del precompilador es `PRJ_VALLE_UNIDOS` (no `PRJ_VALLES_UNIDOS`, como se había asumido al abrir
      este change) y que el patrón ya usado en el código es puntual, no centralizado. Confirmado con
      el desarrollador (2026-11-02): no centralizar en `PROC_COTIZAR_MONEDA` para no afectar estos 3
      consumidores — se replica el mismo patrón puntual en los 9 procedures de este change (ver
      design.md D1).

## 2. Redondeo en los 6 procedures de alta/ajuste que ya pesifican vía `PROC_COTIZAR_MONEDA`

- [x] 2.1 Modificar `PROC_SET_ART_LLAMADA`: tras resolver `MONTO_PESIFICADO` con
      `PROC_COTIZAR_MONEDA`, si existe una fila en `TABLA_PRECOMPILADORES` con `PRECOMPILADOR IN
      ('PRJ_VALLE_UNIDOS', 'PRJ_IVAN_MARTINEZ')`, aplicar `MONTO_PESIFICADO = ROUND(MONTO_PESIFICADO)`.
      **Aplicado** en `db-scripts/llamada_art/aplicados/20261102-proc-set-art-llamada-round.sql`;
      estado previo en
      `db-scripts/llamada_art/rollback/20261102-proc-set-art-llamada-round-rollback.sql`.
- [x] 2.2 Modificar `PROC_INSERT_CALL_CEN_ART`: mismo cambio sobre `PRECIO_UNIT_PESIFICADO`.
      **Aplicado** en
      `db-scripts/llamada_art/aplicados/20261102-proc-insert-call-cen-art-round.sql`; estado previo en
      `db-scripts/llamada_art/rollback/20261102-proc-insert-call-cen-art-round-rollback.sql`.
- [x] 2.3 Modificar `PROC_REEMPLAZAR_ART_CALL_CEN`: mismo cambio sobre
      `PRECIO_UNIT_NUEVO_PESIFICADO`. **Aplicado** en
      `db-scripts/llamada_art/aplicados/20261102-proc-reemplazar-art-call-cen-round.sql`; estado
      previo en
      `db-scripts/llamada_art/rollback/20261102-proc-reemplazar-art-call-cen-round-rollback.sql`.
- [x] 2.4 Modificar `PROC_INGRESO_ARTS_SERVICIO_SEP`: mismo cambio sobre `MONTO_PESIFICADO`.
      **Aplicado** en
      `db-scripts/funeraria_art/aplicados/20261102-proc-ingreso-arts-servicio-sep-round.sql`; estado
      previo en
      `db-scripts/funeraria_art/rollback/20261102-proc-ingreso-arts-servicio-sep-round-rollback.sql`.
- [x] 2.5 Modificar `PROC_INSERT_ART_SSEP_X_PLA_MOD2`: mismo cambio sobre `V_MONTO_PESIFICADO` (dentro
      del `FOR` por artículo). **Aplicado** en
      `db-scripts/funeraria_art/aplicados/20261102-proc-insert-art-ssep-x-pla-mod2-round.sql`; estado
      previo en
      `db-scripts/funeraria_art/rollback/20261102-proc-insert-art-ssep-x-pla-mod2-round-rollback.sql`.
- [x] 2.6 Modificar `PROC_REEMPLAZAR_ART_SERV_SEP`: mismo cambio sobre
      `PRECIO_UNIT_NUEVO_PESIFICADO`. **Aplicado** en
      `db-scripts/funeraria_art/aplicados/20261102-proc-reemplazar-art-serv-sep-round.sql`; estado
      previo en
      `db-scripts/funeraria_art/rollback/20261102-proc-reemplazar-art-serv-sep-round-rollback.sql`.

## 3. Redondeo en los 3 procedures que calculan la cotización a mano (sin invocar `PROC_COTIZAR_MONEDA`)

- [x] 3.1 Modificar `PROC_TRASL_VALOR_ART_LLAMADA`: tras calcular `V_NUEVO_TOTAL_DESTINO`
      (`DATOS_MONEDA` + multiplicación inline, SIN CAMBIOS), aplicar la misma condición de
      `TABLA_PRECOMPILADORES` + `ROUND`. Sin invocar `PROC_COTIZAR_MONEDA` (design.md Decision D2).
      **Aplicado** en
      `db-scripts/llamada_art/aplicados/20261102-proc-trasl-valor-art-llamada-round.sql`; estado
      previo en
      `db-scripts/llamada_art/rollback/20261102-proc-trasl-valor-art-llamada-round-rollback.sql`.
- [x] 3.2 Modificar `PROC_TRASL_VALOR_ART_SEP`: mismo cambio. **Aplicado** en
      `db-scripts/funeraria_art/aplicados/20261102-proc-trasl-valor-art-sep-round.sql`; estado previo
      en `db-scripts/funeraria_art/rollback/20261102-proc-trasl-valor-art-sep-round-rollback.sql`.
- [x] 3.3 Modificar `PROC_RECOTIZAR_ART_COBERTURA`: mismo cambio sobre `V_MONTO_NUEVO`. **Aplicado**
      en
      `db-scripts/facturacion_serv_sepelio/aplicados/20261102-proc-recotizar-art-cobertura-round.sql`;
      estado previo en
      `db-scripts/facturacion_serv_sepelio/rollback/20261102-proc-recotizar-art-cobertura-round-rollback.sql`.

## 4. Aplicación

- [x] 4.1 Pedir confirmación explícita del desarrollador antes de ejecutar los 9 scripts de
      `pendientes/` (orden libre entre sí — cada uno es independiente, ver design.md Migration Plan).
      Tras aplicarlos, mover cada archivo a su `aplicados/` con prefijo de fecha.
      **Resultado:** confirmado y aplicado en DESARROLLO (2026-11-02) con `firebird-desarrollo`, los 9
      scripts sin errores, en orden 2.1→2.6, 3.1→3.3. Todos movidos a `aplicados/`.

## 6. Homogeneización: migrar los 3 procedures de traslado/recotización a `PROC_COTIZAR_MONEDA`

Pedido del desarrollador tras ver aplicada la sección 3: que los 9 procedures deleguen todos de la
misma forma (design.md Decision D2 revisada), en vez de 6 vía `PROC_COTIZAR_MONEDA` y 3 con cálculo
manual.

- [x] 6.1 Modificar `PROC_TRASL_VALOR_ART_LLAMADA`: el monto extranjero combinado pasa a cotizarse
      invocando `PROC_COTIZAR_MONEDA` en vez de `DATOS_MONEDA` + multiplicación inline; el `ROUND`
      condicionado se mantiene igual, ahora sobre ese resultado. **Aplicado** en
      `db-scripts/llamada_art/aplicados/20261102-proc-trasl-valor-art-llamada-usa-cotizar-moneda.sql`;
      estado previo (versión con `ROUND` inline) en
      `db-scripts/llamada_art/rollback/20261102-proc-trasl-valor-art-llamada-usa-cotizar-moneda-rollback.sql`.
- [x] 6.2 Modificar `PROC_TRASL_VALOR_ART_SEP`: mismo cambio. **Aplicado** en
      `db-scripts/funeraria_art/aplicados/20261102-proc-trasl-valor-art-sep-usa-cotizar-moneda.sql`;
      estado previo en
      `db-scripts/funeraria_art/rollback/20261102-proc-trasl-valor-art-sep-usa-cotizar-moneda-rollback.sql`.
- [x] 6.3 Modificar `PROC_RECOTIZAR_ART_COBERTURA`: mismo cambio sobre `V_MONTO_NUEVO`. **Aplicado**
      en
      `db-scripts/facturacion_serv_sepelio/aplicados/20261102-proc-recotizar-art-cobertura-usa-cotizar-moneda.sql`;
      estado previo en
      `db-scripts/facturacion_serv_sepelio/rollback/20261102-proc-recotizar-art-cobertura-usa-cotizar-moneda-rollback.sql`.
- [x] 6.4 Pedir confirmación explícita del desarrollador antes de ejecutar los 3 scripts (orden libre
      entre sí). Tras aplicarlos, mover cada archivo a su `aplicados/` con prefijo de fecha.
      **Resultado:** confirmado y aplicado en DESARROLLO (2026-11-02), los 3 scripts sin errores.

## 5. Verificación manual

Sin cambios de JS ni de controles en ningún formulario — no aplica Playwright ni Testing con Claude in
Chrome para este change (es exclusivamente lógica de BD).

- [ ] 5.1 Para un proyecto distinto de `PRJ_VALLE_UNIDOS`/`PRJ_IVAN_MARTINEZ` (p. ej. PLENITEST),
      confirmar que un alta/ajuste/traslado de artículo en UF sigue dando el mismo monto pesificado que
      antes de este change (sin redondeo) — `TABLA_PRECOMPILADORES` de PLENITEST no tiene fila para
      ninguno de los dos, así que el comportamiento actual ya sirve de control negativo.
- [ ] 5.2 Confirmar con el desarrollador, contra una base real de `PRJ_VALLE_UNIDOS` o
      `PRJ_IVAN_MARTINEZ` (o insertando una fila de prueba en `TABLA_PRECOMPILADORES` si no hay
      acceso), que un alta de artículo en moneda distinta de la local queda con el monto pesificado
      redondeado a entero.
- [ ] 5.3 Confirmar que un traslado de valor entre artículos de la misma moneda no-local, y la
      recotización al facturar, también quedan redondeados para esos dos proyectos.
- [ ] 5.4 Confirmar que `PROC_BAJA_CONTRATOS_JK3`, `PROC_SET_SEMI_NC_FACTURA_JK3` y
      `PROC_UPD_SEMI_NC_FACTURA_JK3` no cambiaron de comportamiento (no fueron tocados por este
      change).
