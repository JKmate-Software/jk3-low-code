## Purpose

Mostrar en `abm/funeraria_calendario_cierre` tres indicadores de recaudación de servicios de
sepelio (cobrado del mes, cobrado del día, pendiente de cobro), calculados por un procedure que
distingue explícitamente lo facturado de lo efectivamente cobrado.

## ADDED Requirements

### Requirement: Indicadores de recaudación visibles en el calendario de cierre
El formulario `abm/funeraria_calendario_cierre` SHALL mostrar 3 controles `HTMLBOX` con estilo
visual diferenciado (colores) que reflejan recaudación de servicios de sepelio a la fecha vigente
del calendario: recaudación total del mes, recaudación del día, y pendiente de cobro.

#### Scenario: Carga de los indicadores al abrir el formulario
- **WHEN** el usuario abre `abm/funeraria_calendario_cierre`
- **THEN** el evento `onLoad` del formulario ejecuta el webservice
  `PROC_GET_RECAUDACION_SERV_SEP` con la fecha vigente del calendario
- **AND** los 3 controles HTMLBOX muestran los valores recibidos, formateados como moneda vía
  `PROC_GET_FORMATO__MONEDA`

#### Scenario: Los valores nunca quedan hardcodeados
- **WHEN** se inspecciona el JS del evento que carga los indicadores
- **THEN** los 3 valores provienen únicamente de la respuesta de
  `WebserviceJKMT.Ejecutar("PROC_GET_RECAUDACION_SERV_SEP", ...)`, sin ningún valor estático en el
  HTML/JS del control

### Requirement: Cálculo de recaudación distingue facturado de cobrado
El procedure `PROC_GET_RECAUDACION_SERV_SEP` SHALL devolver, para una fecha de referencia dada,
el total facturado del mes, el total cobrado del mes, el total cobrado del día, y el total
pendiente de cobro — como columnas separadas, nunca como un único total ya neteado entre
facturación y cobranza.

#### Scenario: Comprobante cobrado directamente (no financiado)
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`,
  `COD_CREDITO` nulo y `PENDIENTE = 0`, con `FECHA` dentro del mes de referencia
- **THEN** su `TOTAL` se suma tanto al facturado del mes como al cobrado del mes

#### Scenario: Comprobante financiado con cuotas parcialmente pagas
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`, financiado
  (`COD_CREDITO` no nulo), cuya `FECHA` cae en el mes de referencia, y tiene algunas `CUOTAS` con
  `FECHA_PAGO` no nula dentro de ese mes y otras sin pagar
- **THEN** el total del comprobante se suma íntegro al facturado del mes
- **AND** solo la suma de las cuotas con `FECHA_PAGO` dentro del mes se suma al cobrado del mes
- **AND** la diferencia entre ambos queda reflejada en el pendiente de cobro del mes

#### Scenario: Comprobante anulado no afecta ningún total
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo y `ANULADO = 1`
- **THEN** su `TOTAL` no se incluye ni en el facturado ni en el cobrado ni en el pendiente de
  ningún período

#### Scenario: Cobrado del día usa la fecha de pago, no la fecha de facturación
- **WHEN** un comprobante se facturó en una fecha anterior al día de referencia, y una o más de
  sus cuotas tienen `FECHA_PAGO` igual al día de referencia
- **THEN** el monto de esas cuotas se incluye en el cobrado del día de referencia, aunque el
  comprobante no se haya facturado ese mismo día
