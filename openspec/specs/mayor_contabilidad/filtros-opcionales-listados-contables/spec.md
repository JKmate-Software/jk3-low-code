# filtros-opcionales-listados-contables Specification

## Purpose

Define cómo el formulario `mayor_contabilidad` (codProceso `100841194`) traduce los filtros de
pantalla en parámetros de los webservices de datos y del webservice de encabezado de reporte
`PROC_ENCAB_REPORT_CONTABLE`, y qué comportamiento se espera cuando el usuario deja un filtro
opcional sin valor.

## Requirements

### Requirement: Omisión de parámetros sin valor en las llamadas a webservices

El formulario `mayor_contabilidad` SHALL omitir de la llamada a webservice todo parámetro cuyo valor
resultante sea cadena vacía, `null` o `undefined`, tanto al consultar datos (`getDatos()`,
`consultarDatos()`) como al emitir un reporte (`mostrarReporte()`). Un filtro que el usuario dejó en
blanco MUST NOT viajar como cadena vacía.

#### Scenario: Reporte de estados de resultados sin nivel de jerarquía elegido

- **WHEN** el usuario abre el formulario con `FORM_ALIAS_HIDDEN` = `estados_resultados`, deja el
  control `NIVEL_JERARQUIA` sin seleccionar y presiona `btnImprimir`
- **THEN** los parámetros `NIVEL_JERARQUIA` y `PNIVEL` no se incluyen en el objeto que
  `mostrarReporte()` entrega a `ReporteJKMT.stimulsoft`
- **AND** el webservice de encabezado `PROC_ENCAB_REPORT_CONTABLE` no recibe `NIVEL_JERARQUIA = ''`
- **AND** el reporte `listadoEstadosResultados` (o `reporteEstadoResultadoAgrupCC` si
  `radioAgrupado` está tildado) se genera sin error del procedure

#### Scenario: Consulta con filtro de tercero en blanco

- **WHEN** el usuario deja `ncliente`, `nproveedor`, `nempleados` y `xdocumento` vacíos y presiona
  `btnListar`
- **THEN** las claves `COD_CLIENTE`, `COD_PROVEEDOR`, `COD_EMPLEADO`, `CUIT_TERCERO`,
  `NRO_DOCUMENTO` y `NRO_DOCUMENTO_IN` no viajan al webservice de datos correspondiente
- **AND** el listado se resuelve como "sin filtro de tercero", igual que hoy

#### Scenario: Filtro de grilla sin selección

- **WHEN** el usuario no selecciona ninguna fila en `CUENTAS_CONTABLES`, `Gridcomprobantes`,
  `gridmodulos`, `GRILLA_CENTROS_COSTOS`, `GRILLA_CAT_SUCURSALES`, `GRILLA_SUCURSALES`,
  `AGRUPACIONES_CUENTAS` o `TIPOS_CUENTAS` y ejecuta la consulta o la impresión
- **THEN** las claves `FILTRO_CUENTA`, `FILTRO_CUENTAS`, `FILTRO_TIPO_COMPROBANTE`,
  `FILTRO_TIPOS_COMPROBANTES`, `FILTRO_MODULO`, `FILTRO_MODULOS`, `FILTRO_CENTRO_COSTO`,
  `FILTRO_CAT_SUCURSAL`, `FILTRO_SUCURSAL`, `FILTRO_AGRUPACION` y `FILTRO_TIPO_CUENTA` no se
  incluyen en la llamada cuando su valor es vacío
- **AND** el resultado del listado es el mismo conjunto de filas que devuelve hoy la versión sin
  saneo

### Requirement: Preservación de los parámetros con valor cero

El saneo de parámetros SHALL conservar los valores `0` y `"0"`. Los controles de tipo checkbox y
radio del formulario viajan como flags numéricos `0`/`1`, de modo que un descarte por valor *falsy*
genérico los eliminaría y alteraría el comportamiento del listado.

#### Scenario: Flags de listado desmarcados

- **WHEN** el usuario deja sin tildar `CHECK_SALDO`, `CHECK_INCLUIR_CUENTAS_SIN_MOV`,
  `CHECK_OCULTAR_IMP_CERO`, `CHECK_MOVIMIENTO`, `CHECK_ASIENTOS_GEN`, `chkRedondear`,
  `checkColSaldos`, `AGRUPAR_POR_TIPO_AGRUPACION`, `CHECK_SIN_TERCEROS` o `CHECK_DETALLE`
- **THEN** los parámetros derivados de esos controles (`INCLUIR_SALDO_ANTERIOR`,
  `INCLUIR_CUENTAS_SIN_MOV`, `VER_SALDO_ANTERIOR`, `OCULTAR_SALDO_CERO`, `OCULTAR_IMPORTES_CERO`,
  `EXCLUIR_IMPORTE_CERO`, `SOLO_MOVIMIENTO`, `NO_CONSIDERAR_ASIENTO_CIERRE`, `REDONDEADO`,
  `MOSTRAR_COL`, `AGRUPAR_POR_TIPO_AGRUPACION`, `SIN_TERCERO`, `MOSTRAR_DETALLE`) se envían con
  valor `0`
- **AND** ninguno de ellos se omite de la llamada

#### Scenario: Radios de ordenamiento por código

- **WHEN** `RADIO_CODIGO` está tildado y `RADIO_JERARQUIA` no
- **THEN** `VER_CODIGO_JERARQUICO` se envía con valor `0` y `POR_CODIGO` con valor `1`
- **AND** el listado se ordena por código, sin cambio respecto del comportamiento actual

### Requirement: Alcance del saneo limitado a los parámetros de listado

El saneo SHALL aplicarse a los parámetros producidos por `llenarParametros()` y consumidos por
`getDatos()`, `consultarDatos()` y `mostrarReporte()`. Los llamados a webservice que arman su propio
objeto de parámetros fuera de `llenarParametros()` MUST conservar su comportamiento actual.

#### Scenario: Llamados auxiliares no afectados

- **WHEN** se dispara `SELEMP_ONSELECTITEM`, un `CHECK_*_CLICK` (`CKTTALONARIOS`, `CKCOMPROBANTES`,
  `CKMODULOS`, `CHECK_CENTRO_COSTO`) o `BTNEXPORTARCSV_CLICK`
- **THEN** los parámetros que esos handlers envían a `PROC_GET_EMPRESA_X_COD`,
  `GetTalonariosfiltro`, `Getcomprobantefiltro`, `getmodulos`, `listar_centro_costos` y
  `PROC_MAYOR_MODULOS_DET` se arman exactamente igual que antes de este change

#### Scenario: Depuración de claves de encabezado en la consulta

- **WHEN** `consultarDatos()` prepara la llamada al webservice de datos
- **THEN** las claves de encabezado de reporte (`DESC_REPORTE`, `MOSTRAR_OPCIONES`, `POR_CODIGO`,
  `FECHA_IMPRESION`, `RAZON_SOCIAL`, `CUIT_EMP`, `NOMBRE_FANTASIA`, `NUM_HOJA`,
  `COD_USUARIO_ENTRADA`) siguen eliminándose del objeto antes de invocar el webservice
- **AND** el saneo de valores vacíos no interfiere con esa depuración ni la duplica
