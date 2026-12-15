## Why

`PROC_LLAMADA_A_SERVICIO_SEP` invoca a `PROC_INGRESO_ARTS_SERVICIO_SEP` con 20 argumentos, pero el
procedure tiene 21 parámetros desde el change archivado `2026-11-03-fl-lista-precios-ingreso-art-servicio-sep`
(agregó `COD_LISTA_PRECIO_ARTICULO INTEGER` nullable, sin `DEFAULT`, al final de la firma). El
llamador nunca se actualizó: rompe toda conversión de llamada a servicio de sepelio, con
`COD_ERROR = -7` al insertar el primer artículo. Es una regresión introducida por ese change, no un
comportamiento nuevo a definir.

## What Changes

- Editar `PROC_LLAMADA_A_SERVICIO_SEP`: agregar `NULL` como 21er argumento
  (`COD_LISTA_PRECIO_ARTICULO`) en su única invocación a `PROC_INGRESO_ARTS_SERVICIO_SEP`. Sin cambios
  de firma en ningún procedure, sin cambios de JS/webservice/controles.

## Capabilities

Sin cambios de requisitos de spec: es la corrección de un defecto que rompía el comportamiento ya
documentado (conversión de llamada a servicio de sepelio), no la introducción ni modificación de un
requisito. `skip_specs: true` en `.openspec.yaml`.

### New Capabilities

(ninguna)

### Modified Capabilities

(ninguna)

## Impact

- **Código/BD afectada**: `PROC_LLAMADA_A_SERVICIO_SEP` (stored procedure), sin tabla ni formulario
  tocados directamente.
- **Cambio de BD**: `CREATE OR ALTER PROCEDURE PROC_LLAMADA_A_SERVICIO_SEP` — script completo en
  `db-scripts/funeraria_art/pendientes/` (mismo `NombreFormulario` que el script previo sobre este
  procedure, `db-scripts/funeraria_art/aplicados/20261028-proc-llamada-a-servicio-sep-trasladar-moneda.sql`).
  Rollback (estado actual completo del procedure) en `db-scripts/funeraria_art/rollback/`.
- **Sin tools MCP de estructura**: no se toca ningún control, webservice, browser ni reporte.
- **Sin dependencias nuevas** en `dependencias.json`.
- **Consumidores** (`JKMT_DONDE_SE_USA('PROC_LLAMADA_A_SERVICIO_SEP', ...)`, vía webservice
  `Insertar_Llamada_a_Ser_Sep`): `abm/consulta_llamadas_cc`, `abm/llamada_art`, `abm/llamada_cob_paq`.
  Riesgo **MEDIO** en los tres (cambio solo de lógica interna del procedure, misma firma) — hoy los
  tres están rotos para esta conversión; el fix los repara, no introduce riesgo nuevo.
