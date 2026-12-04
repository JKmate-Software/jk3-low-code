# detalle-recaudacion-mes Specification

## Purpose

Mostrar en `abm/funeraria_calendario_cierre`, al hacer clic en el recuadro "RECAUDACIÓN TOTAL DEL
MES", el detalle fila por fila de los servicios de sepelio que componen ese monto cobrado en el mes.

## Requirements

### Requirement: Modal de detalle al hacer clic en "RECAUDACIÓN TOTAL DEL MES"
El formulario SHALL abrir la modal `modalDetalleRecaudMes` con la grilla `gridDetalleRecaudMes` al
hacer clic en el recuadro "RECAUDACIÓN TOTAL DEL MES" (HTMLBOX `11258235`, con un elemento
clickeable `id="recaudacionTotalMesBtn"` fijo en su `TEXTO` que envuelve toda la tarjeta y toma su
alto; el JS solo actualiza `#recaudacionTotalMesValor`).

#### Scenario: Clic en el recuadro abre la modal
- **WHEN** el usuario hace clic en `#recaudacionTotalMesBtn`
- **THEN** se abre la modal `modalDetalleRecaudMes` con la grilla `gridDetalleRecaudMes`
- **AND** la primera vez en esa carga de página, la grilla se llena ejecutando el webservice
  `PROC_GET_DET_RECAUD_SERV_SEP` con la misma fecha de referencia que usa
  `PROC_GET_RECAUDACION_SERV_SEP` (fecha del día)

#### Scenario: Toque en el recuadro desde una tablet
- **WHEN** el usuario toca cualquier parte visible del recuadro "RECAUDACIÓN TOTAL DEL MES" en una
  tablet o celular
- **THEN** se abre la modal `modalDetalleRecaudMes`, igual que con un clic en escritorio

#### Scenario: Reabrir la modal en la misma carga de página
- **WHEN** el usuario cierra la modal con la X y vuelve a hacer clic en `#recaudacionTotalMesBtn`
  sin recargar la página
- **THEN** la modal se vuelve a abrir con los datos de la primera apertura, sin quedar en estado de
  carga ni duplicar filas

#### Scenario: Error al consultar el detalle
- **WHEN** la ejecución de `PROC_GET_DET_RECAUD_SERV_SEP` falla o devuelve `RESULTADO` distinto de 1
- **THEN** se muestra un `BSAlert` con el error y la modal no se abre vacía

#### Scenario: Los otros recuadros no cambian
- **WHEN** el usuario hace clic en "PENDIENTE DE COBRO" (`#pendienteCobroBtn`) o en "Consultar"
  (control `1125848`)
- **THEN** se comportan igual que antes de este change, y "RECAUDACIÓN DEL DÍA" sigue sin ser
  clickeable

### Requirement: Columnas de la grilla de detalle de recaudación
La grilla `gridDetalleRecaudMes` SHALL tener las mismas columnas, títulos y orden que
`gridDetallePendCobro`: CODIGO, FECHA_INICIO, FALLECIDO, MONTO y ESTADO_DEUDA visibles, y
COD_SERVICIO_SEPELIO e ID_FILA ocultas, con ID_FILA como clave única por fila.

#### Scenario: Columnas visibles
- **WHEN** se abre la modal de detalle de recaudación
- **THEN** los encabezados visibles son Código, Fecha Inicio, Fallecido, Monto y Estado de Deuda,
  en ese orden

#### Scenario: Formato de fecha y monto
- **WHEN** `PROC_GET_DET_RECAUD_SERV_SEP` devuelve una fila
- **THEN** FECHA_INICIO llega como `DD/MM/YYYY` (`FORMATO_FECHA`) y MONTO con separadores
  (`FORMATO_IMPORTES_CON_SEP`), y la grilla los muestra sin reformatear

### Requirement: Filas del detalle según el criterio de cobrado del mes
`PROC_GET_DET_RECAUD_SERV_SEP(P_FECHA_REFERENCIA)` SHALL devolver una fila por servicio con cobros
directos y una fila por servicio y crédito con cuotas pagadas, usando el mismo criterio que
`TOTAL_COBRADO_MES` de `PROC_GET_RECAUDACION_SERV_SEP` para el mes de `P_FECHA_REFERENCIA`.

#### Scenario: Comprobante cobrado directamente en el mes
- **WHEN** existe un `COMPROBANTE` de un servicio (vía `SERVICIO_SEPELIO_ENTIDADES`) con
  `ANULADO = 0`, `COD_CREDITO` nulo, `PENDIENTE = 0` y `FECHA` dentro del mes de referencia
- **THEN** el servicio aparece en una fila con MONTO igual a la suma de esos `TOTAL` y ESTADO_DEUDA
  vacío

#### Scenario: Cuotas pagadas en el mes
- **WHEN** un `COMPROBANTE` de un servicio con `ANULADO = 0` está financiado por un
  `CREDITOS.COD_CREDITO` con `CUOTAS` cuya `FECHA_PAGO` cae dentro del mes de referencia
- **THEN** aparece una fila para ese servicio y crédito, con MONTO igual a la suma de esas cuotas y
  ESTADO_DEUDA igual a `ESTADOS_DEUDAS.ESTADO` del crédito

#### Scenario: Servicio con más de un crédito cobrado en el mes
- **WHEN** un mismo servicio tiene cuotas pagadas en el mes de más de un crédito
- **THEN** aparece una fila por crédito, cada una con su propio ID_FILA, MONTO y ESTADO_DEUDA, y
  ninguna se fusiona ni se pierde en la grilla

#### Scenario: Cobros fuera del mes o comprobantes anulados
- **WHEN** un comprobante tiene `ANULADO = 1`, o sus cobros (fecha del comprobante directo o
  `FECHA_PAGO` de la cuota) caen fuera del mes de referencia
- **THEN** no genera filas en el detalle

#### Scenario: La suma del detalle coincide con el recuadro
- **WHEN** se suman los MONTO de todas las filas de `PROC_GET_DET_RECAUD_SERV_SEP` para una fecha de
  referencia
- **THEN** la suma coincide con `TOTAL_COBRADO_MES` de `PROC_GET_RECAUDACION_SERV_SEP` para la
  misma fecha
