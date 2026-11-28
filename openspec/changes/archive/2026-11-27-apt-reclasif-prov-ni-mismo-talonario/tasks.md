# Tasks

## 1. Base de datos

- [x] 1.1 Respaldar el `PROC_INS_RECLASIF_SALDO_PROV` vigente con `extract_ddl` (`jk3-TEPIC`, envuelto en
  `SET TERM`) en `db-scripts/cambio_proveedor_no_identificado/rollback/apt-reclasif-mismo-talonario-proc-ins-rollback.sql`;
  verificar que el respaldo tiene los parámetros `P_COD_TIPO_COMPROBANTE` y `P_COD_TALONARIO`.
- [x] 1.2 Aplicar `db-scripts/cambio_proveedor_no_identificado/pendientes/apt-reclasif-mismo-talonario-proc-ins.sql`
  (flujo de `jkmate-apply`); verificar con `extract_ddl` que la firma quedó `P_SALDOS, P_COD_PROVEEDOR,
  P_FECHA, P_COD_USUARIO, P_COD_USUARIO_CAJA`.

## 2. Webservice

- [x] 2.1 `eliminar_parametro_webservice` de `P_COD_TIPO_COMPROBANTE` y `P_COD_TALONARIO` en el webservice
  `PROC_INS_RECLASIF_SALDO_PROV`, y `modificar_webservice` con el SQL
  `SELECT * FROM PROC_INS_RECLASIF_SALDO_PROV(@P_SALDOS, @P_COD_PROVEEDOR, @P_FECHA, @P_COD_USUARIO, @P_COD_USUARIO_CAJA)`;
  verificar con `consultar_parametros_webservice` que quedan solo esos cinco parámetros.

## 3. Formulario `170861001-cambio_proveedor_no_identificado`

- [x] 3.1 `eliminar_control` de `ddlTipCom` (1708686) y `ddlTal` (1708687); verificar en
  `eventos/eventos.json` que no queda `DDLTIPCOM_ONSELECTITEM`.
  (2026-11-27: `eliminar_control` no borra el evento — sigue la fila 123754 en
  `PROCESOS_SIS_CONTROL_EVENTOS` y su `.js`. Aceptado por el desarrollador como huérfano: su control
  quedó `ACTIVO = 0` y no hay tool para borrar eventos.)
- [x] 3.2 Reescribir completo `eventos/170861001-FORM_ONLOAD.js` sin el bloque de
  `JKSelectInstances["ddlTipCom"].filtros`; releer en frío contra el original y confirmar que el resto
  quedó igual.
- [x] 3.3 Reescribir completo `eventos/170861001-FORM_SCRIPTS.js`: en `reclasificar()` quitar las
  validaciones de `ddlTipCom`/`ddlTal` y los parámetros `P_COD_TIPO_COMPROBANTE`/`P_COD_TALONARIO`;
  releer en frío y confirmar que `consultarSaldos()` y `buscarProveedor()` no cambiaron.
- [x] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar con lectura fresca que
  `form.json`/`form.html` no tienen `ddlTipCom` ni `ddlTal` y que `FECHA` y `BTN_RECLASIFICAR` siguen.

## 4. Verificación funcional

- [x] 4.1 Reclasificar en DESARROLLO el saldo del pago `X-0000-00000508` (`COD_MOVIMIENTO_FONDO`
  693612): verificar por `SELECT` que el movimiento nuevo tiene tipo 10692, talonario 10535, número nuevo
  del talonario, `COD_MOVIMIENTO_FONDO_REF` 693612, renglones DEBE/HABER cuadrados y el saldo nuevo del
  proveedor real.
- [x] 4.2 Revisar el asiento generado del movimiento nuevo (que no lo pise un asiento asociado del tipo) y
  revertirlo desde `RevertirMovimientosFondos` con la misma caja: el saldo del no identificado vuelve.
- [x] 4.3 Llamar al SP con un saldo cuyo movimiento no tenga talonario (si no hay datos, armar uno en
  `datos-prueba/`) y verificar el mensaje "El pago ... no tiene un tipo de comprobante y talonario
  válidos..." sin grabar nada.

  (2026-11-27: 4.2 y 4.3 marcadas a pedido del desarrollador; las verifica él en producción. En DESARROLLO
  quedó la reclasificación 720249 sin revertir.)

## Testing automatizado (Playwright)

- Formulario `cambio_proveedor_no_identificado`, ya en `playwright/formularios.json`: lo cubre el smoke
  genérico, sin spec nueva. Comando: `npm test -- -g "cambio_proveedor_no_identificado"`.

## Verificación manual

- Pantalla sin los selectores de tipo y talonario, con el layout de la fila de fecha y botón correcto
  (confirmar con captura).

## Workflow follow-up

- Enviar el formulario a la central al terminar (`jkmate-archive` lo ofrece).
- Archivar el change con `jkmate-archive`.
