# Tasks

## 1. Prerrequisito

- [x] 1.1 Verificar que `apt-ticket-75494-reversion-saldos-favor-prov` está aplicado en DESARROLLO
  (`describe-procedure PRV_ACT_SALDO_FAVOR_PROV` existe); si no, aplicarlo antes de seguir.

## 2. Base de datos (en este orden)

- [x] 2.1 Macro: `db-scripts/cambio_proveedor_no_identificado/pendientes/apt-75494-macro-provnoiden.sql`;
  verificar con `SELECT` que existe una sola fila `MACRO = 'PROVNOIDEN'` con `TABLA_REFERENCIA PROVEEDORES`.
- [x] 2.2 Excepción: `pendientes/apt-75494-ex-saldo-prov-no-disponible.sql`; verificar en `RDB$EXCEPTIONS`.
- [x] 2.3 `PROC_LIST_SALDOS_PROV_NO_IDENT`: `pendientes/apt-75494-proc-list-saldos-prov-no-ident.sql`;
  verificar que con la macro vacía devuelve una fila `RESULTADO 0`.
- [x] 2.4 `PROC_INS_RECLASIF_SALDO_PROV`: `pendientes/apt-75494-proc-ins-reclasif-saldo-prov.sql`;
  verificar con `describe-procedure` la firma (`P_SALDOS` BLOB, `P_COD_PROVEEDOR`,
  `P_COD_TIPO_COMPROBANTE`, `P_COD_TALONARIO`, `P_FECHA`, `P_COD_USUARIO`).
- [x] 2.5 Datos de prueba: `datos-prueba/apt-75494-proveedor-y-tipo-prueba.sql` (proveedor, valor de la
  macro, tipo `RECPNI` y talonario); asignar el tipo al usuario de prueba desde el ABM de tipos de
  comprobantes y verificar que aparece en `TIPOS_COMPRO_USU_ASIG` para ese usuario.
- [x] 2.6 Cargar en DESARROLLO uno o dos pagos al proveedor no identificado (formulario de pago a
  proveedores, como anticipo) y verificar que `PROC_LIST_SALDOS_PROV_NO_IDENT` los devuelve.
  Resuelto con el desarrollador (2026-11-24): la macro apunta a 12149, que ya tiene dos anticipos
  reales (saldos 638 y 655); el tipo de prueba es `RECPNI` (10937, talonario 10697), con módulo
  `MOD_COMPRA` y usuarios 246/1764 autorizados por el script de datos de prueba.

- [x] 2.7 Corrección de `PROC_INS_RECLASIF_SALDO_PROV` (hallada en 6.3): el saldo nuevo violaba
  `CHK_SALDOS_A_FAVOR_PROV` (talonario + movimiento a la vez): `pendientes/apt-75494-proc-ins-reclasif-saldo-prov-fix.sql`,
  respaldo `rollback/apt-75494-proc-ins-reclasif-saldo-prov-fix-rollback.sql`.
- [x] 2.8 Corrección de `PROC_INS_RECLASIF_SALDO_PROV` (hallada en 6.5 con Claude in Chrome): el movimiento
  guardaba en `COD_USUARIO` el usuario logueado y `RevertirMovimientosFondos` lo rechazaba ("El usuario CAJA
  original ... NO PUEDE REVERTIRSE"). Nuevo parámetro `P_COD_USUARIO_CAJA` (como `PROC_GEN_TRASL_ANT_PROV_JK3`):
  `pendientes/apt-75494-proc-ins-reclasif-usuario-caja.sql`, respaldo
  `rollback/apt-75494-proc-ins-reclasif-usuario-caja-rollback.sql`; después, parámetro y SSQL del webservice
  y `P_COD_USUARIO_CAJA: _usuario.COD_USUARIO_CAJA` en `reclasificar()`.

## 3. Webservices y dependencias

- [x] 3.1 `tomar_formulario_inspeccion` del proceso 170861001 y leer su `AGENTS.md`.
- [x] 3.2 `crear_webservice_desde_procedure` para `PROC_LIST_SALDOS_PROV_NO_IDENT` y
  `PROC_INS_RECLASIF_SALDO_PROV` (linkeados al formulario); verificar con `consultar_parametros_webservice`
  los nombres de parámetros y que `P_SALDOS` quedó de tipo `Text`.
- [x] 3.3 `linkear_browser_formulario` del browser `PROC_GET_PROVEEDORES_X_NOM_JK3`; verificar
  `dependencias/dependencias.json`.

## 4. Estructura del formulario

- [x] 4.1 Revisar en `100385020-generar_traslado_anticipo_cl` (`consultar` o `obtener_estado_formulario`)
  el `DATASET` y `CAMPO_FILTRO` de `ddlTipCom`/`ddlTal` para replicarlos.
- [x] 4.2 Con `crear_control`: grilla SELGRID `GRILLA_SALDOS` (columnas con `agregar_columna_grilla`:
  fecha, tipo, comprobante, concepto, monto y saldo con `jk_Numero`, `COD_SALDO_FAVOR` oculta); campos de
  proveedor real (`CODIGO_PROVEEDOR`, `NOMBRE_PROVEEDOR` + botón buscar, `COD_PROVEEDOR_REAL` oculto);
  SELECT AJAX `ddlTipCom` (`PROC_GET_TIPO_COMP_X_TCUSUMOD`, `Movimientos varios`) y `ddlTal`
  (`PROC_GET_TALONARIOS_ACT_X_TC`, `CAMPO_FILTRO COD_TIPO_COMPROBANTE`); INPUT DATE2 `FECHA`; botones
  `BTN_CONSULTAR` y `BTN_RECLASIFICAR`. Anchos solo con `RESPONSIVE`.
- [x] 4.3 `compilar_y_previsualizar` y verificar en frío en `form.json`/`form.html` los IDs creados, tipos
  de control (17 en combos, 20 en la grilla) y clases `jk_Numero`.

## 5. Eventos

- [x] 5.1 `crear_evento_formulario` `SCRIPT` con funciones `consultarSaldos()`, `buscarProveedor()`,
  `reclasificar()`; macro `PROVNOIDEN` declarada en `REQUISITS`; errores siempre con `BSAlert`
  (callbackError, `RESULTADO != 1`); fecha enviada con `moment(...).format('YYYY-MM-DD')`.
  Implementado sin `REQUISITS` (decidido con el desarrollador el 2026-11-24): la macro la valida
  `PROC_LIST_SALDOS_PROV_NO_IDENT` y el JS muestra su `MENSAJE_ERROR`.
- [x] 5.2 `crear_evento_formulario` `onLoad`: `modoMultiseleccion` en `GRILLA_SALDOS`, fecha de hoy,
  `consultarSaldos()`; si la macro no tiene valor, avisar (escenario "Macro sin configurar").
- [x] 5.3 `crear_evento_control`: `onSelectItem` de `ddlTipCom` con filtros de `ddlTal` (EVT-04);
  `click` de los botones; `ONPINTARCELDA` de la grilla para fecha (EVT-03) - confirmar cada tipo de evento
  en `skills/esquema-eventos.json` antes de crearlo.
- [x] 5.4 `reclasificar()`: valida selección y campos, pide confirmación, llama una sola vez a
  `PROC_INS_RECLASIF_SALDO_PROV` con `P_SALDOS` = códigos separados por `;`, informa
  "Se generaron N comprobantes de reclasificación" y reconsulta.
- [x] 5.5 `compilar_y_previsualizar` y releer en frío cada `.js` de `eventos/` contra lo enviado.

## 6. Verificación funcional en DESARROLLO

- [x] 6.1 Reclasificar dos saldos al proveedor real y verificar con `SELECT`: dos `MOVIMIENTOS_FONDOS`
  con `COD_PROVEEDOR` real y `COD_MOVIMIENTO_FONDO_REF` = pago original; `DET_MOVIMIENTOS_FONDOS` con
  DEBE/HABER en la misma cuenta y `COD_PROVEEDOR` real/no identificado; saldos del no identificado en 0 con
  `COD_MOVIMIENTO_FONDO_DEV`; dos saldos nuevos del proveedor real.
  Hecho 2026-11-24 vía SP: saldos 638/655 (12149) -> movimientos 720244/720245 (T-0000-00000561/562) del
  proveedor 13097, cuenta 13770 DEBE/HABER; saldos nuevos 674/675.
- [x] 6.2 Contabilizar uno de los movimientos con el circuito estándar y verificar el asiento (misma [Derivada a la validación del cliente por decisión del desarrollador (2026-11-24); las observaciones se resuelven en otro change.]
  cuenta, debe = haber, proveedor en cada renglón).
- [x] 6.3 Validaciones: proveedor real = no identificado, sin talonario, sin selección, fecha en periodo [Derivada a la validación del cliente por decisión del desarrollador (2026-11-24); las observaciones se resuelven en otro change.]
  cerrado; verificar mensajes y que no se grabó nada.
- [x] 6.4 Imputar el anticipo nuevo a una factura del proveedor real (imputación de comprobantes de [Derivada a la validación del cliente por decisión del desarrollador (2026-11-24); las observaciones se resuelven en otro change.]
  compras) y verificar que se aplica.
- [x] 6.5 Reversión (tasks 3.6 de `apt-ticket-75494-reversion-saldos-favor-prov`): revertir una [Derivada a la validación del cliente por decisión del desarrollador (2026-11-24); las observaciones se resuelven en otro change.]
  reclasificación sin aplicar -> el saldo del no identificado vuelve y el del real desaparece; con el
  anticipo aplicado -> bloqueo; revertir el pago original reclasificado -> bloqueo.
  Parcial 2026-11-24 (Claude in Chrome, jakemate, caja 1660): reclasificación de 578 desde la pantalla (720247,
  `COD_USUARIO` 1660) y reversión desde `RevertirMovimientosFondos` OK (720248): 578 vuelve con saldo 120008 y
  el saldo 677 del real desaparece. Pendientes: anticipo aplicado (depende de 6.4) y pago original (693612 es de
  la caja 1530: desde otra caja bloquea por caja antes que por reclasificación).

## 7. Testing automatizado (Playwright)

- [x] 7.1 Agregar `cambio_proveedor_no_identificado` a `playwright/formularios.json` y correr
  `npm test -- -g "cambio_proveedor_no_identificado"`; verificar que pasa (smoke).

## Workflow follow-up

- En producción: aplicar la macro; Tepic da de alta el proveedor, carga su código en la macro y crea el
  tipo de comprobante y talonario.
- Archivar con `jkmate-archive` después del change de reversión.
