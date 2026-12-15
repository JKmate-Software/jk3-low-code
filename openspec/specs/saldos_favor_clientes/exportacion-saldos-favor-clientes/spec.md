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

### Requirement: Vencimiento de las solicitudes activas en el Excel y en la grilla de saldos a favor
El Excel `saldos_favor_clientes.xlsx` que genera `btnExportar` (`BTNEXPORTAR_CLICK`) SHALL incluir,
en cada fila, la columna `VENCIMIENTO` que devuelve `PROC_SALDOS_FAVOR`, ubicada después de
`ESTADO_CLIENTE`. La grilla `grillaSaldos` que carga `btnConsultar` (`BTNCONSULTAR_CLICK`) SHALL
mostrar el mismo valor en la columna "Vencimiento", ubicada después de "Documento". El valor SHALL ser la lista sin repetir, en orden alfabético y separada por
`' - '`, de los tipos de vencimiento (`TIPOS_VENCIMIENTOS.DESCRIPCION`, el dato "Vencimiento de la
Solicitud" de `abm/ConsultaMostradorServiciosSociales`) de las solicitudes del cliente de esa fila
(`CONFIG_CUOTAS_PERIODICAS` con el mismo `COD_CLIENTE`) cuyo estado tiene `ESTADOS_DEUDAS.ACTIVA = 1`,
tomando el tipo de `CONTRATOS_SS.COD_TIPO_VENCIMIENTO` del producto de cada solicitud.

- Las solicitudes con `ESTADOS_DEUDAS.ACTIVA` distinto de 1 (o sin estado) SHALL ignorarse.
- La celda SHALL quedar vacía cuando el cliente no tiene solicitudes activas, o cuando ninguna de ellas
  tiene tipo de vencimiento en su producto.
- Cada saldo a favor SHALL seguir siendo un único registro: la columna no agrega filas.
- El valor SHALL reflejar las solicitudes al momento de generar el Excel, no a la fecha del saldo.

#### Scenario: Cliente con una solicitud activa
- **WHEN** se exporta un período con un saldo a favor de un cliente que tiene una única solicitud en
  un estado con `ACTIVA = 1` y cuyo producto tiene tipo de vencimiento "Vencimiento 2"
- **THEN** la fila de ese saldo tiene `VENCIMIENTO` = `Vencimiento 2`

#### Scenario: Varias solicitudes activas con el mismo tipo
- **WHEN** el cliente del saldo tiene dos solicitudes activas cuyos productos tienen el mismo tipo de
  vencimiento (p.ej. cliente 470589 en DESARROLLO, "prueba 1")
- **THEN** `VENCIMIENTO` muestra ese tipo una sola vez (`prueba 1`) y el saldo sigue en una sola fila

#### Scenario: Varias solicitudes activas con tipos distintos
- **WHEN** el cliente del saldo tiene solicitudes activas con tipos "Vencimiento 2" y "Vencimiento 1"
  (p.ej. cliente 4965966 en Plenitud)
- **THEN** `VENCIMIENTO` = `Vencimiento 1 - Vencimiento 2` en una sola fila

#### Scenario: Solicitud activa y solicitud dada de baja
- **WHEN** el cliente tiene una solicitud activa con "Vencimiento 2" y otra con `ACTIVA = 0` con
  "Vencimiento 4"
- **THEN** `VENCIMIENTO` = `Vencimiento 2`

#### Scenario: Cliente solo con solicitudes inactivas
- **WHEN** todas las solicitudes del cliente del saldo están en estados con `ACTIVA = 0`
- **THEN** la celda `VENCIMIENTO` queda vacía (y `ESTADO_CLIENTE` sigue siendo `INACTIVO`)

#### Scenario: Cliente sin solicitudes
- **WHEN** el cliente del saldo no tiene filas en `CONFIG_CUOTAS_PERIODICAS`
- **THEN** la celda `VENCIMIENTO` queda vacía

#### Scenario: Solicitud activa sin tipo de vencimiento
- **WHEN** el cliente tiene solicitudes activas pero ninguno de sus productos tiene
  `CONTRATOS_SS.COD_TIPO_VENCIMIENTO`
- **THEN** la celda `VENCIMIENTO` queda vacía (`ESTADO_CLIENTE` = `ACTIVO`)

#### Scenario: Vencimiento en la grilla
- **WHEN** se presiona `btnConsultar` con un rango que incluye saldos del cliente 470589 en DESARROLLO
- **THEN** `grillaSaldos` muestra la columna "Vencimiento" después de "Documento", con `prueba 1` en
  las filas de ese cliente

### Requirement: El resto del Excel y la consulta en pantalla no cambian
La exportación SHALL conservar las columnas actuales, con el mismo nombre y formato (incluida
`FECHA` en `DD/MM/YYYY` y sin `MOTIVO_USO`, `RECEPTOR`, `EQUIPO_VENTA`, `EXPEDIENTE`,
`TIPO_COMPROBANTE`), y las mismas filas que antes para un mismo rango `FECHA_DESDE`/`FECHA_HASTA`.
La grilla `grillaSaldos` que carga `btnConsultar` (`BTNCONSULTAR_CLICK`) SHALL seguir mostrando las
mismas columnas que antes, más "Vencimiento" como única columna agregada.

#### Scenario: Mismas filas y columnas previas
- **WHEN** se exporta un rango de fechas antes y después del cambio
- **THEN** el Excel nuevo tiene la misma cantidad de filas y los mismos valores en las columnas
  previas, con `ESTADO_CLIENTE` y `VENCIMIENTO` como únicas columnas agregadas

#### Scenario: Consulta en pantalla sin cambios
- **WHEN** se presiona `btnConsultar` con un rango de fechas válido
- **THEN** `grillaSaldos` muestra las mismas columnas que antes del cambio más "Vencimiento" después
  de "Documento", sin columna de estado del cliente
