# datos-cupon-cobranza Specification

## Purpose

Exponer, vía stored procedures Firebird, los datos del cupón de cobranza de Servicios Sociales
(circuito `CONFIG_CUOTAS_PERIODICAS`) que hoy arma con SQL embebido el reporte Delphi
`ReporteReciboPaviottiSS.pas`, como paso previo a migrar ese reporte a JK3.

## Requirements

### Requirement: Contrato de Servicios Sociales en CONS_RECIBO_MOVIMIENTO_ENCAB
El stored procedure `CONS_RECIBO_MOVIMIENTO_ENCAB` SHALL devolver el campo `COD_CONFIGURACION`
(join a `CUOTAS_PERIODICAS` por `COD_MOVIMIENTO_FONDO`), usado como "Contrato" del cupón de
Servicios Sociales. Si el movimiento no tiene cuotas periódicas asociadas, `COD_CONFIGURACION`
SHALL ser `NULL`.

#### Scenario: Movimiento de un cupón de Servicios Sociales
- **WHEN** se invoca `CONS_RECIBO_MOVIMIENTO_ENCAB` con el `COD_MOVIMIENTO_FONDO` del cupón
  `X-0025-00001526` (Paviotti)
- **THEN** el resultado incluye `COD_CONFIGURACION = 91027`

#### Scenario: Movimiento sin cuotas periódicas asociadas
- **WHEN** se invoca `CONS_RECIBO_MOVIMIENTO_ENCAB` con un `COD_MOVIMIENTO_FONDO` que no tiene
  registro en `CUOTAS_PERIODICAS`
- **THEN** el resultado incluye `COD_CONFIGURACION = NULL`

### Requirement: Dirección de cobro en CONS_RECIBO_MOVIMIENTO_ENCAB
El stored procedure `CONS_RECIBO_MOVIMIENTO_ENCAB` SHALL devolver el campo `DIRECCION_COBRO`
("Dir." del cupón), calculado como: `LUGAR_COBRO_SEGUN_MEDIO(PC.COD_MEDIO_COBRO).DETALLE` (medio
de cobro del comprobante asociado al movimiento, vía `COMPROBANTES.COD_MOVIMIENTO_FONDO`); si es
`NULL`, `COALESCE(PC.DIRECCION, domicilio del cliente)`; concatenado con el nombre del nivel
socioeconómico del cliente (`NIVELES_SOCIOECONOMICOS.NOMBRE`) — misma lógica que arma hoy
`ReporteReciboPaviottiSS.pas` (campo `MemoDIRECCION`).

#### Scenario: Cupón con lugar de cobro resuelto por medio de cobro
- **WHEN** se invoca `CONS_RECIBO_MOVIMIENTO_ENCAB` con el `COD_MOVIMIENTO_FONDO` del cupón
  `X-0025-00001526`
- **THEN** el resultado incluye `DIRECCION_COBRO = 'GARAY 43 C'` (mismo valor que muestra hoy el
  cupón impreso, sección "Dir.")

### Requirement: Período de cuota en CONS_RECIBO_MOVIMIENTO_COBROS
El stored procedure `CONS_RECIBO_MOVIMIENTO_COBROS` SHALL devolver los campos
`DET_FECHA_PERIODO` (tomado de `CUOTAS_PERIODICAS.FECHA_CUOTA`) y `DET_FECHA_PERIODO_FMT`
(el mismo valor formateado como `MM/AAAA`) para cada cuota periódica pagada en el movimiento.

#### Scenario: Cobro de una cuota periódica de junio 2026
- **WHEN** se invoca `CONS_RECIBO_MOVIMIENTO_COBROS` con el `COD_MOVIMIENTO_FONDO` del cupón
  `X-0025-00001526`, que incluye el pago de la cuota con `FECHA_CUOTA = 2026-06-01`
- **THEN** la fila del concepto correspondiente incluye `DET_FECHA_PERIODO = 2026-06-01` y
  `DET_FECHA_PERIODO_FMT = '06/2026'`

### Requirement: Integrantes activos del cupón
El stored procedure `CONS_RECIBO_MOV_INTEGRANTES`, dado un parámetro
`COD_CONFIGURACION`, SHALL devolver los integrantes de `CONFIG_CUOTA_PER_CLIENTES` con
`FECHA_SALIDA IS NULL` (activos), con nombre (`CLIENTES`) y fecha de habilitación, ordenados por
`ORDEN` ascendente.

#### Scenario: Cupón con dos integrantes activos
- **WHEN** se invoca `CONS_RECIBO_MOV_INTEGRANTES` con `COD_CONFIGURACION = 91027`
- **THEN** el resultado devuelve 2 filas, ordenadas por `ORDEN`, cada una con nombre del cliente y
  fecha de habilitación, excluyendo cualquier integrante con `FECHA_SALIDA` no nulo

### Requirement: Servicios adicionales del cupón
El stored procedure `CONS_RECIBO_MOV_SERVICIOS`, dado un parámetro
`COD_CONFIGURACION`, SHALL devolver los servicios adicionales de `CONFIG_CUOTA_PER_SERV_ADIC`
(`FECHA_BAJA IS NULL`), agrupados por grupo de plan (`INNER JOIN GRUPO_PLANES_SERV_SOCIALES` vía
`PLAN_SERVICIOS_SOCIALES`), con descripción en el formato `CODIGO_GRUPO_DESCRIPCION` — usando
`CODIGO_GRUPO` y `DESCRIPCION` del propio `GRUPO_PLANES_SERV_SOCIALES`, no de
`PLAN_SERVICIOS_SOCIALES` — e importe sumado por grupo.

#### Scenario: Cupón con dos servicios adicionales
- **WHEN** se invoca `CONS_RECIBO_MOV_SERVICIOS` con `COD_CONFIGURACION = 91027`
- **THEN** el resultado devuelve 2 filas, cada una con descripción en formato
  `CODIGO_GRUPO_DESCRIPCION` (del grupo) e importe

### Requirement: Plan, cobrador y zona del cupón
El stored procedure `CONS_RECIBO_MOV_PLAN_COBRADOR`, dado un parámetro
`COD_CONFIGURACION`, SHALL devolver una única fila con: Plan (`PLAN_SERVICIOS_SOCIALES.ABREVIATURA`
del integrante titular, es decir el de menor `ORDEN`), y un campo Cobrador/Zona armado como un
único string formateado `LPAD(COBRADORES.LEGAJO,3,'0') || '- Zona: ' || LPAD(ZONA_COBRANZA.LEGAJO,3,'0')`,
alcanzados desde `CONFIG_CUOTAS_PERIODICAS.COD_MEDIO_COBRO` vía `MEDIOS_COBROS` -> `ZONA_COBRANZA`
-> `COBRADORES` — misma lógica que arma hoy `ReporteReciboPaviottiSS.pas`.

#### Scenario: Cupón con plan, cobrador y zona resueltos
- **WHEN** se invoca `CONS_RECIBO_MOV_PLAN_COBRADOR` con `COD_CONFIGURACION = 91027`
- **THEN** el resultado devuelve una única fila con `Plan = 'PAV 06'` y
  `Cobrador = '007- Zona: 007'`
