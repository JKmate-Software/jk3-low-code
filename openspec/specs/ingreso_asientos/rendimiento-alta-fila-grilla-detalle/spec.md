# rendimiento-alta-fila-grilla-detalle Specification

## Purpose

Garantiza que el tiempo de alta de una fila nueva en `GRILLA_DET_ASIENTOS` (formulario
`ingreso_asientos`) no crezca con la cantidad de filas ya cargadas, evitando llamadas de red
redundantes al repintar celdas ya resueltas.

## Requirements

### Requirement: Pintado de celda sin recomputar descripción ya resuelta
El evento `ONPINTARCELDA` de `GRILLA_DET_ASIENTOS`, en las columnas CUENTA, PROVEEDOR, EMPLEADO y
CLIENTE, SHALL devolver la descripción ya almacenada en la fila (`data[fila].CUENTA`,
`data[fila].PROVEEDOR`, `data[fila].EMPLEADO`, `data[fila].CLIENTE`) y NO SHALL invocar
`getDescripcionCodCuenta`, `getDescripcionCodProveedor`, `getDescripcionCodEmpleado` ni
`getDescripcionCodCliente` durante el repintado de celdas.

#### Scenario: Repintado tras agregar una fila nueva no dispara webservices por las filas existentes
- **WHEN** el usuario agrega la fila N a `GRILLA_DET_ASIENTOS` y la grilla repinta las N filas
  (incluidas las ya cargadas con CUENTA/PROVEEDOR/EMPLEADO/CLIENTE resueltos)
- **THEN** `ONPINTARCELDA` no ejecuta ninguna llamada `WebserviceJKMT.Ejecutar` para esas columnas
  en ninguna de las N filas, y cada celda muestra el valor ya presente en `data[fila]`

#### Scenario: Tiempo de alta estable a medida que crece la grilla
- **WHEN** se agregan filas sucesivas a `GRILLA_DET_ASIENTOS` con CUENTA/PROVEEDOR/EMPLEADO/CLIENTE
  ya cargados en las filas previas
- **THEN** el tiempo de alta de cada fila nueva se mantiene estable y no aumenta en función de la
  cantidad de filas ya cargadas

### Requirement: Resolución inicial de descripciones no se ve afectada
La carga inicial de un asiento existente (`completarGrillaDetAsientos`) y la selección de un valor
vía browser (evento `CLICKBUSCAR` de CUENTA/PROVEEDOR/EMPLEADO/CLIENTE) SHALL seguir resolviendo y
guardando la descripción en `data[fila].<CAMPO>` exactamente igual que antes de este change.

#### Scenario: Carga de un asiento existente sigue resolviendo descripciones
- **WHEN** se abre un asiento existente y `completarGrillaDetAsientos` completa la grilla de
  detalle
- **THEN** cada fila queda con `CUENTA`/`PROVEEDOR`/`EMPLEADO`/`CLIENTE` resueltos igual que antes
  del cambio en `ONPINTARCELDA`

#### Scenario: Selección por browser sigue guardando código y descripción juntos
- **WHEN** el usuario elige un valor de CUENTA (u otra de las 4 columnas) mediante el browser desde
  el evento `CLICKBUSCAR`
- **THEN** la fila queda con `COD_CUENTA` y `CUENTA` (u el código/descripción correspondiente)
  guardados juntos, igual que antes del cambio en `ONPINTARCELDA`
