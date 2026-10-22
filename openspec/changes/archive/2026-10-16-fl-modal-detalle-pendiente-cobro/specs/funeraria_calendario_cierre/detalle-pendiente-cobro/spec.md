## Purpose

Mostrar en `abm/funeraria_calendario_cierre`, al hacer clic en el recuadro "PENDIENTE DE COBRO",
el detalle fila por fila de los servicios de sepelio que componen ese monto agregado.

## ADDED Requirements

### Requirement: Modal de detalle al hacer clic en "PENDIENTE DE COBRO"
El formulario `abm/funeraria_calendario_cierre` SHALL abrir una modal con una grilla de detalle al
hacer clic en el recuadro "PENDIENTE DE COBRO" (HTMLBOX `11258265`, `id="pendienteCobroBox"`, con
un `<button id="pendienteCobroBtn">` clickeable generado por JS adentro). El botón "Consultar"
(`1125848`) NO SHALL verse afectado por este change.

#### Scenario: Clic en el recuadro abre la modal
- **WHEN** el usuario hace clic en el recuadro "PENDIENTE DE COBRO"
- **THEN** se abre una modal nueva con una grilla (`DATAGRID`) de detalle
- **AND** la primera vez que se abre en esa carga de página, la grilla se carga ejecutando el
  nuevo webservice de detalle con la misma fecha de referencia vigente que usa
  `PROC_GET_RECAUDACION_SERV_SEP`

#### Scenario: El botón "Consultar" no cambia su comportamiento
- **WHEN** el usuario hace clic en el botón "Consultar" (control `1125848`)
- **THEN** el evento `CONTROL_FORM_1125848_CLICK` sigue ejecutando únicamente
  `cargarGridServicios()`, igual que antes de este change

#### Scenario: Cerrar la modal no deja residuos
- **WHEN** el usuario cierra la modal de detalle
- **THEN** no quedan controles duplicados ni llamadas de carga de grilla pendientes para la
  siguiente apertura

#### Scenario: Reabrir la modal en la misma carga de página
- **WHEN** el usuario cierra la modal y vuelve a hacer clic en el recuadro "PENDIENTE DE COBRO"
  sin recargar la página
- **THEN** la modal se vuelve a abrir mostrando la grilla con los mismos datos ya cargados en la
  primera apertura (ver design.md — limitación conocida del motor de grillas al re-renderizar),
  sin quedar en estado de carga ni duplicar filas

### Requirement: Grilla de detalle con columnas e identificadores correctos
La grilla de la modal SHALL mostrar columnas CODIGO, FECHA_INICIO, FALLECIDO y MONTO, una fila por
cada servicio que aporta al pendiente de cobro histórico.

#### Scenario: Columnas de la grilla
- **WHEN** se inspecciona la definición de columnas de la grilla de la modal
- **THEN** existen las columnas CODIGO (`SERVICIO_SEPELIO.CODIGO`), FECHA_INICIO
  (`SERVICIO_SEPELIO.FECHA`), FALLECIDO (nombre del extinto vinculado) y MONTO (importe pendiente
  de ese servicio)

#### Scenario: FECHA_INICIO se muestra en formato de fecha legible
- **WHEN** el webservice de detalle devuelve una fila con `FECHA_INICIO` (timestamp ISO)
- **THEN** la columna FECHA_INICIO de la grilla muestra esa fecha formateada como `DD/MM/YYYY`,
  sin la parte de hora

#### Scenario: Un servicio con deuda no financiada aparece en el detalle
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo (vía
  `SERVICIO_SEPELIO_ENTIDADES`), `ANULADO = 0`, `COD_CREDITO` nulo y `PENDIENTE = 1`
- **THEN** el servicio asociado aparece como una fila de la grilla, con MONTO igual al `TOTAL` del
  comprobante

#### Scenario: Un servicio con cuotas impagas de un crédito aparece en el detalle
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`, financiado
  (`COD_CREDITO` no nulo), con `CUOTAS` no anuladas sin `FECHA_PAGO` ni `FECHA_RENDICION`
- **THEN** el servicio asociado aparece como una fila de la grilla, con MONTO igual a la suma de
  esas cuotas impagas

#### Scenario: Un servicio totalmente cobrado no aparece en el detalle
- **WHEN** un servicio no tiene ningún comprobante directo con `PENDIENTE = 1` ni ninguna cuota de
  crédito asociada sin `FECHA_PAGO`/`FECHA_RENDICION`
- **THEN** ese servicio no aparece como fila en la grilla de detalle

#### Scenario: Comprobante anulado no aparece en el detalle
- **WHEN** un `COMPROBANTE` asociado a un servicio tiene `ANULADO = 1`
- **THEN** ese comprobante no genera ninguna fila en la grilla de detalle para ese servicio

#### Scenario: La suma del detalle es coherente con el total del recuadro
- **WHEN** se suman los valores de MONTO de todas las filas devueltas por el webservice de detalle
  para una fecha de referencia dada
- **THEN** esa suma coincide con `TOTAL_PENDIENTE_COBRO` devuelto por `PROC_GET_RECAUDACION_SERV_SEP`
  para la misma fecha de referencia
