**Tarea JKmate:** #7008 -- Analizar en el ISR las propuestas con un contrato dado de baja que salen todas canceladas (propuesta 98128)
**Ticket JKmate:** #72215 -- Reportes Fiscales

# Proposal

## Why

En `PROC_CONSULTA_ISR_TEPIC`, cuando una propuesta migrada de Intelisis tiene un contrato cancelado,
todos sus contratos salen con `FECHA_BAJA` / `FECHACANCELACION`, aunque los demás sigan vigentes.
Ejemplo: en la propuesta 98128 solo está cancelado el 119848 (ATAU-4200), pero también salen dados de
baja los vigentes 119846 y 119847. Diagnóstico completo en
`docs/explorations/7008-isr-baja-por-propuesta.md`.

La causa está en el bloque de ventas migradas (< 01/01/2026): la fecha sale de la venta de
cancelación de `MIG_VENTA` buscada **por propuesta**, sin el artículo del contrato, sin filtrar
`ESTATUS = 'CONCLUIDO'` y con `FIRST 1` sin orden. Hoy afecta a unos 255 contratos vigentes de
propuestas con alguna cancelación.

Además, 457 contratos cancelados tienen `CONTRATOS.FECHA_BAJA` = 1900-01-01, un valor por defecto
de la migración. Para 205 de ellos Intelisis tiene la fecha real de cancelación.

## What Changes

- **`PROC_CONSULTA_ISR_TEPIC` (cambio q):** en ventas migradas, la fecha de baja y de cancelación de
  cada contrato sale de las cancelaciones `CONCLUIDO` de **su propio artículo**, con la misma regla
  que ya usan los importes de cancelación:
  1. artículo exacto;
  2. si no hay: mismo prefijo de 5 caracteres, siempre que ningún otro contrato de la propuesta tenga
     ese artículo exacto.

  Si hay varias, se toma la última (`MAX`). Si no hay ninguna, queda la `FECHA_BAJA` de `CONTRATOS`,
  igual que hoy. Misma firma y mismas columnas: solo cambian `FECHA_BAJA` y `FECHACANCELACION`.
- **Corrección de datos en `CONTRATOS` (tepic-prod):** los 457 contratos **cancelados** con
  `FECHA_BAJA` = 1900-01-01 pasan a:
  - la fecha de cancelación de Intelisis, con la regla de arriba: 205 contratos;
  - 31/07/2016 si Intelisis no tiene ningún dato de baja: 252 contratos, todos con alta hasta el
    16/05/2016. Es una decisión del desarrollador (2026-11-27).

  Los 457 reciben además `COD_MOTIVO_BAJA` = 4 ("Cancelación automática"). Hoy todos lo tienen nulo.
- Los 2 contratos **vigentes** con 1900-01-01 (uno es el 91575) quedan fuera. Se reportan a IT con
  las otras inconsistencias: 3 contratos vigentes en JakeMate que tienen una cancelación CONCLUIDA en
  Intelisis (91575, 107103 y 133820).

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `proc_consulta_isr_tepic/consulta-isr`: requirement nuevo "Fecha de baja por contrato en ventas
  migradas". La corrección de `CONTRATOS` es de datos y no agrega requirements.

## Impact

- **Código/formulario afectado:** ninguno de `JK3-ADA/Forms/`. El panel 913 "ISR" muestra las fechas
  nuevas sin cambios de código.
- **Tools MCP para cambio estructural:** no aplica.
- **Cambios de BD (tepic-prod, `firebird-clientes`, `base: "tepic-prod"`):** sin cambios de esquema.
  - `CREATE OR ALTER PROCEDURE PROC_CONSULTA_ISR_TEPIC` (excepción de trabajo directo en tepic-prod):
    `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7008-isr-fecha-baja-por-contrato-01-sp.sql`,
    con su rollback previo.
  - `MERGE` sobre `CONTRATOS.FECHA_BAJA` y `CONTRATOS.COD_MOTIVO_BAJA` (457 filas):
    `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-7008-isr-fecha-baja-por-contrato-02-contratos-fecha-baja.sql`,
    con su rollback previo. Es un cambio de datos de producción **fuera de la excepción**, que cubre
    SPs y tablas del ISR, no `CONTRATOS`: se aplica solo con el ok explícito del desarrollador sobre
    el script y no se sube al repositorio de migraciones.
- **Consumidores de `PROC_CONSULTA_ISR_TEPIC`:** `JKMT_DONDE_SE_USA('PROC_CONSULTA_ISR_TEPIC', NULL,
  NULL, NULL)` en tepic-prod (2026-11-27) no devuelve ninguno, pero esa función no detecta el panel
  913 "ISR" ni su webservice 111741876, que sí usan el SP.
  - Panel 913 "ISR" / webservice 111741876 (riesgo MEDIO): cambia solo la lógica interna, con la
    misma firma. Los contratos vigentes dejan de salir con fecha de baja.
- **Otros consumidores de `CONTRATOS.FECHA_BAJA`:** cualquier consulta o reporte que filtre por fecha
  de baja va a ver bajas reales (2016-2025) en lugar de 1900-01-01. En el ISR, el estatus de
  otorgamiento al corte ("cancelado con baja <= `FECHA_HASTA` = Otorgado") no cambia con
  `FECHA_HASTA` >= 31/12/2025, porque todas las fechas nuevas son anteriores. Con un corte anterior,
  un contrato dado de baja después de ese corte deja de salir como cancelado-otorgado, que es lo
  correcto.
- **Triggers:** `CONTRATOS` solo tiene triggers before insert (`CRE_CONTRATOS`, `TR_CONTRATOS_INS`,
  `TR_CONTRATOS_2`). Ninguno se dispara con el `MERGE`.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
