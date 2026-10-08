# generadorAsientosCompras/identificacion-proveedor-asientos-compras Specification

## Purpose

Permitir identificar a qué proveedor corresponde cada comprobante/asiento listado en el generador de asientos
de compras (`abm/generadorAsientosCompras`), y ordenar la grilla priorizando las columnas de estado.

## Requirements

### Requirement: NIT y razón social del proveedor en la grilla de comprobantes
La grilla `GRILLA_LISTADO_COMPROBANTES` SHALL mostrar, para cada comprobante devuelto por
`PROC_TRAER_ASIENTOS_COMPRAS` (webservice `getAsientosCompras`), la columna "NIT" con `PROVEEDORES.CUIT` y la
columna "Proveedor" con `PROVEEDORES.RAZON_SOCIAL` del proveedor del comprobante (`COD_PROVEEDOR`).
`PROC_TRAER_ASIENTOS_COMPRAS` SHALL devolver esos datos en los campos `CUIT` y `RAZON_SOCIAL`, sin cambiar sus
parámetros de entrada ni los campos que ya devuelve.

#### Scenario: Comprobante de un proveedor con NIT cargado
- **WHEN** el usuario presiona `btnActualizar` y el filtro trae un comprobante cuyo proveedor tiene
  `PROVEEDORES.CUIT` y `PROVEEDORES.RAZON_SOCIAL` cargados
- **THEN** la fila de ese comprobante muestra en "NIT" el `CUIT` y en "Proveedor" la `RAZON_SOCIAL` de ese
  proveedor

#### Scenario: Proveedor sin NIT cargado
- **WHEN** el filtro trae un comprobante cuyo proveedor tiene `PROVEEDORES.CUIT` nulo
- **THEN** la columna "NIT" de esa fila queda vacía, la columna "Proveedor" muestra la razón social y la grilla
  se carga sin error

#### Scenario: Filas de proveedores distintos
- **WHEN** el filtro trae comprobantes de dos proveedores distintos
- **THEN** cada fila muestra el NIT y la razón social de su propio proveedor, no los de otra fila

### Requirement: Código de asiento de módulo por fila
`PROC_TRAER_ASIENTOS_COMPRAS` SHALL devolver `COD_ASIENTO_MODULO` nulo para un comprobante sin registro en
`ASIENTOS_MODULOS`, aunque la fila anterior del resultado sí tenga asiento.

#### Scenario: Comprobante sin asiento después de uno con asiento
- **WHEN** el resultado de `PROC_TRAER_ASIENTOS_COMPRAS` trae un comprobante con asiento seguido de uno sin
  asiento
- **THEN** la fila del comprobante sin asiento tiene `COD_ASIENTO_MODULO` nulo

### Requirement: Ver Asiento en un comprobante sin asiento
Al hacer click en el ícono "Ver Asiento" (`VER_ASIENTO`) de una fila de `GRILLA_LISTADO_COMPROBANTES` cuyo
`COD_ASIENTO_MODULO` es nulo, el formulario SHALL mostrar el aviso "El comprobante seleccionado no posee un asiento
contable" y SHALL NOT abrir `MODAL_ASIENTOS_MODULOS`.

#### Scenario: Click en Ver Asiento de una fila sin asiento
- **WHEN** el usuario hace click en el ícono "Ver Asiento" de una fila sin asiento
- **THEN** se muestra el aviso "El comprobante seleccionado no posee un asiento contable" y no se abre el modal

#### Scenario: Click en Ver Asiento de una fila con asiento
- **WHEN** el usuario hace click en el ícono "Ver Asiento" de una fila con `COD_ASIENTO_MODULO`
- **THEN** se abre `MODAL_ASIENTOS_MODULOS` con ese asiento, igual que antes

### Requirement: Orden de columnas de la grilla de comprobantes
La grilla `GRILLA_LISTADO_COMPROBANTES` SHALL mostrar sus columnas en este orden: Ver Asiento
(`VER_ASIENTO`), Ver Comprobante (`VER_COMPROBANTE`), Asiento (`CON_ASIENTO`), Balanc (`BALANCEADO`), Contab
(`CONTABILIZADO`), C.C. (`CENTRO`), Cuenta (`CON_CUENTA`), Nro. Comprobante (`NRO_COMPROBANTE`), Nro. Interno
(`CODIGO_COMP`), NIT (`CUIT`), Proveedor (`RAZON_SOCIAL`), Tipo Comprobante (`TIPO_COMPROBANTE`), Total
(`TOTAL`), Asiento Modelo (`ASIENTO_MODELO`), Fecha (`FECHA`), Fecha Contable (`FECHA_CONTABLE`), Fecha Iva
(`FECHA_IVA`), Fecha Asiento (`FECHA_ASIENTO`).

#### Scenario: Grilla cargada
- **WHEN** el usuario presiona `btnActualizar` y la grilla se llena
- **THEN** los encabezados de `GRILLA_LISTADO_COMPROBANTES` aparecen de izquierda a derecha en el orden
  indicado

### Requirement: Acciones existentes sin regresión
Los controles `btnGenerarAsiento` ("Generar Asiento"), `btnEliminarAsiento` ("Eliminar Asiento") y la columna
`VER_ASIENTO` ("Ver Asiento") SHALL seguir comportándose igual que antes del cambio.

#### Scenario: Generar y ver asiento tras el cambio
- **WHEN** el usuario selecciona comprobantes sin asiento, presiona `btnGenerarAsiento`, vuelve a actualizar y
  hace click en el ícono de `VER_ASIENTO` de uno de ellos
- **THEN** el asiento se genera como antes y se abre en `MODAL_ASIENTOS_MODULOS` como antes

#### Scenario: Eliminar asiento tras el cambio
- **WHEN** el usuario selecciona comprobantes con asiento y presiona `btnEliminarAsiento`
- **THEN** los asientos se eliminan como antes
