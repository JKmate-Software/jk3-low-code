# analisis-descuento-solo-personas Specification

## Purpose

Define cómo el análisis de actualización de importes (`btnAnalisis`) calcula los importes de descuento
de cada solicitud bajo `PRJ_PLENITUD`: sobre las personas sin mascota de la sesión, para anticipar lo
que se va a cobrar después de grabar.

## Requirements

### Requirement: Importes de descuento del análisis sobre las personas
`PROC_GET_ANAL_ACT_IMP_VAR` SHALL calcular `IMPORTE_DESCUENTO` e `IMPORTE_DESCUENTO_NUEVO` sobre la
base de personas de `TEMP_VARIABLES_SERV_SOC` cuando se cumplen todas estas condiciones:
- `PRJ_PLENITUD` está activo;
- el descuento vigente de la configuración (`PROC_GET_DESC_CONFIG`) no es de tipo `Importe`;
- ese descuento es distinto de 100.

La base de personas sale de las filas de la sesión que son personas (`COD_CLIENTE` no nulo y `ORDEN`
nulo) cuyo plan no contiene `'mascot'` ni `'plenipet'`:
- Para `IMPORTE_DESCUENTO`: `SUM(IMPORTE)` de esas filas, con el plan `COD_PLAN_SERVICIO`, por
  `DESCUENTO / 100`.
- Para `IMPORTE_DESCUENTO_NUEVO`: `SUM(IMPORTE_NUEVO)` de esas filas, con el plan
  `COALESCE(COD_PLAN_NUEVO, COD_PLAN_SERVICIO)`, por `DESCUENTO / 100`.

`IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC` y `PORC_VARIACION_GRAL` SHALL seguir derivándose de esos
valores con la misma fórmula que hoy, y `IMPORTE` e `IMPORTE_NUEVO` siguen siendo el total. Con el
descuento de tipo `Importe`, con el de 100 o sin `PRJ_PLENITUD`, el cálculo SHALL ser el de antes del
cambio. La firma y las columnas de salida SHALL NOT cambiar.

#### Scenario: Solicitud con adicional grupal
- **WHEN** con `PRJ_PLENITUD` activo, la sesión tiene para una configuración una persona con
  `IMPORTE` 20000 e `IMPORTE_NUEVO` 22000, un adicional grupal (`COD_CLIENTE` nulo) con 2200 y 2400, y
  un descuento `Porcentaje` 18 vigente
- **THEN** `IMPORTE_DESCUENTO` es 3600 (18 % de 20000) e `IMPORTE_DESCUENTO_NUEVO` es 3960 (18 % de
  22000)
- **AND** `IMPORTE_CON_DESC` es 18600 (22200 − 3600) e `IMPORTE_NUEVO_DESC` es 20440 (24400 − 3960)

#### Scenario: Integrante que pasa a un plan de mascota
- **WHEN** un integrante de la sesión tiene `COD_PLAN_NUEVO` con un plan PLENIPET
- **THEN** su `IMPORTE` cuenta para `IMPORTE_DESCUENTO` si su plan actual no es de mascota, y su
  `IMPORTE_NUEVO` no cuenta para `IMPORTE_DESCUENTO_NUEVO`

#### Scenario: Descuento del 100 % sin cambios
- **WHEN** el descuento vigente es `Porcentaje` 100
- **THEN** `IMPORTE_DESCUENTO` es el `IMPORTE` total y `IMPORTE_DESCUENTO_NUEVO` es el
  `IMPORTE_NUEVO` total, igual que antes del cambio

#### Scenario: Sin PRJ_PLENITUD
- **WHEN** `PRJ_PLENITUD` no está activo
- **THEN** los importes de descuento se calculan sobre el total, igual que antes del cambio
