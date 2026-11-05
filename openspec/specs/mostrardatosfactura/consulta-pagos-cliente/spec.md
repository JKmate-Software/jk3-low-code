# consulta-pagos-cliente Specification

## Purpose

Permite que el cliente que ingresa al portal de autogestión `mostrardatosfactura` consulte, además de
sus facturas, el historial de sus pagos y descargue el recibo de cada uno, con ambas secciones
rotuladas.

## Requirements

### Requirement: Secciones rotuladas de facturas y pagos
El formulario SHALL mostrar, en este orden de arriba hacia abajo: un título "Mis facturas" (control
Titulo JK3), la grilla `GRILLA_FACTURAS`, un título "Mis pagos" (control Titulo JK3) y la grilla
`GRILLA_PAGOS`. `GRILLA_FACTURAS` SHALL conservar sus columnas, su carga (`getUltimasFacturas`) y su
comportamiento actuales.

#### Scenario: Apertura del portal por un cliente
- **WHEN** un usuario cuyo `_usuario.ALIAS` corresponde a un cliente abre `mostrardatosfactura`
- **THEN** ve el título "Mis facturas" seguido de `GRILLA_FACTURAS` con sus facturas, y debajo el
  título "Mis pagos" seguido de `GRILLA_PAGOS` con sus pagos

### Requirement: Listado de pagos del cliente
El sistema SHALL cargar en `GRILLA_PAGOS` todos los registros que devuelve el webservice
`PROC_GET_COBROS_CLI` para el `COD_CLIENTE` obtenido por `getDatosClienteXDocumento` a partir de
`_usuario.ALIAS`, sin límite de fecha, ordenados por `FECHA` de la más reciente a la más antigua.
Las columnas visibles SHALL ser `FECHA` ("Fecha", formato `DD/MM/YYYY`), `NRO_COMPROBANTE`
("Nro. Comprobante"), `TOTAL` ("Importe") y `VER_RECIBO` ("Recibo"); `COD_MOVIMIENTO_FONDO` SHALL
quedar oculta. La grilla SHALL NOT mostrar la columna de selección de filas.

#### Scenario: Cliente con pagos
- **WHEN** `PROC_GET_COBROS_CLI` devuelve pagos para el `COD_CLIENTE` del usuario logueado
- **THEN** `GRILLA_PAGOS` muestra todos esos pagos, el de `FECHA` más reciente primero, con la fecha
  en formato `DD/MM/YYYY`

#### Scenario: Cliente sin pagos
- **WHEN** `PROC_GET_COBROS_CLI` no devuelve registros para el `COD_CLIENTE`
- **THEN** `GRILLA_PAGOS` queda vacía y `GRILLA_FACTURAS` se carga normalmente

#### Scenario: Error del webservice de pagos
- **WHEN** la llamada a `PROC_GET_COBROS_CLI` falla
- **THEN** el sistema informa el error con `BSAlert()` y `GRILLA_FACTURAS` no se ve afectada

### Requirement: Importe del pago alineado a la derecha
El sistema SHALL mostrar el valor de la columna `TOTAL` de `GRILLA_PAGOS` con el mismo formato que la
columna `TOTAL` de `GRILLA_FACTURAS`: prefijo `$`, separador de miles `.` y coma decimal (formato
`es-ES`), alineado a la derecha y en una sola línea, junto con su encabezado.

#### Scenario: Importe en la grilla de pagos
- **WHEN** se ve `GRILLA_PAGOS` con pagos cargados, en cualquier ancho de ventana
- **THEN** cada importe aparece igual que en "Mis facturas" (por ejemplo `$1.680.000`), alineado a la
  derecha y sin partirse, y el encabezado "Importe" también está alineado a la derecha

### Requirement: Descarga del recibo de un pago
El sistema SHALL mostrar en la columna `VER_RECIBO` de cada fila de `GRILLA_PAGOS` un botón que, al
hacer click, abre en una pestaña nueva del navegador el PDF del reporte `reporteReciboCaja` para el
`COD_MOVIMIENTO_FONDO` de esa misma fila. La pestaña SHALL abrirse de forma síncrona en el click, y
recibir la URL del PDF cuando `WebapiJKMT.llamada` a `stimulsoft/getreportpdf` la devuelva.

#### Scenario: Click en el botón de recibo
- **WHEN** el usuario hace click en el botón de la columna `VER_RECIBO` de una fila de `GRILLA_PAGOS`
- **THEN** se abre una pestaña nueva con el PDF de `reporteReciboCaja` correspondiente al
  `COD_MOVIMIENTO_FONDO` de esa fila

#### Scenario: Recibo de una fila de otra página de la grilla
- **WHEN** la grilla tiene más de una página y el usuario hace click en el botón de recibo de una
  fila de la segunda página
- **THEN** el PDF abierto corresponde al `COD_MOVIMIENTO_FONDO` de esa fila, no al de otra

#### Scenario: Error al generar el PDF del recibo
- **WHEN** `stimulsoft/getreportpdf` devuelve error
- **THEN** el sistema cierra la pestaña que había abierto y muestra el error con `BSAlert()`

### Requirement: Grilla de pagos adaptada a celular
Cuando el ancho de la ventana sea menor a 768px (breakpoint `md` de Bootstrap), el sistema SHALL:
ocultar la columna `FECHA` de `GRILLA_PAGOS` y mostrar la fecha como segunda línea, como texto
secundario, de la celda `NRO_COMPROBANTE`; y ocultar el selector de cantidad de registros y el
texto informativo de DataTables, dejando visible la paginación. Con 768px o más SHALL mostrar la
columna `FECHA`, la celda `NRO_COMPROBANTE` solo con el número, y todos los controles de DataTables.
Al cruzar el umbral (rotación o cambio de tamaño de la ventana) SHALL reevaluarse sin volver a
consultar `PROC_GET_COBROS_CLI`.

#### Scenario: Pagos en un celular
- **WHEN** se cargan los pagos en `GRILLA_PAGOS` con un ancho de ventana menor a 768px
- **THEN** la grilla muestra las columnas Nro. Comprobante (con la fecha `DD/MM/YYYY` debajo del
  número), Importe y Recibo, sin "Mostrar N registros" ni "Mostrando de X a Y de Z entradas"

#### Scenario: Pagos en escritorio
- **WHEN** se cargan los pagos en `GRILLA_PAGOS` con un ancho de ventana de 768px o más
- **THEN** la grilla muestra las columnas Fecha, Nro. Comprobante (solo el número), Importe y Recibo,
  con el selector de cantidad de registros, el texto informativo y la paginación

#### Scenario: Rotación del celular con ambas grillas cargadas
- **WHEN** las dos grillas están cargadas con un ancho menor a 768px y el ancho pasa a ser de 768px o
  más
- **THEN** tanto `GRILLA_FACTURAS` como `GRILLA_PAGOS` vuelven a mostrar su columna Fecha y sus
  controles de DataTables, con el encabezado alineado con el cuerpo de cada tabla
