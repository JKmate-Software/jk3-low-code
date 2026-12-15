**Tarea JKmate:** #6895 -- Analizar reasignación de anticipos de proveedor no identificado (Tepic)
**Ticket JKmate:** #75494 -- Proveedor no identificado

# Proposal

## Why

Tepic registra pagos anticipados a proveedores que todavía no puede identificar. Necesita cargarlos a un
proveedor especial "PROVEEDOR NO IDENTIFICADO" y, cuando sabe quién es el proveedor real, pasarle ese
anticipo para imputarlo a sus facturas. Para clientes ya existe algo parecido
(`abm/cambioClientesCobroNoImputado`), pero esa versión cambia el cliente directamente en el cobro.
Para proveedores, Tepic necesita un comprobante contable de reclasificación (ticket 75494).

## What Changes

- Macro nueva `PROVNOIDEN` en `CONFIGURACION_GENERAL` que identifica al proveedor no identificado
  (en producción se crea solo la macro; el proveedor lo da de alta Tepic y lo configura).
- Formulario `cambio_proveedor_no_identificado` (proceso 170861001, hoy vacío): lista los saldos a favor
  vigentes del proveedor no identificado con selección múltiple, pide proveedor real, tipo de comprobante
  (`Movimientos varios`), talonario y fecha, y reclasifica.
- Por cada saldo elegido, un movimiento de fondos nuevo a nombre del proveedor real, con la misma cuenta de
  anticipo en el DEBE (proveedor real) y en el HABER (proveedor no identificado), vinculado al pago
  original por `COD_MOVIMIENTO_FONDO_REF`. El saldo del no identificado queda en 0 y el proveedor real
  recibe un anticipo nuevo por el mismo importe.
- SPs nuevos: `PROC_LIST_SALDOS_PROV_NO_IDENT` y `PROC_INS_RECLASIF_SALDO_PROV`.

## Capabilities

### New Capabilities
- `cambio_proveedor_no_identificado/reclasificacion-saldo-favor-proveedor`: reclasificar saldos a favor
  del proveedor no identificado al proveedor real mediante un comprobante de reclasificación.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/170861001-cambio_proveedor_no_identificado` (hay que tomarlo con
  `tomar_formulario_inspeccion`; hoy no está montado). Formulario de referencia de UX:
  `JK3-ADA/Forms/1118515005-cambioClientesCobroNoImputado`; de combos tipo/talonario:
  `100385020-generar_traslado_anticipo_cl`.
- **Tools MCP**: `tomar_formulario_inspeccion`, `crear_control`, `modificar_control`,
  `agregar_columna_grilla`, `crear_evento_formulario`, `crear_evento_control`,
  `crear_webservice_desde_procedure`, `modificar_webservice`, `agregar_parametro_webservice`,
  `linkear_browser_formulario`, `compilar_y_previsualizar`.
- **Cambios de BD** (`db-scripts/cambio_proveedor_no_identificado/`):
  - `pendientes/`: macro `PROVNOIDEN` (INSERT de catálogo, también para producción),
    `PROC_LIST_SALDOS_PROV_NO_IDENT` y `PROC_INS_RECLASIF_SALDO_PROV` (nuevos).
  - `datos-prueba/`: tipo de comprobante `RECPNI` con su talonario, módulo y usuarios autorizados, y la
    macro apuntando a un proveedor de DESARROLLO que ya tenga anticipos (solo DESARROLLO).
  - Sin cambios de esquema. No se modifican objetos existentes.
- **Dependencias a declarar**: webservices `PROC_LIST_SALDOS_PROV_NO_IDENT`,
  `PROC_INS_RECLASIF_SALDO_PROV`; browser `PROC_GET_PROVEEDORES_X_NOM_JK3` (existente).
- **Depende de** `apt-ticket-75494-reversion-saldos-favor-prov`: sin él, revertir una reclasificación
  deja el saldo del no identificado en 0.
- **DIOT**: sin impacto (`PROC_EXPORTAR_DIOT_BORRADOR` solo toma comprobantes tipo `Factura`).
