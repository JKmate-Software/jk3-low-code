# ingreso_asientos/carga-grilla-detalle Specification

## Purpose

Garantiza que abrir un asiento existente en `ingreso_asientos` complete las descripciones de
`GRILLA_DET_ASIENTOS` (cuenta, proveedor, empleado, cliente) con una cantidad de llamadas de red
constante, sin importar cuántas filas tenga el asiento.

## Requirements

### Requirement: Descripciones del detalle en una sola llamada por asiento
Al cargar un asiento existente, `completarGrillaDetAsientos` SHALL obtener las descripciones de todas
las filas de `GRILLA_DET_ASIENTOS` con una única invocación del webservice
`PROC_GET_DET_ASIENTO_X_COD` (parámetro `COD_ASIENTO_ENTRA`, sin `ITEM_ENTRA`), y NO SHALL invocar `getCuentasXCodigo`,
`PROC_GET_PROVEEDORES_X_COD`, `PROC_GET_EMPLEADO_X_CODIGO` ni `PROC_GET_CLIENTES_X_CODIGO` durante esa
carga.

#### Scenario: Asiento con muchas filas
- **WHEN** se abre un asiento cuyo detalle en `DET_ASIENTOS` tiene N filas (por ejemplo, el
  asiento 9742 de Valles Unidos, con 1.956)
- **THEN** la carga ejecuta exactamente una llamada `WebserviceJKMT.Ejecutar("PROC_GET_DET_ASIENTO_X_COD", ...)`
  y ninguna a los 4 webservices por código, sea cual sea N

#### Scenario: Alta de un asiento nuevo
- **WHEN** se entra al formulario en modo alta y `GRILLA_DET_ASIENTOS` no tiene filas con `COD_ASIENTO`
- **THEN** no se invoca `PROC_GET_DET_ASIENTO_X_COD` ni ningún otro webservice de descripciones

### Requirement: Mismas descripciones que antes del cambio
Cada fila de `GRILLA_DET_ASIENTOS` SHALL quedar con `CUENTA`, `PROVEEDOR`, `EMPLEADO` y `CLIENTE`
iguales a los que resolvían los webservices anteriores: `CUENTAS.DESCRIPCION`; para el proveedor,
`RAZON_SOCIAL`, la descripción de su subcategoría, la matrícula profesional y el código, con el mismo
formato que arma `PROC_GET_PROVEEDORES_X_COD`; `EMPLEADOS.APELLIDO_NOMBRE`; y `CLIENTES.NOMBRE`.
`PROC_GET_DET_ASIENTO_X_COD` SHALL identificar cada fila por `COD_CUENTA` + `ITEM`, que junto con
`COD_ASIENTO` forman la PK de `DET_ASIENTOS`.

#### Scenario: Fila con cuenta y cliente
- **WHEN** una fila de `DET_ASIENTOS` tiene `COD_CUENTA` y `COD_CLIENTE` cargados
- **THEN** la grilla muestra en `CUENTA` el `CUENTAS.DESCRIPCION` de esa cuenta y en `CLIENTE` el
  `CLIENTES.NOMBRE` de ese cliente, igual que antes del cambio

#### Scenario: Fila con proveedor
- **WHEN** una fila tiene `COD_PROVEEDOR` cargado
- **THEN** `PROVEEDOR` muestra el mismo texto que devolvía `PROC_GET_PROVEEDORES_X_COD(COD_PROVEEDOR, 0)`
  en `RAZON_SOCIAL`

### Requirement: Códigos vacíos no resuelven descripción
Una fila con `COD_PROVEEDOR`, `COD_EMPLEADO` o `COD_CLIENTE` vacío (`NULL` en `DET_ASIENTOS`, o
`null`/`""`/`0` en la fila de la grilla) SHALL quedar con la descripción correspondiente vacía, y la
carga NO SHALL traer ni mostrar registros de proveedores, empleados o clientes que no estén
referenciados por el asiento.

#### Scenario: Fila sin proveedor
- **WHEN** una fila de `DET_ASIENTOS` tiene `COD_PROVEEDOR` en `NULL`
- **THEN** `PROVEEDOR` queda vacío en la grilla y no se descarga el padrón de proveedores

### Requirement: Falla del webservice de descripciones
Si `PROC_GET_DET_ASIENTO_X_COD` devuelve error, el formulario SHALL avisarlo con `BSAlert` y SHALL
igual completar la carga de la grilla (leyenda y totales Debe/Haber/Diferencia), con las
descripciones vacías.

#### Scenario: Error de red al cargar descripciones
- **WHEN** la llamada a `PROC_GET_DET_ASIENTO_X_COD` falla al abrir un asiento
- **THEN** se muestra un `BSAlert` de error, la grilla queda con sus importes y `calcularTotalesAsiento`
  actualiza `txtValorDebe`, `txtValorHaber` y `txtDiferencia`

### Requirement: Compatibilidad de PROC_GET_DET_ASIENTO_X_COD con sus consumidores
`PROC_GET_DET_ASIENTO_X_COD` SHALL mantener sus parámetros de entrada (`COD_ASIENTO_ENTRA`,
`ITEM_ENTRA`) y sus columnas de salida existentes (`COD_ASIENTO`, `COD_CUENTA`, `ITEM`, `DEBE`,
`HABER`, `LEYENDA`, `CODIGO_DESCRIPCION`) con el mismo nombre, tipo, orden y contenido, y SHALL
devolver las mismas filas que antes para cualquier combinación de parámetros (incluidos los `NULL`).
`CUENTA`, `PROVEEDOR`, `EMPLEADO` y `CLIENTE` se agregan al final.

#### Scenario: Llamada con asiento informado
- **WHEN** se ejecuta `PROC_GET_DET_ASIENTO_X_COD(<COD_ASIENTO>, NULL)`
- **THEN** devuelve las mismas filas y valores en las 7 columnas originales que la versión anterior
  (guardada en `rollback/`), más las 4 columnas nuevas

#### Scenario: Llamada sin asiento
- **WHEN** se ejecuta `PROC_GET_DET_ASIENTO_X_COD(NULL, NULL)`, como puede hacerlo
  `Browser_asientos_nuevo`
- **THEN** devuelve todo el detalle de `DET_ASIENTOS` con cuenta existente, igual que la versión
  anterior
