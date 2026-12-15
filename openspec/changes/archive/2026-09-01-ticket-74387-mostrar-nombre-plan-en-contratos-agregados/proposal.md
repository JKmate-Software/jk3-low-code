**Ticket JKmate:** #74387 -- Mostrar productos adicionales en Contratos Agregados

## Why

En `abm/contratos_agregados`, las filas de tipo "Plan adicional" (agregadas por el change
`mostrar-planes-adicionales-en-contratos-agregados`, que distingue `TIPO_AGREGADO='Plan adicional'`
de `'Agregado nuevo'`) no indican **cuál** plan/producto adicional fue agregado (ej. "Cremación").
El dato ya está disponible sin joins nuevos: las 4 ramas de `PROC_GET_CONTRATOS_AGREGADOS` ya
joinean `PLAN_SERVICIOS_SOCIALES PS` (necesario para el filtro por plan), pero `PS.DESCRIPCION`
nunca se selecciona como columna de salida. Sin este dato, quien revisa la grilla ve que hubo un
plan adicional pero no cuál, perdiendo justo la información que el ticket 74387 pide mostrar.

## What Changes

- `PROC_GET_CONTRATOS_AGREGADOS` SHALL agregar un nuevo campo de salida con el nombre del plan
  (`PS.DESCRIPCION`), poblado únicamente en las ramas de "Plan adicional"
  (`CONFIG_CLIENTE_SERV_ADIC` / `CONFIG_CLIENTE_SERV_ADIC_TEMP`); en las ramas de "Agregado nuevo"
  el campo queda `NULL` (decisión explícita: ese caso no es el que reporta el ticket).
- `GRILLA_AGREGADOS` en `abm/contratos_agregados` (formId `111741486`) SHALL mostrar esa columna,
  visible cerca de `TIPO_AGREGADO`.
- Fuera de alcance: `reporteContratosAgregados` (ya excluido del change anterior por decisión
  explícita de Diego; no se reabre acá).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `contratos_agregados/planes-adicionales-individuales`: el requirement "La fila distingue
  explícitamente un plan adicional de un agregado nuevo" se extiende para exigir también el nombre
  del plan/producto adicional en las filas de tipo "Plan adicional".

## Impact

- **Código/formulario afectado**: procedure `PROC_GET_CONTRATOS_AGREGADOS` (compartido entre
  `abm/contratos_agregados` y `100841137-modificarcontratos`); grilla `GRILLA_AGREGADOS`
  (`abm/contratos_agregados`, formId `111741486`).
- **Tools MCP para el cambio estructural**: `agregar_columna_grilla` sobre `GRILLA_AGREGADOS`,
  seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: sí — `CREATE OR ALTER PROCEDURE PROC_GET_CONTRATOS_AGREGADOS` agregando un
  campo de salida al final del `RETURNS`. El script se redacta en
  `db-scripts/100841137-modificarcontratos/pendientes/` (misma carpeta usada en los changes
  anteriores sobre este mismo procedure) y espera confirmación explícita de Diego antes de
  ejecutarse — ningún DDL se corre directo contra la base.
- **Dependencias nuevas**: ninguna — no se agregan webservices/browsers/reportes nuevos a
  `dependencias/dependencias.json`.
