**Tarea JKmate:** #6505 -- Agregar costo vigente de la parcela en la consulta de parcelas (DUTEPIC)
**Ticket JKmate:** #75146 -- Agregar costo de parcelas en el formulario consulta de parcelas

# Proposal

## Why

Desarrollo Urbano de Tepic (DUTEPIC) necesita ver el costo de cada parcela desde la consulta de
parcelas (`abm/consultaDeParcelas`). Hoy ese dato solo se ve en el formulario `costos_parcelas`, lo
que obliga a cambiar de formulario y repetir la búsqueda para saber cuánto cuesta una parcela.

## What Changes

- La grilla `GRILLA_PARCELAS` de `consultaDeParcelas` suma dos columnas al final:
  - **Costo parcela**: el costo variable vigente de la parcela (`COSTOS_PARCELAS.COSTO` de la fila
    con mayor `FECHA_DESDE`), el mismo valor que `costos_parcelas` muestra como "Costo parcela" en la
    solapa "Costos variables" (criterio de `PROC_GET_COSTOS_PARCELAS`).
  - **Costo desde**: la `FECHA_DESDE` de ese costo.
- Parcela sin costo cargado: ambas columnas vacías.
- `LIST_CONSULTA_PARCELAS` agrega dos campos de salida al final (`COSTO_PARCELA`,
  `FECHA_DESDE_COSTO`). No cambian parámetros ni campos existentes.
- Fuera de alcance: los costos fijos (`PARCELA.COSTO_FIJO_1..6`, solapa "Costos fijos"); la rama
  `PRJ_SANTA_ROSA` del buscador (webservice `listarConsultaParcelaAse`), donde las columnas nuevas
  quedan vacías; la búsqueda por inhumado (`CONTROL_FORM_112332120`), que llama al webservice
  `LIST_CONSULTA_PARCELAS_INHUM`, inexistente en DESARROLLO.

## Capabilities

### New Capabilities
- `consultaDeParcelas/costo-parcela`: la consulta de parcelas muestra el costo variable vigente de
  cada parcela y la fecha desde la que rige.

### Modified Capabilities
_(ninguna)_

## Impact

- **Formulario**: `JK3-ADA/Forms/111161051-consultaDeParcelas/` — grilla `GRILLA_PARCELAS`. Sin
  cambios de JS: `BTN_BUSCAR_CLICK` ya llena la grilla con `FuncionesGrillas.llenarGrilla` desde
  `listarConsultaParcela`, que hace `SELECT *`.
- **Tools MCP**: `agregar_columna_grilla` (x2) y `compilar_y_previsualizar`.
- **BD**: `CREATE OR ALTER PROCEDURE LIST_CONSULTA_PARCELAS` (agrega 2 campos de salida, misma
  firma de entrada). Script en `db-scripts/consultaDeParcelas/pendientes/`, rollback previo en
  `db-scripts/consultaDeParcelas/rollback/`. Sin cambios de esquema de tablas: usa el índice único
  `UK_COSTOS_PARCELAS (COD_PARCELA, FECHA_DESDE)`.
- **Dependencias**: ninguna nueva en `dependencias/dependencias.json` (`listarConsultaParcela` ya
  está declarado).
- **Consumidores de `LIST_CONSULTA_PARCELAS`** (`JKMT_DONDE_SE_USA`; cambio = agregar campo de
  resultado):
  - `abm/consultaDeParcelas` (riesgo BAJO): webservice `listarConsultaParcela` en `BTN_BUSCAR` — es
    el destino del cambio.
  - `abm/asignacion_estados_parcelas` (riesgo BAJO): webservice `LIST_CONSULTA_PARCELAS` en
    `BTN_BUSCAR`; recibe dos campos más que no muestra.
  - Browser `List_consulta_parcelas` (riesgo BAJO): `SELECT FIRST 100 *`; las columnas de salida
    del browser están declaradas, los campos nuevos se ignoran.
  - Falsos positivos de la búsqueda por texto (otro SP): `Get_Lista_Cons_Parce` y
    `Get_Lista_Cons_Parce_TODOS` en `abm/actualizar_zonas_parc_masivo` (usan
    `LIST_CONSULTA_PARCELAS_MAS`), y `CONTROL_FORM_112332120` de `consultaDeParcelas` (usa
    `LIST_CONSULTA_PARCELAS_INHUM`).
- **Rendimiento**: una lectura indexada extra por parcela (Tepic: ~29.800 parcelas, ~36.000 filas
  en `COSTOS_PARCELAS`).
