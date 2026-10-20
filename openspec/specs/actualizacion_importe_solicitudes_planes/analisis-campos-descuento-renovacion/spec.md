# analisis-campos-descuento-renovacion Specification

## Purpose

Completar la grilla `GRILLA_ANALISIS` del modal `modalAnalisis` para que muestre, junto a los campos
ya existentes, la variación neta de descuento y las fechas de renovación que `PROC_GET_ANAL_ACT_IMP_VAR`
ya calcula, de forma que el usuario que analiza un ajuste de importe vea el impacto real del contrato
incluso cuando tiene un descuento configurado.

## Requirements

### Requirement: La grilla de análisis muestra la variación e importes netos de descuento
Al presionar `btnAnalisis`, el evento `BTNANALISIS_CLICK` SHALL cargar en `GRILLA_ANALISIS`, además de
las columnas ya existentes, las columnas `PORC_VARIACION_GRAL`, `IMPORTE_CON_DESC`,
`IMPORTE_NUEVO_DESC`, `IMPORTE_DESCUENTO` e `IMPORTE_DESCUENTO_NUEVO`, con el valor devuelto por
`PROC_GET_ANAL_ACT_IMP_VAR` para cada registro, sin recalcularlo en el cliente.

#### Scenario: Contrato con descuento configurado
- **WHEN** el usuario presiona `btnAnalisis` y entre los registros devueltos por
  `PROC_GET_ANAL_ACT_IMP_VAR` hay un contrato con `TIPO_DESCUENTO` distinto de `'-'` (es decir, con un
  registro vigente en `DESCUENTOS_FIJOS_CUOTAS_PERIOD` para ese `COD_CONFIGURACION`)
- **THEN** la fila de ese contrato en `GRILLA_ANALISIS` muestra `PORC_VARIACION_GRAL` (el porcentaje de
  variación calculado sobre `IMPORTE_NUEVO_DESC` vs `IMPORTE_CON_DESC`), junto con
  `IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC`, `IMPORTE_DESCUENTO` e `IMPORTE_DESCUENTO_NUEVO`, todos con
  el valor tal cual lo devuelve el webservice

#### Scenario: Contrato sin descuento configurado
- **WHEN** el usuario presiona `btnAnalisis` y entre los registros devueltos por
  `PROC_GET_ANAL_ACT_IMP_VAR` hay un contrato sin descuento asociado
- **THEN** la fila de ese contrato en `GRILLA_ANALISIS` muestra igualmente las columnas
  `PORC_VARIACION_GRAL`, `IMPORTE_CON_DESC`, `IMPORTE_NUEVO_DESC`, `IMPORTE_DESCUENTO` e
  `IMPORTE_DESCUENTO_NUEVO` con el valor que devuelve el webservice para ese registro (sin que la
  grilla los oculte ni los reemplace por un valor fijo)

### Requirement: La grilla de análisis muestra las fechas de renovación del contrato
Al presionar `btnAnalisis`, el evento `BTNANALISIS_CLICK` SHALL cargar en `GRILLA_ANALISIS`, además de
las columnas ya existentes, las columnas `FECHA_RENOVACION`, `FECHA_PROXIMA_RENOVACION` y
`FECHA_ULTIMA_RENOVACION`, formateadas como `DD/MM/YYYY` antes de invocar
`FuncionesGrillas.llenarGrilla`, igual que ya ocurre con `FECHA_INICIO` y `FECHA_HASTA_DESCUENTO`.

#### Scenario: Registro con las tres fechas de renovación presentes
- **WHEN** `PROC_GET_ANAL_ACT_IMP_VAR` devuelve un registro con `FECHA_RENOVACION`,
  `FECHA_PROXIMA_RENOVACION` y `FECHA_ULTIMA_RENOVACION` no nulas
- **THEN** `GRILLA_ANALISIS` muestra las tres fechas formateadas como `DD/MM/YYYY`

#### Scenario: Registro sin una renovación previa registrada
- **WHEN** `PROC_GET_ANAL_ACT_IMP_VAR` devuelve un registro con `FECHA_RENOVACION` nula (el contrato
  nunca tuvo una renovación ejecutada en `CONFIG_CUOTA_PER_RENOVA`)
- **THEN** la columna `FECHA_RENOVACION` de ese registro en `GRILLA_ANALISIS` se muestra vacía, sin
  provocar un error de formateo en el evento `BTNANALISIS_CLICK`
