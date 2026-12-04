# numero-comprobante-proveedor-honduras Specification

## Purpose

Define con qué formato el formulario `ordenescompra` (1002011537) valida, controla duplicados y graba el
número de las facturas, notas de crédito y notas de débito de proveedor en bases con `PRJ_HONDURAS`, para
que coincida con lo cargado históricamente desde Delphi y con lo que esperan los reportes.

## Requirements

### Requirement: Número de FC/NC/ND de proveedor en formato Delphi para Honduras

En una base con `PRJ_HONDURAS` en `TABLA_PRECOMPILADORES`, cuando `param_modalidad` es
`FACTURACIONPROVEEDORES`, `NOTACREDITO` o `NOTADEBITO`, el formulario SHALL armar el número del
comprobante a partir de las cajas del control `NROTALONARIO` como:

`LPAD(NRO_COMPROBANTE_EMPRESA_NROTALONARIO, 3, '0') || LPAD(NRO_COMPROBANTE_PUNTO_NROTALONARIO, 3, '0') || '0' || LPAD(NRO_COMPROBANTE_VALOR_NROTALONARIO, 8, '0')`

(15 dígitos, sin guiones), y MUST usar ese mismo valor en el webservice `ValidarNroComp`
(`PNRO_COMPROBANTE`), en `existefacturaProveedor` (`NRO_COMPROBANTE_ENTRA`), en
`COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` al grabar con `btnGrabar` y en
`SEMI_COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` al usar `btnCerrar`.

#### Scenario: Factura de proveedor
- **WHEN** en Honduras, con modalidad `FACTURACIONPROVEEDORES`, el operador carga establecimiento `1`,
  punto `1` y correlativo `2106054` y graba
- **THEN** `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` queda `'001001002106054'`
- **AND** `FORMATO_COMPROBANTE_HONDURAS('001001002106054', <CODIGO_AFIP del tipo>)` devuelve
  `'001-001-<CODIGO_AFIP>-02106054'`

#### Scenario: Nota de crédito y nota de débito
- **WHEN** en Honduras, con modalidad `NOTACREDITO` o `NOTADEBITO`, el operador carga establecimiento
  `000`, punto `009` y correlativo `00000123` y graba
- **THEN** `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` queda `'000009000000123'`

#### Scenario: Encabezado semi temporal desde btnCerrar
- **WHEN** en Honduras, con modalidad `FACTURACIONPROVEEDORES`, el operador presiona `btnCerrar`
  (`BTNCERRAR_CLICK`)
- **THEN** la fila de `SEMI_COMPROBANTES_PROVEEDORES` queda con el `NRO_COMPROBANTE` de 15 dígitos y
  `LETRA = '0'`
- **AND** al grabar después con `btnGrabar`, `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` queda con el mismo
  número

### Requirement: LETRA '0' para FC/NC/ND de proveedor en Honduras

En las mismas condiciones (`PRJ_HONDURAS` y modalidad `FACTURACIONPROVEEDORES`, `NOTACREDITO` o
`NOTADEBITO`), el formulario MUST grabar `COMPROBANTES_PROVEEDORES.LETRA = '0'`, igual que Delphi.

#### Scenario: Letra grabada
- **WHEN** en Honduras se graba una factura de proveedor con establecimiento `001`
- **THEN** `COMPROBANTES_PROVEEDORES.LETRA` queda `'0'`

### Requirement: Duplicados contra lo cargado desde Delphi

En las mismas condiciones, el control de duplicados SHALL detectar un comprobante ya existente del mismo
proveedor y tipo aunque haya sido cargado desde Delphi, porque compara contra el mismo formato de 15
dígitos.

#### Scenario: Número ya cargado desde Delphi
- **WHEN** en Honduras el operador carga para el proveedor `12237`, tipo `18`, establecimiento `001`,
  punto `001` y correlativo `02106054` (ya existe como `COD_COMPROBANTE_PROVEEDOR` 155299) y valida o
  graba
- **THEN** `PROC_CTRL_NRO_COMPPROV` devuelve el mensaje "Ya se ha cargado el comprobante de este
  Proveedor" y el comprobante no se graba

### Requirement: Validación de las cajas del número en Honduras

En las mismas condiciones, el formulario MUST rechazar el número, sin llamar a `ValidarNroComp` ni grabar,
si alguna de las tres cajas está vacía, si alguna contiene caracteres que no son dígitos, si el
establecimiento o el punto superan 3 dígitos, si el correlativo supera 8 dígitos o si el correlativo es
cero.

#### Scenario: Caja vacía
- **WHEN** en Honduras, con modalidad `FACTURACIONPROVEEDORES`, la caja del correlativo está vacía y el
  operador presiona "Validar número" o graba
- **THEN** se muestra "Ingrese valores en el nro de comprobante." y no se graba nada

#### Scenario: Caracteres no numéricos o largo excedido
- **WHEN** en Honduras la caja del establecimiento contiene `P` o el correlativo tiene 9 dígitos
- **THEN** se muestra "Debe ingresar un numero de comprobante valido" y no se graba nada

### Requirement: Autorrelleno con ceros al perder el foco

En las mismas condiciones, cuando una caja de `NROTALONARIO` pierde el foco y su valor contiene
únicamente dígitos sin superar el largo destino, el formulario SHALL completarla con ceros a la izquierda:
`NRO_COMPROBANTE_EMPRESA_NROTALONARIO` y `NRO_COMPROBANTE_PUNTO_NROTALONARIO` a 3,
`NRO_COMPROBANTE_VALOR_NROTALONARIO` a 8. Una caja vacía o con un valor inválido MUST quedar sin cambios.

#### Scenario: Cajas completadas
- **WHEN** en Honduras, con modalidad `FACTURACIONPROVEEDORES`, el operador carga `1`, `1` y `2106054` y
  sale de cada caja
- **THEN** las cajas muestran `001`, `001` y `02106054`

#### Scenario: Vacío o inválido sin cambios
- **WHEN** en Honduras la caja del establecimiento queda vacía o con `P`, o el correlativo tiene 9 dígitos,
  y el operador sale de la caja
- **THEN** la caja conserva lo que cargó el operador y la validación muestra su mensaje al validar o grabar

#### Scenario: Fuera de FC/NC/ND de Honduras
- **WHEN** la modalidad es `ORDENCOMPRA` o `NOTAPEDIDO`, o la base no tiene `PRJ_HONDURAS`
- **THEN** las cajas se completan con los largos de `ordenescompra/autocompletar-numero-comprobante` (en
  Honduras, `ORDENCOMPRA`/`NOTAPEDIDO` usan 1-4-8, que conserva el formato `'P-0011-NNNNNNNN'`)

### Requirement: Sin cambios fuera de FC/NC/ND de Honduras

El formato de número de las modalidades `ORDENCOMPRA` y `NOTAPEDIDO`, y el de todas las modalidades en
bases sin `PRJ_HONDURAS`, MUST seguir siendo el actual.

#### Scenario: Nota de pedido en Honduras
- **WHEN** en Honduras se graba una nota de pedido del talonario 379 (letra `P`, punto `11`)
- **THEN** `COMPROBANTES_PROVEEDORES.NRO_COMPROBANTE` queda con formato `'P-0011-NNNNNNNN'`

#### Scenario: Otro país
- **WHEN** en una base sin `PRJ_HONDURAS` se graba una factura de proveedor
- **THEN** el número se valida y graba igual que antes del cambio
