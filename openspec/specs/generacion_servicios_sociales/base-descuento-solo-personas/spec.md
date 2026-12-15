# base-descuento-solo-personas Specification

## Purpose

Define sobre qué parte del importe de una solicitud de servicios sociales se calcula un descuento fijo
porcentual bajo `PRJ_PLENITUD`: solo sobre las personas, sin adicionales individuales, grupales ni
mascotas, tanto en las cuotas que se cobran como en los totales que muestra "Actualizar".

## Requirements

### Requirement: Base de personas de una solicitud
Para una configuración (`COD_CONFIGURACION`), el sistema SHALL definir:
- **Base de personas:** la suma de `CONFIG_CUOTA_PER_CLIENTES.IMPORTE` de los integrantes con
  `FECHA_SALIDA IS NULL` cuyo plan (`PLAN_SERVICIOS_SOCIALES.DESCRIPCION`) no contiene `'mascot'` ni
  `'plenipet'`, sin distinguir mayúsculas.
- **Total:** el resultado de `TOTAL_IMPORTE_CONFIG`, que suma integrantes activos, adicionales
  individuales (`CONFIG_CLIENTE_SERV_ADIC`) y adicionales grupales (`CONFIG_CUOTA_PER_SERV_ADIC`)
  sin baja.
- **Factor de base:** base de personas / total.

Con `PRJ_PLENITUD` inactivo, o con un total ≤ 0, el factor SHALL ser 1. `CLIENTES.ES_MASCOTA` SHALL
NOT intervenir en la clasificación.

#### Scenario: Solicitud con mascota
- **WHEN** con `PRJ_PLENITUD` activo, la configuración tiene integrantes SUPERPXE de 0, 2100, 2100 y
  4900, y uno con plan PLENIPET de 17000, sin adicionales
- **THEN** la base de personas es 9100, el total es 26100 y el factor es 9100 / 26100

#### Scenario: Solicitud con adicional grupal
- **WHEN** con `PRJ_PLENITUD` activo, la configuración tiene un integrante SUPERPXE con importe 0 y
  un adicional grupal PDF CONEXO de 2200
- **THEN** la base de personas es 0, el total es 2200 y el factor es 0

#### Scenario: Mascota marcada solo por el plan
- **WHEN** un integrante activo tiene plan PLENIPET y `CLIENTES.ES_MASCOTA = 0`
- **THEN** su importe no forma parte de la base de personas

#### Scenario: Sin PRJ_PLENITUD
- **WHEN** `PRJ_PLENITUD` no está en `TABLA_PRECOMPILADORES`
- **THEN** el factor es 1, cualquiera sea la composición de la solicitud

### Requirement: Descuento porcentual de la cuota sobre la base de personas
Al regenerar los descuentos de una cuota (`PROC_GENERAR_GASTO_DESCUENTO_CP`), con `PRJ_PLENITUD`
activo, cada fila vigente de `DESCUENTOS_FIJOS_CUOTAS_PERIOD` con `TIPO_DESCUENTO` porcentual y
`DESCUENTO` distinto de 100 SHALL calcularse como `IMPORTE_CUOTA × factor × DESCUENTO / 100`. Después
se aplica el redondeo a la centena cuando el contrato tiene `APLICA_REDONDEO = 1`, como hoy.

Los demás descuentos SHALL calcularse igual que antes del cambio:
- los fijos de importe;
- los fijos porcentuales de 100;
- los de zona de cobranza;
- el descuento por contrato (`DESC. CONT_SS`).

La firma y las columnas de salida del SP SHALL NOT cambiar.

#### Scenario: Cuota de una solicitud con mascota
- **WHEN** con `PRJ_PLENITUD` y `APLICA_REDONDEO = 1`, se regenera una cuota de 22900 de una
  configuración con base de personas 9100 y total 26100, que tiene un descuento `Porcentaje` 18
  vigente
- **THEN** el descuento grabado en `DESCUENTOS_CUOTAS_PERIODICAS` es 1400
  (`ROUND(22900 × 9100 / 26100 × 18 / 100 / 100) × 100`) y no 4100 como antes del cambio

#### Scenario: Descuento del 100 % sin cambios
- **WHEN** la misma cuota tiene un descuento `Porcentaje` 100 vigente
- **THEN** el descuento es 22900, igual que antes del cambio

#### Scenario: Descuento de importe sin cambios
- **WHEN** la configuración tiene un descuento `Importe` 19476 vigente
- **THEN** el descuento es 19476, cualquiera sea la base de personas

#### Scenario: Solicitud sin personas con importe
- **WHEN** la configuración tiene factor 0 y un descuento `Porcentaje` 18 vigente
- **THEN** ese descuento es 0

### Requirement: Totales de "Actualizar" sobre la base de personas
Al presionar "Actualizar" (`CONTROL_FORM_111121518`) en `abm/generacion_servicios_sociales`, con
`PRJ_PLENITUD` activo, cada fila vigente de `GRID_CUOTAS` con `TIPO_DESCUENTO` `Porcentaje` y
`DESCUENTO` distinto de 100 SHALL sumar `NUEVO_IMPORTE × factor × DESCUENTO / 100`. El factor es el
de la configuración de `txtCodConfiguracion`, después de evaluarla con `JKMT_EVAL_CONFIG`.

Se mantiene sin cambios:
- el filtro de vigencia por `fecha_actualizacion`;
- la suma de los descuentos de importe y de los de 100 %;
- el redondeo de `PRJ_PLENITUD` con `contratoAplicaRedondeo()`.

Sin `PRJ_PLENITUD`, el total SHALL calcularse igual que antes del cambio.

#### Scenario: Actualizar una solicitud con mascota
- **WHEN** con `PRJ_PLENITUD` y redondeo activos, `NUEVO_IMPORTE` es 26100, la base de personas es
  9100 y `GRID_CUOTAS` tiene un descuento `Porcentaje` 18 vigente a `fecha_actualizacion`
- **THEN** `txtDescuentosAplicados` muestra 1600 (`ROUND(1638 / 100) × 100`)
- **AND** `txtTotalConDescuentos` muestra 24500

#### Scenario: Actualizar con descuento del 100 %
- **WHEN** con la misma solicitud, `GRID_CUOTAS` tiene un descuento `Porcentaje` 100 vigente
- **THEN** `txtDescuentosAplicados` muestra 26100 y `txtTotalConDescuentos` muestra 0

#### Scenario: Fila de porcentaje recién cargada sin grabar
- **WHEN** el usuario agrega desde la pestaña Descuentos una fila `Porcentaje` 18 vigente sin grabar
  y presiona "Actualizar"
- **THEN** esa fila suma sobre la base de personas, igual que una fila grabada
