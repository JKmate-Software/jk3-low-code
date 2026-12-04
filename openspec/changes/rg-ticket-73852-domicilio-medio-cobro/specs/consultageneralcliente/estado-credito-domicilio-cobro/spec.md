## Purpose

Define qué domicilio de cobro muestra el estado de crédito (`ReporteCuotasCredito`) para que el cobrador
sepa dónde se le cobra al cliente, según el medio de cobro asignado al crédito.

## ADDED Requirements

### Requirement: Domicilio del medio de cobro del crédito
`PROC_GET_DET_CRE_X_COD` (webservice `getDetalleCreditoXCod`) SHALL devolver en `DIRECCION_MEDIO_COBRO`
el `DETALLE` de `LUGAR_COBRO_SEGUN_MEDIO` para el `CREDITOS.COD_MEDIO_COBRO` del crédito consultado
cuando su `TIPO` es `'DOMICILIO'`, sin depender de que el medio de cobro tenga `COD_CLIENTE` cargado ni
de los otros medios de cobro del cliente.

#### Scenario: Crédito con medio de cobro a domicilio
- **WHEN** se consulta `PROC_GET_DET_CRE_X_COD(146772)` (cliente 251115, `COD_MEDIO_COBRO` 2133431, tipo DOMICILIO)
- **THEN** `DIRECCION_MEDIO_COBRO` es "CTO RICARDO FLORES MAGON 458 OJO DE AGUA, TEPIC, NAYARIT … OJO DE AGUA - TEPIC -CP 63023"

#### Scenario: Medio de cobro a domicilio sin cliente cargado
- **WHEN** se consulta un crédito cuyo medio de cobro a domicilio no tiene `MEDIOS_COBROS.COD_CLIENTE` (créditos 148944 y 148945 en Tepic)
- **THEN** `DIRECCION_MEDIO_COBRO` trae el domicilio de ese medio (no queda vacío)

#### Scenario: Cliente con varios medios de cobro
- **WHEN** un cliente tiene varios medios de cobro y el crédito consultado usa uno que no es el de mayor `COD_MEDIO_COBRO`
- **THEN** `DIRECCION_MEDIO_COBRO` corresponde al medio del crédito, no al último medio del cliente

### Requirement: Sin domicilio de cobro para medios que no son a domicilio
`DIRECCION_MEDIO_COBRO` SHALL ser `NULL` cuando el medio de cobro del crédito es de tipo banco, tarjeta
o convenio, o cuando el crédito no tiene medio de cobro, para no imprimir cuentas, CBU ni números de
tarjeta bajo la etiqueta "Domicilio Medio de Cobro".

#### Scenario: Medio de cobro no domicilio
- **WHEN** se consulta un crédito cuyo `LUGAR_COBRO_SEGUN_MEDIO(COD_MEDIO_COBRO).TIPO` es `'BANCO'`, `'TARJETA'` o `'CONVENIO'`
- **THEN** `DIRECCION_MEDIO_COBRO` es `NULL` y "Domicilio Medio de Cobro" (Text105) sale en blanco

### Requirement: Estado de crédito con ambos domicilios
`ReporteCuotasCredito` SHALL mostrar "Domicilio" (Text11, `datosPersonalClientes.DIRECCION`, domicilio
particular) y, aparte, "Domicilio Medio de Cobro" (Text62/Text105,
`getDetalleCreditoXCod.DIRECCION_MEDIO_COBRO`), sin cambiar el contenido de "Domicilio".

#### Scenario: Estado de crédito del caso del ticket
- **WHEN** se imprime el estado de crédito del crédito 146772 desde Consulta General de Cliente
- **THEN** "Domicilio" muestra Flores Magón 822, Senderos del Monte, y "Domicilio Medio de Cobro" muestra Flores Magón 458, Ojo de Agua

#### Scenario: Disponible en Tepic
- **WHEN** se imprime el estado de crédito en la base de Tepic (`tepic-remote-test`) después de la migración
- **THEN** el reporte muestra el campo "Domicilio Medio de Cobro" con el mismo comportamiento que en DESARROLLO
