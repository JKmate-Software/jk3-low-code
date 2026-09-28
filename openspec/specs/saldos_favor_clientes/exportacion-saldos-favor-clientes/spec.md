# exportacion-saldos-favor-clientes Specification

## Purpose

Define el contenido del Excel de saldos a favor de clientes que exporta `abm/saldos_favor_clientes`,
incluido el estado ACTIVO/INACTIVO de cada cliente según sus solicitudes de servicios sociales.

## Requirements

### Requirement: Estado del cliente en el Excel de saldos a favor
El Excel `saldos_favor_clientes.xlsx` que genera `btnExportar` (`BTNEXPORTAR_CLICK`) SHALL incluir,
en cada fila, la columna `ESTADO_CLIENTE` que devuelve `PROC_SALDOS_FAVOR`. El valor SHALL
calcularse a partir de las solicitudes de servicios sociales del cliente de esa fila
(`CONFIG_CUOTAS_PERIODICAS` con el mismo `COD_CLIENTE`) y del estado de cada una
(`COD_ESTADO_DEUDA` → `ESTADOS_DEUDAS`, el "Estado Deuda" de *Generación de servicios sociales*):

- `ACTIVO` cuando al menos una solicitud del cliente tiene un estado con `ESTADOS_DEUDAS.ACTIVA = 1`.
- `INACTIVO` cuando el cliente tiene al menos una solicitud y ninguna tiene `ESTADOS_DEUDAS.ACTIVA = 1`.
- Vacío (`NULL`) cuando el cliente no tiene ninguna solicitud en `CONFIG_CUOTAS_PERIODICAS`.

El estado SHALL reflejar la situación de las solicitudes al momento de generar el Excel, no a la
fecha del saldo a favor.

#### Scenario: Cliente con una sola solicitud activa
- **WHEN** se exporta un período que incluye un saldo a favor de un cliente con una única solicitud
  cuyo `COD_ESTADO_DEUDA` corresponde a un estado con `ACTIVA = 1` (p.ej. "Activa")
- **THEN** la fila de ese saldo en el Excel tiene `ESTADO_CLIENTE` = `ACTIVO`

#### Scenario: Cliente con solicitudes activas y retiradas
- **WHEN** se exporta un saldo a favor de un cliente con varias solicitudes, al menos una en un estado
  con `ACTIVA = 1` y el resto con `ACTIVA = 0` (p.ej. "Retirada")
- **THEN** la fila tiene `ESTADO_CLIENTE` = `ACTIVO`

#### Scenario: Cliente con todas las solicitudes retiradas
- **WHEN** se exporta un saldo a favor de un cliente cuyas solicitudes están todas en estados con
  `ACTIVA = 0`
- **THEN** la fila tiene `ESTADO_CLIENTE` = `INACTIVO`

#### Scenario: Cliente sin solicitudes de servicios sociales
- **WHEN** se exporta un saldo a favor de un cliente sin filas en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** la fila tiene la celda `ESTADO_CLIENTE` vacía

#### Scenario: Varios saldos del mismo cliente
- **WHEN** un cliente tiene más de un saldo a favor en el período exportado
- **THEN** todas sus filas muestran el mismo `ESTADO_CLIENTE`

### Requirement: El resto del Excel y la consulta en pantalla no cambian
La exportación SHALL conservar las columnas actuales, con el mismo nombre y formato (incluida
`FECHA` en `DD/MM/YYYY` y sin `MOTIVO_USO`, `RECEPTOR`, `EQUIPO_VENTA`, `EXPEDIENTE`,
`TIPO_COMPROBANTE`), y las mismas filas que antes para un mismo rango `FECHA_DESDE`/`FECHA_HASTA`.
La grilla `grillaSaldos` que carga `btnConsultar` (`BTNCONSULTAR_CLICK`) SHALL seguir mostrando las
mismas columnas que antes.

#### Scenario: Mismas filas y columnas previas
- **WHEN** se exporta un rango de fechas antes y después del cambio
- **THEN** el Excel nuevo tiene la misma cantidad de filas y los mismos valores en las columnas
  previas, con `ESTADO_CLIENTE` como única columna agregada

#### Scenario: Consulta en pantalla sin cambios
- **WHEN** se presiona `btnConsultar` con un rango de fechas válido
- **THEN** `grillaSaldos` muestra las mismas columnas que antes del cambio, sin una columna de estado
