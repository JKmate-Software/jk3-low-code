**Tarea JKmate:** #6849 -- Validar total exacto del movimiento de fondos en movimientosfondos y PROC_PROCESAR_PAGOS_YF

# Proposal

## Why

Regla de negocio: el total de un movimiento de fondos abierto desde otro formulario tiene que coincidir siempre, sin excepción, con el importe que le pasa el formulario llamador (`movFondo.Total`). Desde el 2026-03-30 (versión VCS 27893 del evento `FORM_SCRIPTS` de `abm/movimientosfondos`) la validación de `DatosValidosParaGrabar` solo rechaza importes **menores** al total. Por eso se puede grabar un cobro **mayor** al de las cuotas: en `abm/imputyfacturacion` las cuotas se imputan por su `CANCELA`, y el excedente queda en caja sin imputar, sin saldo a favor y con un recibo que no cuadra con lo imputado. El backend tampoco controla nada: `PROC_PROCESAR_PAGOS_YF` nunca compara el total del movimiento contra lo imputado.

## What Changes

- `abm/movimientosfondos` (`DatosValidosParaGrabar`): cuando recibe `movFondo.Total > 0`, la suma del Debe y la del Haber deben ser **exactamente iguales** a `movFondo.Total`. Se rechaza tanto el importe menor como el mayor. **BREAKING** para los formularios llamadores que hoy aceptan un importe mayor.
- `PROC_PROCESAR_PAGOS_YF`: validación nueva, **antes de cualquier escritura**. Si el movimiento de la corrida todavía está en las tablas semi (`SEMI_MOVIMIENTOS_FONDOS`), exige `SUM(DEBE) = SUM(HABER) = Σ CANCELA` de las cuotas seleccionadas en `SEMI_PAGOS_MOSTRADOR` para la `COD_TRANSACCION`. Si no coinciden, devuelve `RESULTADO = 0` y `ERROR` con el detalle, y sale sin grabar nada. No cambia la firma.
- La validación del SP no se aplica en dos casos:
  - El camino de saldo a favor: reutiliza un movimiento ya grabado y no tiene semi.
  - Las instalaciones con precompilador `PRJ_SANAGUS_TUC` (promociones): ahí el descuento de la promoción no se graba en `SEMI_PAGOS_MOSTRADOR` y el total esperado lo valida solo el formulario.

## Capabilities

### New Capabilities
- `movimientos_fondos/total-movimiento-exacto`: un movimiento de fondos abierto desde otro formulario con un total informado solo se graba si el Debe y el Haber suman exactamente ese total.
- `imputyfacturacion/validacion-total-movimiento-cobro`: el proceso de imputación y facturación rechaza la corrida si el movimiento de fondos del cobro no coincide con lo que se imputa a las cuotas.

### Modified Capabilities
<!-- Ninguna: ninguna spec vigente cubre la validación del total del movimiento. -->

## Impact

- **Código / formulario afectado**:
  - `JK3-ADA/Forms/1002011621-movimientosfondos/eventos/1002011621-FORM_SCRIPTS.js`, función `DatosValidosParaGrabar`. Es edición de un evento existente sobre el VFS: no hace falta tool MCP de estructura.
  - `abm/imputyfacturacion` (1111111704) no cambia de código: consume la validación nueva del SP vía `setProcesarPagosYF`, cuyo `ERROR` ya se muestra en `continuarMovimientoFondoGuardado`.
- **Tools MCP**: ninguna de estructura. Solo `compilar_y_previsualizar` de `movimientosfondos` después de editar el evento.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_PROCESAR_PAGOS_YF`, con la misma firma y solo lógica nueva al inicio. Script en `db-scripts/imputyfacturacion/pendientes/proc-procesar-pagos-yf-valida-total-mov.sql` (el SP es el motor de `abm/imputyfacturacion`) y rollback previo. Sin cambios de esquema.
- **Dependencias nuevas**: ninguna.
- **Consumidores de `PROC_PROCESAR_PAGOS_YF`** (`JKMT_DONDE_SE_USA`):
  - `abm/imputyfacturacion` (riesgo MEDIO): lo usa vía el webservice `setProcesarPagosYF`. Cambia solo la lógica interna y la firma queda igual. Las corridas cuyo movimiento no cuadra con Σ `CANCELA` pasan a devolver `ERROR`.
- **Formularios que abren `abm/movimientosfondos` con `AbreDesdeOtroForm` y `movFondo.Total`** (riesgo MEDIO, cambio de comportamiento: dejan de aceptar un movimiento por un importe mayor al informado):
  - `abm/imputyfacturacion` (1111111704)
  - `abm/rendicionValoresCobrador` (10082105)
  - `abm/notas_creditos_facturas` (100841324)
  - `abm/facturacion_convenio_fact_individual` (111161005)
  - `abm/pagoreembolsovisacion` (111741475)
  - `abm/facturacion_cesiones` (111741632)
  - `abm/facturacion_serv_sepelio` (1000110353)
  - `abm/ordenescompra` (1002011537)
  - `abm/EmisiondeComprobantes` (1008010209)
  - `abm/pagoaproveedores` (1111210176)
  - `abm/GestorPagosTrans` (1111210275)
  - `abm/otorgamiento_servicio` (1119011565)
  - `abm/FacturaConvenio` (1120810222)
  - `abm/LiquidacionPaciente` (1120810245)
  - `abm/emisioncomprobantev2` (1126613961)
- **Origen del comportamiento a revertir**: versión 27893 (2026-03-30) del desarrollador `DENCINADEV-PROMED`, base vcs. Si Promed depende de cobrar de más, lo pierde. Por la regla de negocio confirmada no se exceptúa.
