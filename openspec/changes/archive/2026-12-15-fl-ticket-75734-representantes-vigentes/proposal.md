**Tarea JKmate:** #7241 -- [Ticket: 75734] ERROR: LISTADO DE REPRESENTANTES
**Ticket JKmate:** #75734 -- ERROR: LISTADO DE REPRESENTANTES

# Proposal

## Why

En el módulo Funeraria, al registrar un nuevo PreServicio (`abm/llamada_dat_per`, paso "Datos
Iniciales"), el combo **Representante** (`ddlVendedor`) lista también a los vendedores de funeraria
dados de baja. El cliente (DESARROLLO URBANO DE TEPIC) necesita que solo se puedan elegir los
representantes vigentes. La causa es que `PROC_GET_VENDEDORES_FUN` filtra únicamente por
`ES_VENDEDOR_FUNERARIA = 1` y no mira `FECHA_BAJA_ACTIVIDAD`.

## What Changes

- `PROC_GET_VENDEDORES_FUN` pasa a devolver solo vendedores de funeraria vigentes:
  `ES_VENDEDOR_FUNERARIA = 1 AND (FECHA_BAJA_ACTIVIDAD IS NULL OR FECHA_BAJA_ACTIVIDAD >= CURRENT_DATE)`
  (mismo criterio que `PROC_GET_VENDEDORES_ACT`). Misma firma: sin parámetros nuevos ni cambios en las
  columnas de salida.
- Sin cambios en formularios: el filtro corrige a la vez todos los combos de vendedor del módulo que
  usan el SP (ver Impact).
- Los registros ya grabados con un representante hoy dado de baja lo siguen mostrando al abrirse en
  edición: las pantallas cargan el valor grabado con `selectItem(clave, texto)` desde sus propios
  webservices, no desde la lista del combo.

## Capabilities

### New Capabilities

- `llamada_dat_per/seleccion-representante-vigente`: qué representantes ofrece el combo
  Representante al registrar o editar un PreServicio y cómo se conserva el representante ya grabado.

### Modified Capabilities

(ninguna)

## Impact

- **Código / formulario afectado**: ningún formulario se modifica. El comportamiento cambia en
  `JK3-ADA/Forms/100384994-llamada_dat_per/` (combo `ddlVendedor` y preselección en `FORM_ONLOAD`) por
  el cambio del SP.
- **Tools MCP para cambio estructural**: ninguna (sin controles, columnas ni eventos nuevos).
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_GET_VENDEDORES_FUN` (solo cuerpo, misma firma).
  Script: `db-scripts/llamada_dat_per/pendientes/proc-get-vendedores-fun-vigentes.sql`; respaldo
  previo en `db-scripts/llamada_dat_per/rollback/proc-get-vendedores-fun-vigentes-rollback.sql`. Sin
  cambios de esquema.
- **Dependencias nuevas en `dependencias.json`**: ninguna (`Get_Vendedores_Fun` ya está linkeado y no
  cambia).
- **Consumidores de `PROC_GET_VENDEDORES_FUN`** (`JKMT_DONDE_SE_USA`, vía webservice
  `Get_Vendedores_Fun` y `DATASET` de controles). Tipo de cambio: solo lógica interna, misma firma ->
  **riesgo MEDIO** para todos:
  - `abm/llamada_dat_per` (riesgo MEDIO): `ddlVendedor` y preselección en `FORM_ONLOAD`. Edición carga
    el grabado con `selectItem` desde `Get_Call_Llamadas`.
  - `abm/funeraria_dat_per` (riesgo MEDIO): `ddlVendedor`, preselección en alta en `FORM_SCRIPTS`.
    Edición carga con `selectItem` desde `Get_Serv_Sep_Fecha` / `Get_Contrato_Traspaso`.
  - `abm/funeraria_datos_generales` (riesgo MEDIO): `ddlVendedor`, carga con `selectItem` desde
    `Get_Serv_Sep_Fecha`.
  - `abm/funeraria_art` (riesgo MEDIO): `txtVen`, carga con `selectItem` desde los datos del artículo.
  - `abm/llamada_art` (riesgo MEDIO): `txtVen`, carga con `selectItem(art.COD_VENDEDOR, art.VENDEDOR)`.
  - `abm/prospectos` (riesgo MEDIO): `CONTROL_FORM_100382884` (VENDEDOR). No se encontró JS que cargue
    el valor grabado: no verificado.
