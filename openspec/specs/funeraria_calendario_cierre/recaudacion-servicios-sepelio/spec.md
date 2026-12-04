# recaudacion-servicios-sepelio Specification

## Purpose

Mostrar en `abm/funeraria_calendario_cierre` tres indicadores de recaudación de servicios de
sepelio (cobrado del mes, cobrado del día, pendiente de cobro), calculados por un procedure que
distingue explícitamente lo facturado de lo efectivamente cobrado.

## Requirements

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
pendiente de cobro histórico — como columnas separadas. El pendiente de cobro NO SHALL calcularse
como `facturado del mes - cobrado del mes`; SHALL surgir de sumar el saldo impago de todos los
comprobantes de servicios de sepelio facturados y no anulados, sin acotar por la fecha de
facturación ni por la fecha de referencia.

#### Scenario: Comprobante cobrado directamente (no financiado)
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`,
  `COD_CREDITO` nulo y `PENDIENTE = 0`, con `FECHA` dentro del mes de referencia
- **THEN** su `TOTAL` se suma tanto al facturado del mes como al cobrado del mes

#### Scenario: Comprobante financiado con cuotas parcialmente pagas
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`, financiado
  (`COD_CREDITO` no nulo), cuya `FECHA` cae en el mes de referencia, y tiene algunas `CUOTAS` no
  anuladas con `FECHA_PAGO` no nula dentro de ese mes y otras sin pagar
- **THEN** el total del comprobante se suma íntegro al facturado del mes
- **AND** solo la suma de las cuotas no anuladas con `FECHA_PAGO` dentro del mes se suma al cobrado
  del mes

#### Scenario: Comprobante anulado no afecta ningún total
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo y `ANULADO = 1`
- **THEN** su `TOTAL` no se incluye ni en el facturado del mes, ni en el cobrado del mes, ni en el
  cobrado del día, ni en el pendiente de cobro histórico

#### Scenario: Cobrado del día usa la fecha de pago, no la fecha de facturación
- **WHEN** un comprobante se facturó en una fecha anterior al día de referencia, y una o más de
  sus cuotas no anuladas tienen `FECHA_PAGO` igual al día de referencia
- **THEN** el monto de esas cuotas se incluye en el cobrado del día de referencia, aunque el
  comprobante no se haya facturado ese mismo día

#### Scenario: Comprobante no financiado con saldo pendiente de un mes anterior
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`,
  `COD_CREDITO` nulo, `PENDIENTE = 1`, con `FECHA` anterior al mes de `P_FECHA_REFERENCIA`
- **THEN** su `TOTAL` se suma al pendiente de cobro histórico, aunque su `FECHA` no esté dentro del
  mes de referencia

#### Scenario: Comprobante financiado con saldo impago de cualquier mes
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`, financiado
  (`COD_CREDITO` no nulo), cuyas `CUOTAS` no anuladas tienen algunas `FECHA_PAGO` no nula (ya
  cobradas) y otras `FECHA_PAGO` nula (impagas), sin importar en qué mes se facturó el comprobante
  o se pagaron las cuotas
- **THEN** el pendiente de cobro histórico incluye `TOTAL` del comprobante menos la suma de las
  `CUOTAS` no anuladas con `FECHA_PAGO` no nula, sin acotar por fecha

#### Scenario: Comprobante totalmente cobrado no aporta al pendiente histórico
- **WHEN** un comprobante no financiado tiene `PENDIENTE = 0`, o uno financiado tiene la suma de
  sus `CUOTAS` no anuladas con `FECHA_PAGO` no nula igual a su `TOTAL`
- **THEN** ese comprobante no aporta nada al pendiente de cobro histórico

#### Scenario: Cuota anulada no reduce el pendiente histórico
- **WHEN** un comprobante financiado tiene una `CUOTA` con `ANULADO = 1` y `FECHA_PAGO` no nula
- **THEN** esa cuota anulada no se cuenta como cobrada al calcular el pendiente de cobro histórico
  del comprobante

#### Scenario: El pendiente histórico no depende del mes/día de referencia
- **WHEN** se invoca el procedure con distintas fechas de `P_FECHA_REFERENCIA`, sin que haya
  cobros ni facturaciones nuevas de servicios de sepelio entre una invocación y otra
- **THEN** `TOTAL_PENDIENTE_COBRO` devuelve el mismo valor en todas las invocaciones,
  independientemente del mes o día de `P_FECHA_REFERENCIA`

### Requirement: Indicadores de recaudación legibles en cualquier ancho de pantalla
Los 3 HTMLBOX de recaudación (`11258235` `recaudacionTotalMes`, `11258236` `recaudacionDia`,
`11258265` `pendienteCobroBox`) SHALL verse completos (título e importe) y sin superponerse entre sí
ni con otros controles, en escritorio, tablet y celular. El ancho de cada recuadro se define solo
con la propiedad `RESPONSIVE` (clases Bootstrap), sin anchos fijos en línea.

#### Scenario: Tablet o celular apila los recuadros sin superposición
- **WHEN** el usuario abre `abm/funeraria_calendario_cierre` en un ancho menor al breakpoint `md`
  (tablet vertical, celular)
- **THEN** los 3 recuadros se muestran uno debajo del otro, en el orden "RECAUDACIÓN TOTAL DEL MES",
  "RECAUDACIÓN DEL DÍA", "PENDIENTE DE COBRO"
- **AND** el contenedor de cada recuadro tiene el alto de su tarjeta, de modo que ningún recuadro
  tapa al anterior y entre ellos queda la separación inferior del control (15px)
- **AND** se leen completos el título y el importe (`#recaudacionTotalMesValor`,
  `#recaudacionDiaValor`, `#pendienteCobroValor`) de los tres

#### Scenario: Tablet horizontal
- **WHEN** el usuario abre el formulario en una tablet en horizontal (ancho entre 768px y 1024px)
- **THEN** ningún recuadro se superpone con otro, sea que queden en fila o apilados

#### Scenario: Escritorio mantiene la fila de tres
- **WHEN** el usuario abre el formulario en un ancho igual o mayor al breakpoint `md`
- **THEN** los 3 recuadros se ven en una sola fila, cada uno con `RESPONSIVE` `col-md-4`, como antes
  de este change
