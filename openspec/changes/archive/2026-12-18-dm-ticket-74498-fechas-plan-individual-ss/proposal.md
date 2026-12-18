**Ticket JKmate:** #74498 -- Error al ingresar un plan individual conexo

## Why

En el formulario `111161007` "Generación de Servicios Sociales Jk3" (`abm/generacion_servicios_sociales`),
cuando el operador agrega un plan individual a un integrante (PLAN_MESHADA1, HADA, MESHADA2/3, AO
individual...), el plan se guarda en `CONFIG_CLIENTE_SERV_ADIC` sin `FECHA_ALTA` ni
`FECHA_HABILITACION`. La función `AgregarSolicitante()` del JS del formulario no envía fechas (las
líneas están comentadas) y `PROC_SET_CONFIG_CLI_SERV_ADIC` graba en la temporal lo que recibe, que
`PROC_GUARDAR_CUOPER_DE_TEMPO` copia tal cual a la tabla definitiva. En plenitud-prod hay 949 filas
sin fecha desde 2025 (598 activas), creciendo en 2026: en noviembre, 194 de 300 altas.

Además, `editarServicio()` (cambio de importe en la grilla de servicios) llama al mismo SP sin
fechas y, como el SP hace `UPDATE OR INSERT`, borra las fechas de un plan que sí las tenía.

## What Changes

- `PROC_SET_CONFIG_CLI_SERV_ADIC`: los parámetros `FECHA_ALTA`, `FECHA_BAJA`, `FECHA_HABILITACION`
  y `FECHA_VENCIMIENTO_PLAN` pasan de `VARCHAR(15)` a `DATE` (**BREAKING** para quien lo llame con
  texto; único consumidor: este formulario). El SP completa las fechas que no lleguen:
  - `FECHA_ALTA`: la enviada; si no, la que ya tenía la fila temporal; si no, **fecha del día** si
    el integrante ya existía en el contrato guardado, o su **`FECHA_INGRESO`** si es un integrante
    nuevo (todavía no guardado).
  - `FECHA_HABILITACION`: la enviada; si no, la que ya tenía; si no, igual a `FECHA_ALTA`.
  - `FECHA_BAJA` y `FECHA_VENCIMIENTO_PLAN`: se graban tal cual llegan (sin valor por defecto).
- Webservice `PROC_SET_CONFIG_CLI_SERV_ADIC` (COD 111121370): los 4 parámetros de fecha pasan de
  `VarChar(15)` a `Date`.
- JS del formulario: `editarServicio()` reenvía las fechas de la fila (formato `YYYY-MM-DD`) para no
  perderlas; `AgregarSolicitante()` sigue sin enviarlas y las resuelve el SP.
- Fuera de alcance: corregir las 949 filas ya grabadas sin fecha (decisión del desarrollador: sin
  script de corrección), y `PROC_SET_CUO_PER_SER_ADI_TEMP` (planes grupales, que sí reciben fecha).

## Capabilities

### New Capabilities
- `generacion_servicios_sociales/fechas-plan-individual`: fechas de alta y habilitación de los planes
  individuales (servicios adicionales por integrante) al agregarlos o editarlos en el formulario.

### Modified Capabilities
<!-- Ninguna: no hay requisitos existentes sobre estas fechas. -->

## Impact

- **Código/formulario afectado**: `111161007` `abm/generacion_servicios_sociales`, JS general del
  formulario (funciones `AgregarSolicitante()` y `editarServicio()`). No está montado en
  `JK3-ADA/Forms/`: hay que tomarlo (`jkmate-form-checkout`) antes de editar.
- **Tools MCP**: sin cambios estructurales (controles/columnas/eventos). Parámetros del webservice con
  `modificar_parametro_webservice` previa toma con `jkmate-dep-checkout`; cierre con
  `compilar_y_previsualizar`.
- **Base de datos**: `CREATE OR ALTER PROCEDURE PROC_SET_CONFIG_CLI_SERV_ADIC`
  (`db-scripts/generacion_servicios_sociales/pendientes/alter-proc-set-config-cli-serv-adic-fechas.sql`,
  respaldo en `rollback/`). Sin cambios de esquema de tablas.
- **Consumidores (`JKMT_DONDE_SE_USA`, DESARROLLO y plenitud-prod)**:
  - Webservice `PROC_SET_CONFIG_CLI_SERV_ADIC` (riesgo ALTO: cambia el tipo de 4 parámetros) →
    único consumidor `abm/generacion_servicios_sociales` (FORM_SCRIPTS), que se adapta en este
    mismo change.
  - Ningún SP, trigger, browser ni reporte depende del SP. `XPROC_SET_CONFIG_CLI_SERV_ADIC` es una
    copia sin uso y no se toca.
- **Despliegue**: SP + webservice + formulario pasan juntos a Plenitud. El SP solo ya corrige el
  ticket (completa las fechas que no llegan), pero sin el JS nuevo `editarServicio()` seguiría
  borrando `FECHA_BAJA`/`FECHA_VENCIMIENTO_PLAN` al editar; ver design.md, Migration Plan.
- **Dependencias nuevas**: ninguna (el webservice ya está linkeado al formulario).
