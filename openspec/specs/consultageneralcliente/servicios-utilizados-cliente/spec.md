# servicios-utilizados-cliente Specification

## Purpose

Permite al operador de `abm/consultageneralcliente` consultar, sin abrir el Delphi, el saldo de servicios disponibles de un cliente y el detalle de los servicios que ya consumió, replicando el TabSheet4 de `UFormConsultaGralCliente`.

## Requirements

### Requirement: Consulta de servicios disponibles por cliente
El sistema SHALL mostrar, en la grilla `GrillaServDisponibles` del tab "Servicios Utilizados", el saldo de servicios disponibles del cliente consultado, calculado por `PROC_GET_SERV_ADQ_DISP_X_CLI(COD_CLIENTE)` vía el webservice homónimo `PROC_GET_SERV_ADQ_DISP_X_CLI`, agrupando `HIST_ARTICULOS_ADQUIRIDOS` por artículo con `SUM(CANTIDAD * CASE WHEN ALTA_BAJA = 'A' THEN 1 ELSE -1 END)`.

#### Scenario: Cliente con servicios disponibles
- **WHEN** el operador busca un cliente en `abm/consultageneralcliente` y ese cliente tiene altas registradas en `HIST_ARTICULOS_ADQUIRIDOS`
- **THEN** `GrillaServDisponibles` muestra una fila por artículo con `RESERVADO_A` (`'CLI: ' || nombre del cliente`), `DESCRIPCION` del artículo y `CANTIDAD` (saldo altas menos bajas)

#### Scenario: Cliente sin servicios adquiridos
- **WHEN** el operador busca un cliente que no tiene filas en `HIST_ARTICULOS_ADQUIRIDOS`
- **THEN** `GrillaServDisponibles` queda vacía, sin error de consola

### Requirement: Consulta de servicios utilizados por cliente y propuesta
El sistema SHALL mostrar, en la grilla `GrillaServUtilizados` del tab "Servicios Utilizados", el detalle de servicios consumidos (bajas) del cliente consultado y, cuando hay una propuesta seleccionada, también los consumidos en esa propuesta, calculado por `PROC_GET_SERV_UTIL_X_CLI_PROP(COD_CLIENTE, COD_PROPUESTA)` vía el webservice homónimo `PROC_GET_SERV_UTIL_X_CLI_PROP`, como UNION de la rama `HA.COD_CLIENTE = :COD_CLIENTE` y la rama `HA.COD_PROPUESTA_USO = :COD_PROPUESTA`, ambas filtradas por `ALTA_BAJA = 'B'` y ordenadas por FECHA, NRO_COMPROBANTE, DESCRIPCION.

#### Scenario: Cliente con bajas propias
- **WHEN** el operador busca un cliente con filas `ALTA_BAJA = 'B'` en `HIST_ARTICULOS_ADQUIRIDOS` para su `COD_CLIENTE`
- **THEN** `GrillaServUtilizados` muestra una fila por baja con FECHA, NRO_COMPROBANTE, CANTIDAD, DESCRIPCION y RESERVADO_A

#### Scenario: Cliente con propuesta seleccionada que consumió servicios
- **WHEN** el operador consulta un cliente con una propuesta seleccionada y existen filas con `COD_PROPUESTA_USO` igual al `COD_PROPUESTA` de esa propuesta
- **THEN** `GrillaServUtilizados` incluye también esas filas, además de las bajas propias del cliente, aunque el mismo consumo aparezca dos veces (una por cada rama) cuando corresponde a ambas condiciones

### Requirement: La columna "Reservado a" nunca queda vacía
El sistema SHALL construir `RESERVADO_A` en `PROC_GET_SERV_UTIL_X_CLI_PROP` con `COALESCE(HA.OBSERVACION, '')` concatenado al identificador de cliente o propuesta, de forma que la columna nunca quede completamente vacía aunque `OBSERVACION` sea NULL.

#### Scenario: Baja sin observación cargada
- **WHEN** una fila de `HIST_ARTICULOS_ADQUIRIDOS` con `ALTA_BAJA = 'B'` tiene `OBSERVACION` NULL
- **THEN** `GrillaServUtilizados` muestra igual `RESERVADO_A` con al menos `'CLI: ' || nombre del cliente` (rama cliente) o `'PROP: ' || legajo de la propuesta` (rama propuesta), sin quedar en blanco

### Requirement: Limpieza de grillas al cambiar de cliente
El sistema SHALL limpiar `GrillaServDisponibles` y `GrillaServUtilizados` antes de recargarlas cada vez que se consulta un cliente distinto, para no arrastrar datos del cliente anterior.

#### Scenario: Cambio de cliente consultado
- **WHEN** el operador ya consultó un cliente A (con datos cargados en ambas grillas) y busca un cliente B
- **THEN** `limpiarGrillas()` vacía `GrillaServDisponibles` y `GrillaServUtilizados` antes de que `MostrarTablas()` dispare `cargarServiciosDisponibles`/`cargarServiciosUtilizados` para el cliente B
