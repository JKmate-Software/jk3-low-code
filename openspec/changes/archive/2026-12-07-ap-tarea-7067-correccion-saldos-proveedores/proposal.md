**Tarea JKmate:** #7067 -- Analizar saldo de proveedor que no descuenta pagos en ficha pago a proveedores (Oasis Norte)
**Ticket JKmate:** #70792 -- VERIFICACION FICHA PAGO A PROVEEDOR

# Proposal

## Why

En Oasis Norte, la ficha `1111210176-pagoaproveedores` muestra deuda de proveedor que no existe: el
cliente lo percibe como "los pagos no descuentan del saldo". El análisis sobre la copia `oasis`
(17/09/2026) encontró tres inconsistencias de datos en la cuenta corriente de proveedores:

1. **Cuota pendiente que no cuadra con el crédito**: 41 créditos de 27 proveedores tienen el pago
   pendiente inflado ×100 respecto del saldo real. Ejemplo: crédito 3969, factura de 238.559,36 con
   cuota pendiente de 23.855.936; crédito 4042, factura de 20.000.000,46 pagada completa y aun así
   pendiente de 1.980.000.045,54. En total suman ~3.440 millones de deuda que no existe. Todos son
   créditos de una sola cuota. En DESARROLLO no hay casos ×100, pero sí 15 créditos cuyo pendiente no
   cuadra: redondeos de ±0,01, pagados completos con pendiente sobrante, pagado mayor que el monto,
   un crédito al que le falta el pendiente (8659) y créditos de varias cuotas.
2. **Cuota pagada con un movimiento revertido**: MATERIALES FTP S.A., crédito 3993, pago 1
   (299.467,13) sigue cancelado con el movimiento 234418, revertido por el 234620.
3. **Saldo a favor de un pago revertido**: SPINELLI ALBERTO SA, saldo a favor 137 (1.038.180) del
   movimiento 245176, revertido por el 245179. El pago se volvió a cargar (245181) e imputó la cuota,
   pero el saldo quedó vivo y aparece en "Pendiente de imputar".

Hace falta corregir esos datos en la base del cliente de forma controlada y repetible: no hay un
script único, porque los casos siguen apareciendo hasta que se actualice el proceso (change
`ap-tarea-7067-actualizacion-pagos-reversion-oasis`).

## What Changes

- Formulario nuevo `correccion_saldos_proveedores`, de uso interno de soporte/IT (no es para el
  usuario final), que lista las inconsistencias de la cuenta corriente de proveedores (los tres
  tipos de arriba), filtrables por proveedor, con el detalle actual y el valor corregido de cada una.
- El operador de soporte elige qué casos corregir seleccionando las filas, y los corrige en una sola
  operación:
  - **Saldo a favor de pago revertido/anulado**: se borra, igual que lo hace hoy
    `PROC_SET_REVERTIR_MOV_FONDO_JK3` en una reversión correcta.
  - **Cuota pagada con movimiento revertido/anulado** y **cuota pendiente que no cuadra**: se rearma la
    cuota del crédito: el pago revertido queda sin pagar, cada pago cancelado queda con su saldo
    previo coherente y el saldo real (monto del crédito menos lo pagado) queda en un único pago
    pendiente al final.
- También se listan y se pueden corregir las diferencias de redondeo de ±0,01 y los créditos a los
  que les falta el pendiente. En estos últimos, el rearmado agrega un pago pendiente con el saldo, o
  sea que vuelve a generar deuda: el operador lo ve en la fila antes de elegirla.
- Los casos que no se pueden corregir solos (créditos de varias cuotas, pagado mayor que el monto,
  saldo a favor ya consumido) se listan con el motivo y no se pueden seleccionar.
- Cada corrección queda registrada con el estado anterior y el nuevo, para auditoría y para poder
  volver atrás a mano.

## Capabilities

### New Capabilities
- `correccion_saldos_proveedores/inconsistencias-cuenta-corriente-proveedor`: detección y corrección
  de saldos a favor y cuotas de proveedores inconsistentes con sus pagos y reversiones, con registro
  del estado previo.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario nuevo**: `JK3-ADA/Forms/<cod>-correccion_saldos_proveedores/` (se crea con
  `crear_formulario` vía `jkmate-form-catalogo`; el código de proceso lo asigna la creación).
- **Tools MCP**: `crear_formulario`, `crear_control`, `agregar_columna_grilla`,
  `crear_evento_formulario`, `crear_evento_control`, `crear_webservice_desde_procedure`,
  `linkear_webservice_formulario`, `compilar_y_previsualizar`.
- **Cambios de BD** (scripts en `db-scripts/correccion_saldos_proveedores/pendientes/`), todo objeto
  nuevo, sin modificar existentes:
  - Tabla `CORRECCIONES_SALDOS_PROV` + generador `GEN_CORRECCIONES_SALDOS_PROV`.
  - SPs públicos `PROC_LIST_INCONS_SALDOS_PROV` y `PROC_UPD_INCONS_SALDOS_PROV`.
  - SPs privados `PRV_GET_INCONS_SALDOS_PROV`, `PRV_CORR_SALDO_FAVOR_PROV` y
    `PRV_REARMAR_CUOTA_PROV`.
  - Datos que corrige al usarse (no por script): `SALDOS_A_FAVOR_PROV` (DELETE) y
    `CUOTAS_PROVEEDORES` (UPDATE/INSERT de pagos del crédito).
- **Dependencias nuevas en `dependencias.json`**: webservices `PROC_LIST_INCONS_SALDOS_PROV`,
  `PROC_UPD_INCONS_SALDOS_PROV` y `PROC_GET_PROVEEDOR_X_FILTRO` (existente, el mismo dataset del
  selector de proveedor de `1111210176-pagoaproveedores`).
- **Sin modificación de objetos existentes**: no aplica `JKMT_DONDE_SE_USA`.
- **Relación**: independiente de `ap-tarea-7067-actualizacion-pagos-reversion-oasis` (no usa
  `PROC_DESIMPUTAR_CUOTA_PROV` ni `PRV_ACT_SALDO_FAVOR_PROV`, cuyas versiones difieren entre
  DESARROLLO y Oasis). Mientras ese change no se despliegue en Oasis pueden aparecer casos nuevos;
  el formulario se puede volver a usar.
- **Despliegue en Oasis**: fuera de este change. Sube por el repositorio central de migraciones
  (ClienteFlutterMigraciones) y el VCS de formularios, con su propia confirmación.
