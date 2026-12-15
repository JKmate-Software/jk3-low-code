# afectacion-cuentas-contables Specification

## Purpose

Permite consultar, en una grilla plana, qué cuentas contables del plan `CUENTAS` tiene asignadas cada entidad de
configuración (artículos, alícuotas, conceptos, categorías y cuentas de fondos). Se puede leer por cuenta o por
entidad, y exportar a Excel.

## Requirements

### Requirement: Listado de cuentas asignadas por entidad
`PROC_LIST_AFECTACION_CUENTAS` SHALL devolver una fila por cada entidad y columna de cuenta incluida que tenga
valor no nulo, sin importar si la entidad está dada de baja. Las columnas incluidas son:

- `ARTICULOS`: `COD_CUENTA_COMPRA`, `_COMPRA_2`, `_COMPRA_3`, `_COMPRA_4`, `_VENTA_DEBE`, `_VENTA_HABER`,
  `_VENTA_3`, `_VENTA_4`, `_IVA_ARTICULO`, `_DEBE_ING_DIF`, `_HABER_ING_DIF`.
- `ALICUOTAS`: `COD_CUENTA_COMPRA`, `_COMPRA_2`, `_COMPRA_3`, `_VENTA_DEBE`, `_VENTA_HABER`, `_VENTA_3`,
  `_VENTA_4`.
- `CAT_DESCUENTOS`: `COD_CUENTA_COMPRA`, `_COMPRA_2`, `_COMPRA_3`, `_VENTA_DEBE`, `_VENTA_HABER`, `_VENTA_3`,
  `_VENTA_4`, `_IVA_DESCUENTO`, `_FIJA_DESCUENTO`.
- `CAT_RECARGOS`: `COD_CUENTA_COMPRA`, `_COMPRA_2`, `_COMPRA_3`, `_VENTA_DEBE`, `_VENTA_HABER`, `_VENTA_3`,
  `_VENTA_4`, `_IVA_RECARGO`.
- `CAT_GASTOS`: `COD_CUENTA_COMPRA_2`, `_COMPRA_3`, `_VENTA_DEBE`, `_VENTA_HABER`, `_VENTA_3`, `_VENTA_4`.
- `CONCEPTOS`: `COD_CUENTA`, `COD_CUENTA_2` a `COD_CUENTA_8`.
- `CONCEPTOS_COMPRAS`: `COD_CUENTA`, `COD_CUENTA_IVA_CONCEPTO`.
- `GASTOS`: `COD_CUENTA_IVA_GASTO`.
- `CUENTAS_FONDOS`: `COD_CUENTA_CONTABLE`.

No SHALL devolver ninguna otra columna de cuenta. Quedan fuera:

- las `*_NIF`;
- las `*_VENTA_DEBE_TRAS` / `*_VENTA_HABER_TRAS`, que son cuentas de fondos;
- `ALICUOTAS.COD_CUENTA_FONDO_1`;
- `CUENTAS_FONDOS.COD_CUENTA_PUNITORIOS`, `COD_CUENTA_REDONDEO`, `COD_CUENTA_FONDO` y `COD_CUENTA_FONDO_DEUDOR`.

Cada fila SHALL traer exactamente estas columnas y ninguna otra:

- `TABLA`: tabla de origen.
- `COD_ENTIDAD`: PK de la entidad, como texto.
- `ENTIDAD`: `DESCRIPCION`, o `CATEGORIA` en las tres `CAT_*`.
- `ROL_CUENTA`.
- `COD_CUENTA`: el valor asignado.
- `CODIGO_JERARQUICO` y `DESCRIPCION_CUENTA`, tomados de `CUENTAS`.

Las filas SHALL salir ordenadas por `CODIGO_JERARQUICO`, `COD_CUENTA`, `TABLA`, `ENTIDAD` y `ROL_CUENTA`.

#### Scenario: Sin filtros
- **WHEN** se ejecuta `PROC_LIST_AFECTACION_CUENTAS(NULL, NULL, NULL)`
- **THEN** devuelve una fila por cada combinación entidad × columna incluida con valor no nulo de las nueve
  tablas, incluidas las entidades con `FECHA_BAJA` informada.

#### Scenario: Entidad con varias cuentas
- **WHEN** un artículo tiene cargadas `COD_CUENTA_VENTA_DEBE` y `COD_CUENTA_VENTA_HABER`, y el resto de sus
  columnas de cuenta nulas
- **THEN** aparecen dos filas de `TABLA` = `ARTICULOS` con su `COD_ARTICULO`, una con `ROL_CUENTA` =
  `VENTA_DEBE` y otra con `VENTA_HABER`.

#### Scenario: Columnas de fondos y NIF excluidas
- **WHEN** una categoría de gastos tiene cargadas solo `COD_CUENTA_VENTA_DEBE_TRAS` y `COD_CUENTA_NIF_COMPRA`
- **THEN** esa categoría no aparece en el listado.

### Requirement: Rol de la cuenta
`ROL_CUENTA` SHALL ser el nombre de la columna de origen sin el prefijo `COD_CUENTA_`, salvo estas excepciones:

- `CONCEPTOS.COD_CUENTA` y `CONCEPTOS_COMPRAS.COD_CUENTA`: `CUENTA`.
- `CONCEPTOS.COD_CUENTA_2` a `COD_CUENTA_8`: `CUENTA_2` a `CUENTA_8`.
- `CUENTAS_FONDOS.COD_CUENTA_CONTABLE`: `CONTABLE`.

`TABLA` y `ROL_CUENTA` SHALL salir sin espacios a la derecha.

#### Scenario: Rol de una categoría
- **WHEN** una categoría de gastos tiene cargada `COD_CUENTA_COMPRA_2`
- **THEN** su fila trae `TABLA` = `CAT_GASTOS` y `ROL_CUENTA` = `COMPRA_2`.

#### Scenario: Rol de un concepto
- **WHEN** un concepto tiene cargada `COD_CUENTA_3`
- **THEN** su fila trae `TABLA` = `CONCEPTOS` y `ROL_CUENTA` = `CUENTA_3`.

### Requirement: Cuenta asignada que no está en el plan
`PROC_LIST_AFECTACION_CUENTAS` SHALL cruzar el valor de cada columna contra `CUENTAS.COD_CUENTA`, incluidas las
columnas sin FK a `CUENTAS` (`ARTICULOS.COD_CUENTA_COMPRA_4`, `_DEBE_ING_DIF`, `_HABER_ING_DIF` y
`CAT_DESCUENTOS.COD_CUENTA_FIJA_DESCUENTO`). Si el valor no existe en `CUENTAS`, SHALL listar la asignación
igual, con `CODIGO_JERARQUICO` nulo y `DESCRIPCION_CUENTA` = `(No existe en el plan de cuentas)`. La marca
depende de que la cuenta no exista, no de que su descripción esté vacía.

#### Scenario: Cuenta de compra 4 que no está en el plan
- **WHEN** un artículo tiene en `COD_CUENTA_COMPRA_4` un valor que no está en `CUENTAS.COD_CUENTA`
- **THEN** aparece su fila con `ROL_CUENTA` = `COMPRA_4`, ese `COD_CUENTA` y `DESCRIPCION_CUENTA` =
  `(No existe en el plan de cuentas)`.

### Requirement: Filtros
Los tres parámetros son opcionales y SHALL combinarse entre sí con Y:

- `P_COD_CUENTA`: devuelve solo las asignaciones cuyo `COD_CUENTA` es igual al indicado, sin incluir subcuentas.
- `P_TABLA`: devuelve solo filas de esa tabla.
- `P_ENTIDAD`: devuelve solo filas cuya `ENTIDAD` contenga el texto, sin distinguir mayúsculas. Un texto vacío o
  solo con espacios equivale a no filtrar.

Un filtro sin coincidencias, incluida una tabla o cuenta inexistente, SHALL devolver cero filas sin error.

#### Scenario: Lectura cuenta → entidades
- **WHEN** se filtra con `P_COD_CUENTA` igual a una cuenta asignada en varias tablas
- **THEN** se listan todas las entidades que la tienen en cualquiera de las columnas incluidas, y ninguna con
  otra cuenta.

#### Scenario: Lectura entidad → cuentas
- **WHEN** se filtra con `P_TABLA` = `ARTICULOS` y `P_ENTIDAD` con parte de la descripción de un artículo
- **THEN** se listan todas las cuentas incluidas de los artículos cuya descripción contiene ese texto, y ninguna
  fila de otra tabla.

#### Scenario: Tabla inexistente
- **WHEN** se ejecuta con `P_TABLA` = `MOVIMIENTOS_FONDOS`
- **THEN** devuelve cero filas.

### Requirement: Pantalla de consulta
El formulario `abm/consulta_afectacion_cuentas` SHALL ser de solo consulta: no permite modificar la
configuración. Tiene estos controles:

- `CUENTA`: selector opcional que ofrece solo las cuentas imputables (de movimiento) del plan `CUENTAS`, con
  código y descripción.
- `TABLA`: lista fija con la opción vacía "Todas" y las nueve tablas.
- `ENTIDAD`: texto de la entidad.
- `BTN_BUSCAR` y `BTN_EXPORTAR`.

`BTN_BUSCAR` SHALL llenar `GRILLA_AFECTACION` con el resultado de `PROC_LIST_AFECTACION_CUENTAS` para los
filtros cargados. Las columnas de la grilla siguen el mockup de la tarea: Tabla, Cód. entidad, Entidad, Rol
cuenta, Cód. jerárquico y Cuenta. Si no hay filas o el webservice falla, SHALL avisarlo con `BSAlert` y dejar la
grilla vacía.

#### Scenario: Selector de cuentas
- **WHEN** el usuario despliega `CUENTA`
- **THEN** ve solo cuentas imputables; ningún rubro (cuenta padre) aparece entre las opciones.

#### Scenario: Buscar sin filtros
- **WHEN** el usuario abre el formulario y presiona `BTN_BUSCAR` sin cargar nada
- **THEN** `GRILLA_AFECTACION` muestra todas las asignaciones, incluidas las que apuntan a cuentas no imputables.

#### Scenario: Buscar por cuenta
- **WHEN** el usuario elige una cuenta en `CUENTA` y presiona `BTN_BUSCAR`
- **THEN** `GRILLA_AFECTACION` muestra las entidades que tienen asignada exactamente esa cuenta.

#### Scenario: Sin resultados
- **WHEN** la búsqueda no devuelve filas
- **THEN** la grilla queda vacía y un `BSAlert` avisa que no hay asignaciones para los filtros.

### Requirement: Exportación a Excel
`BTN_EXPORTAR` SHALL exportar a Excel con `WebapiJKMT.exportar`, usando el webservice
`PROC_LIST_AFECTACION_CUENTAS` y los filtros de la última búsqueda con filas. Así el archivo tiene las mismas
filas que muestra la grilla, aunque después se hayan cambiado los controles. El archivo SHALL traer solo las
columnas de salida del listado, sin columnas técnicas. Si no hay una búsqueda con filas, SHALL avisar con
`BSAlert` y no llamar al servidor. Si el runtime no tiene `WebapiJKMT.exportar`, SHALL avisar con `BSAlert` que
la exportación no está disponible. Si la exportación falla, SHALL mostrar el error con `BSAlert`.

#### Scenario: Exportar lo buscado
- **WHEN** el usuario busca con `TABLA` = `CONCEPTOS_COMPRAS`, cambia `TABLA` a "Todas" sin volver a buscar y
  presiona `BTN_EXPORTAR`
- **THEN** se descarga un Excel con solo las filas de `CONCEPTOS_COMPRAS`, con las columnas `TABLA`,
  `COD_ENTIDAD`, `ENTIDAD`, `ROL_CUENTA`, `COD_CUENTA`, `CODIGO_JERARQUICO` y `DESCRIPCION_CUENTA`.

#### Scenario: Exportar sin filas
- **WHEN** el usuario presiona `BTN_EXPORTAR` sin haber buscado, o con la grilla vacía
- **THEN** un `BSAlert` avisa que no hay datos para exportar y no se llama al servidor.

#### Scenario: Runtime sin exportación
- **WHEN** el usuario busca con resultados y presiona `BTN_EXPORTAR` en un servidor donde
  `typeof WebapiJKMT.exportar` no es `'function'`
- **THEN** un `BSAlert` avisa que la exportación a Excel todavía no está disponible, sin error de JavaScript.
