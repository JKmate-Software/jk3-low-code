# administradorAsientosVentas/identificacion-cliente-asientos-ventas Specification

## Purpose

Permitir identificar a qué cliente corresponde cada comprobante/asiento listado en el administrador de asientos de
ventas (`abm/administradorAsientosVentas`), y ordenar la grilla priorizando las columnas de estado.

## Requirements

### Requirement: Nro. de documento y nombre del cliente en la grilla de comprobantes
La grilla `GRILLA_LISTADO_COMPROBANTES` SHALL mostrar, para cada comprobante devuelto por
`PROC_TRAER_ASIENTOS_VENTAS` (webservice `getAsientosVentas`), la columna "Nro. Documento" con
`CLIENTES.NRO_DOCUMENTO` y la columna "Cliente" con `CLIENTES.NOMBRE` del cliente del comprobante (`COD_CLIENTE`).
`PROC_TRAER_ASIENTOS_VENTAS` SHALL devolver esos datos en los campos `NRO_DOCUMENTO` y `CLIENTE`, sin cambiar sus
parámetros de entrada ni los campos que ya devuelve.

#### Scenario: Comprobante de un cliente con documento cargado
- **WHEN** el usuario presiona `btnActualizar` y el filtro trae un comprobante cuyo cliente tiene
  `CLIENTES.NRO_DOCUMENTO` y `CLIENTES.NOMBRE` cargados
- **THEN** la fila de ese comprobante muestra en "Nro. Documento" el `NRO_DOCUMENTO` y en "Cliente" el `NOMBRE` de
  ese cliente

#### Scenario: Cliente sin documento cargado
- **WHEN** el filtro trae un comprobante cuyo cliente tiene `CLIENTES.NRO_DOCUMENTO` nulo
- **THEN** la columna "Nro. Documento" de esa fila queda vacía, la columna "Cliente" muestra el nombre y la grilla
  se carga sin error

#### Scenario: Filas de clientes distintos
- **WHEN** el filtro trae comprobantes de dos clientes distintos
- **THEN** cada fila muestra el nro. de documento y el nombre de su propio cliente, no los de otra fila

### Requirement: Asiento de módulo por fila
`PROC_TRAER_ASIENTOS_VENTAS` SHALL devolver `COD_ASIENTO_MODULO` nulo para un comprobante sin registro en
`ASIENTOS_MODULOS`, y `COD_ASIENTO_MODELO`/`ASIENTO_MODELO` según el propio comprobante, aunque la fila anterior
del resultado sí tenga asiento.

#### Scenario: Comprobante sin asiento después de uno con asiento
- **WHEN** el resultado de `PROC_TRAER_ASIENTOS_VENTAS` trae un comprobante con asiento seguido de uno sin asiento
- **THEN** la fila del comprobante sin asiento tiene `COD_ASIENTO_MODULO` nulo y su `COD_ASIENTO_MODELO` es el que
  devuelve `ESTADO_ASIENTOS_VENTAS_JK3` para ese comprobante

### Requirement: Orden de columnas de la grilla de comprobantes
La grilla `GRILLA_LISTADO_COMPROBANTES` SHALL mostrar sus columnas en este orden: Asiento (`VER_ASIENTO`), Comp
(`VER_COMPROBANTE`), Con Asiento (`CON_ASIENTO`), Balanceado (`BALANCEADO`), Contabilizado (`CONTABILIZADO`), Dist.
Correcta (`CENTRO`), Con cuenta (`CON_CUENTA`), Número (`NRO_COMPROBANTE`), Nro. Documento (`NRO_DOCUMENTO`), Cliente
(`CLIENTE`), Tipo Compr. (`TIPO_COMPROBANTE`), Total (`TOTAL`), Asiento Modelo (`ASIENTO_MODELO`), Codigo Asiento
Contable (`CODIGO_ASIENTO_CONTABLE`), Condicionales (`CONDICIONALES`), Fecha (`FECHA`), F. Asiento (`FECHA_ASIENTO`).

#### Scenario: Grilla cargada
- **WHEN** el usuario presiona `btnActualizar` y la grilla se llena
- **THEN** los encabezados de `GRILLA_LISTADO_COMPROBANTES` aparecen de izquierda a derecha en el orden indicado

### Requirement: Acciones existentes sin regresión
La columna `VER_ASIENTO`, la columna `VER_COMPROBANTE`, la columna `CONDICIONALES`, los botones de Imprimir Asiento
(`IMPRIMIRASIENTO_CLICK`), Generar Asiento (`GENERARASIENTO_CLICK`) y Eliminar Asiento (`ELIMINARASIENTO_CLICK`) y la
selección múltiple de `GRILLA_LISTADO_COMPROBANTES` SHALL seguir comportándose igual que antes del cambio para
comprobantes con asiento, y SHALL tratar como "sin asiento" a los comprobantes que no lo tienen.

#### Scenario: Ver comprobante, condicionales y asiento tras el cambio
- **WHEN** el usuario hace click en los íconos de `VER_ASIENTO`, `VER_COMPROBANTE` y `CONDICIONALES` de una fila con
  asiento
- **THEN** se abren el asiento, el comprobante y los condicionales de esa fila como antes

#### Scenario: Generar asiento en selección mixta
- **WHEN** el usuario selecciona un comprobante con asiento y, debajo, uno sin asiento, y presiona Generar Asiento
- **THEN** se genera el asiento del comprobante sin asiento (no queda excluido por heredar el asiento de la fila
  anterior) y el comprobante con asiento se ignora, como antes

#### Scenario: Eliminar en selección mixta
- **WHEN** el usuario selecciona un comprobante con asiento seguido de uno sin asiento y presiona Eliminar Asiento
- **THEN** se elimina solo el asiento del comprobante que lo tiene; el comprobante sin asiento se ignora

#### Scenario: Imprimir y eliminar asientos tras el cambio
- **WHEN** el usuario selecciona comprobantes con asiento y presiona Imprimir Asiento o Eliminar Asiento
- **THEN** se imprimen o eliminan solo los asientos de esos comprobantes, como antes
