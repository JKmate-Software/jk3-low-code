# estado-cuenta-mantenimiento Specification

## Purpose

Estado de cuenta (reporte `ReporteConfigCuotasPeriodicas`) de una configuración de cuotas periódicas
de mantenimiento. Muestra cada cuota y pago, y los totales abonado y pendiente, con los importes en el
formato de la moneda de la configuración.

## Requirements

### Requirement: Importes con el formato de la moneda de la configuración
`PROC_GET_CUOTAS_PERIODICAS_FMT` SHALL devolver, para cada fila de `PROC_GET_CUOTAS_PERIODICAS`, los
importes `MONTO_FMT`, `PUNITORIO_FMT`, `DESCUENTO_FMT`, `TOTAL_FMT`, `TOTAL_PEND_FMT`,
`TOTAL_PEND_FECHA_FMT` y `TOTAL_CANCELADO_FMT`. Cada uno SHALL formatearse con la cantidad de
decimales, el separador decimal y el separador de miles de la moneda `CONFIG_CUOTAS_PERIODICAS.COD_MONEDA`
del `PCOD_CONFIGURACION` recibido, sin símbolo de moneda. El reporte `ReporteConfigCuotasPeriodicas`
SHALL mostrar esos valores sin redondearlos.

#### Scenario: Cuota con centavos en Tepic
- **WHEN** se abre `ReporteConfigCuotasPeriodicas` con `PCOD_CONFIGURACION` 25551 en tepic-test (moneda
  1, PESOS MXN: 2 decimales, separador decimal `.`, separador de miles `,`) y la cuota 18 pago 15 tiene
  `TOTAL` 108.16
- **THEN** las columnas Monto y Total de esa fila muestran `108.16`, el mismo valor que Imputación y
  Facturación

#### Scenario: Importe con miles
- **WHEN** en la misma configuración una cuota tiene `TOTAL` 1240
- **THEN** la columna Total muestra `1,240.00`

#### Scenario: Moneda con otros separadores
- **WHEN** se abre el reporte en una base donde la moneda de la configuración usa separador decimal
  `,` y de miles `.` (por ejemplo, DESARROLLO, moneda 20 PESOS ARG)
- **THEN** un `TOTAL` de 1240 se muestra como `1.240,00`

#### Scenario: Configuración sin moneda
- **WHEN** `CONFIG_CUOTAS_PERIODICAS.COD_MONEDA` es NULL
- **THEN** los importes se formatean con la moneda corriente de la base (`CONFIGURACION_GENERAL`,
  macro `MONEDA_COR`)

### Requirement: Totales del pie calculados y formateados
`PROC_GET_CUOTAS_PERIODICAS_FMT` SHALL devolver en cada fila los totales de la configuración:
- `TOTAL_GRAL_FMT`: suma de `TOTAL`;
- `TOTAL_CANCELADO_GRAL_FMT`: suma de `TOTAL_CANCELADO`;
- `TOTAL_PEND_GRAL_FMT`: suma de `TOTAL_PEND`;
- `TOTAL_PEND_FECHA_GRAL_FMT`: suma de `TOTAL_PEND_FECHA`.

Cada total SHALL formatearse igual que los importes de las filas. El pie del reporte ("Total",
"Total Abonado", "Total Pendiente", "Total Pend. a la fecha") SHALL mostrar esos valores.

#### Scenario: Totales con centavos
- **WHEN** la configuración tiene cuotas canceladas por 108.16 y 49.50, y una pendiente por 108.16
- **THEN** el pie muestra Total Abonado `157.66`, Total Pendiente `108.16` y Total `265.82` (en
  formato MXN)

#### Scenario: Configuración sin cuotas
- **WHEN** `PCOD_CONFIGURACION` no tiene filas en `CUOTAS_PERIODICAS`
- **THEN** el SP no devuelve filas y el reporte sale sin detalle, como hoy

### Requirement: Compatibilidad con los consumidores actuales
`PROC_GET_CUOTAS_PERIODICAS` SHALL mantener su firma y su resultado. `ReporteConfigCuotasPeriodicas`
SHALL seguir recibiendo los mismos parámetros (`PCOD_CONFIGURACION`, `COD_EMPRESA_ENTRADA`), de modo
que los formularios que lo abren (`abm/abm_config_cuotas_periodicas`, `abm/consultageneralcliente`,
`abm/infoparcelas`, `abm/ConsultaMostradorServiciosSociales`, `abm/ver_grupo_afiliados`,
`abm/ficha_visaciones`) no requieran cambios.

#### Scenario: Formulario existente abre el reporte
- **WHEN** el botón `CONTROL_FORM_111749659` de `abm/abm_config_cuotas_periodicas` llama a
  `ReporteJKMT.stimulsoft("ReporteConfigCuotasPeriodicas", { PCOD_CONFIGURACION, COD_EMPRESA_ENTRADA })`
- **THEN** el reporte se genera con los importes formateados, sin errores de parámetros

#### Scenario: Grillas que usan el SP original
- **WHEN** un formulario llama al webservice `PROC_GET_CUOTAS_PERIODICAS`
- **THEN** recibe las mismas columnas y valores numéricos que antes del cambio
