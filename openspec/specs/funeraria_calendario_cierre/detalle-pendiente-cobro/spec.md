# detalle-pendiente-cobro Specification

## Purpose

Mostrar en `abm/funeraria_calendario_cierre`, al hacer clic en el recuadro "PENDIENTE DE COBRO",
el detalle fila por fila de los servicios de sepelio que componen ese monto agregado.

## Requirements

### Requirement: Modal de detalle al hacer clic en "PENDIENTE DE COBRO"
El formulario `abm/funeraria_calendario_cierre` SHALL abrir una modal con una grilla de detalle al
hacer clic en el recuadro "PENDIENTE DE COBRO" (HTMLBOX `11258265`, `id="pendienteCobroBox"`, con
un elemento clickeable `id="pendienteCobroBtn"` fijo en su HTML estático, que envuelve toda la
tarjeta y toma su alto — el JS solo actualiza el texto del monto vía `#pendienteCobroValor`, nunca
reconstruye el markup). El botón "Consultar" (`1125848`) NO SHALL verse afectado por este change.

#### Scenario: Clic en el recuadro abre la modal
- **WHEN** el usuario hace clic en el recuadro "PENDIENTE DE COBRO"
- **THEN** se abre una modal nueva con una grilla (`DATAGRID`) de detalle
- **AND** la primera vez que se abre en esa carga de página, la grilla se carga ejecutando el
  nuevo webservice de detalle con la misma fecha de referencia vigente que usa
  `PROC_GET_RECAUDACION_SERV_SEP`

#### Scenario: Toque en el recuadro desde una tablet
- **WHEN** el usuario toca cualquier parte visible del recuadro "PENDIENTE DE COBRO" en una tablet o
  celular
- **THEN** se abre la modal de detalle, igual que con un clic en escritorio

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
  primera apertura (limitación conocida del motor de grillas al re-renderizar), sin quedar en
  estado de carga ni duplicar filas

### Requirement: Grilla de detalle con columnas e identificadores correctos
La grilla de la modal SHALL mostrar columnas CODIGO, FECHA_INICIO, FALLECIDO, MONTO y
ESTADO_DEUDA. SHALL haber una fila por cada servicio con deuda por comprobante directo sin crédito
asociado (agregada, sin `ESTADO_DEUDA`), y una fila por cada crédito con cuotas impagas de los
servicios que aportan al pendiente de cobro histórico (con su propio `ESTADO_DEUDA`). La clave
oculta de identificación de fila de la grilla SHALL ser un campo único por fila — no
`COD_SERVICIO_SEPELIO`, que puede repetirse cuando un mismo servicio tiene más de un crédito con
cuotas impagas.

#### Scenario: Columnas de la grilla
- **WHEN** se inspecciona la definición de columnas de la grilla de la modal
- **THEN** existen las columnas CODIGO (`SERVICIO_SEPELIO.CODIGO`), FECHA_INICIO
  (`SERVICIO_SEPELIO.FECHA`), FALLECIDO (nombre del extinto vinculado), MONTO (importe pendiente de
  esa fila) y ESTADO_DEUDA (`ESTADOS_DEUDAS.ESTADO` del crédito de esa fila, resuelto vía
  `CREDITOS.COD_ESTADO_DEUDA`)

#### Scenario: FECHA_INICIO se muestra en formato de fecha legible
- **WHEN** el webservice de detalle devuelve una fila con `FECHA_INICIO` (timestamp ISO)
- **THEN** la columna FECHA_INICIO de la grilla muestra esa fecha formateada como `DD/MM/YYYY`,
  sin la parte de hora

#### Scenario: Un servicio con deuda no financiada aparece en el detalle
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo (vía
  `SERVICIO_SEPELIO_ENTIDADES`), `ANULADO = 0`, `COD_CREDITO` nulo y `PENDIENTE = 1`
- **THEN** el servicio asociado aparece como una fila de la grilla, con MONTO igual al `TOTAL` del
  comprobante (agregado si hay más de un comprobante directo sin crédito para ese servicio) y
  ESTADO_DEUDA vacío (no hay crédito del cual resolver un estado)

#### Scenario: Un servicio con cuotas impagas de un crédito aparece en el detalle
- **WHEN** existe un `COMPROBANTE` con `COD_SERVICIO_SEPELIO` no nulo, `ANULADO = 0`, financiado por
  un único `CREDITOS.COD_CREDITO`, con `CUOTAS` no anuladas sin `FECHA_PAGO` ni `FECHA_RENDICION`
- **THEN** el servicio asociado aparece como una fila de la grilla, con MONTO igual a la suma de
  esas cuotas impagas y ESTADO_DEUDA igual al `ESTADOS_DEUDAS.ESTADO` de ese crédito

#### Scenario: Un servicio con cuotas impagas de más de un crédito aparece como una fila por crédito
- **WHEN** un mismo servicio tiene cuotas impagas de más de un `CREDITOS.COD_CREDITO` asociado
  (créditos de facturas distintas del mismo servicio)
- **THEN** ese servicio aparece como **una fila de la grilla por cada crédito**, cada una con el
  mismo CODIGO/FECHA_INICIO/FALLECIDO, con MONTO igual a la suma de las cuotas impagas de ESE
  crédito, y con ESTADO_DEUDA igual al `ESTADOS_DEUDAS.ESTADO` de ESE crédito
- **AND** ninguna de esas filas se fusiona ni se pierde por tener el mismo CODIGO/FECHA_INICIO/
  FALLECIDO que otra fila del mismo servicio

#### Scenario: Un servicio totalmente cobrado no aparece en el detalle
- **WHEN** un servicio no tiene ningún comprobante directo con `PENDIENTE = 1` ni ninguna cuota de
  crédito asociada sin `FECHA_PAGO`/`FECHA_RENDICION`
- **THEN** ese servicio no aparece como fila en la grilla de detalle

#### Scenario: Comprobante anulado no aparece en el detalle
- **WHEN** un `COMPROBANTE` asociado a un servicio tiene `ANULADO = 1`
- **THEN** ese comprobante no genera ninguna fila en la grilla de detalle para ese servicio

#### Scenario: La suma del detalle es coherente con el total del recuadro
- **WHEN** se suman los valores de MONTO de todas las filas devueltas por el webservice de detalle
  (incluidas las múltiples filas de un mismo servicio con varios créditos) para una fecha de
  referencia dada
- **THEN** esa suma coincide con `TOTAL_PENDIENTE_COBRO` devuelto por `PROC_GET_RECAUDACION_SERV_SEP`
  para la misma fecha de referencia

#### Scenario: La clave de fila es única incluso con múltiples créditos por servicio
- **WHEN** la grilla recibe filas de un servicio con más de un crédito
- **THEN** el campo clave oculto de cada fila (no `COD_SERVICIO_SEPELIO`) tiene un valor distinto
  por fila, de modo que la grilla no sobrescribe ni descarta ninguna de las filas del mismo
  servicio al pintarlas
