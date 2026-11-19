**Tarea JKmate:** #6855 -- Consulta de Parcelas: analizar parcelas "no disponibles" sin propuesta y agregar columna de costo

# Proposal

## Why

En `consultaDeParcelas` (111161051) la grilla `GRILLA_PARCELAS` no muestra el estado de la parcela en TEPIC, muestra una columna técnica "Color Web" sin valor para el usuario y presenta las fechas en formato ISO (`2024-01-01T00:00:00`). Además, el costo de la parcela (change archivado `ap-ticket-75146-costo-parcela-consulta-parcelas`) se implementó en otro entorno de desarrollo antes del sistema de migraciones: el `LIST_CONSULTA_PARCELAS` con costo se reaplicó en DESARROLLO el 2026-11-18, pero en tepic-prod sigue sin `COSTO_PARCELA`/`FECHA_DESDE_COSTO`, y no hay migración que lo lleve.

## What Changes

- **Estado visible**: la columna "Estado" (`CONTROL_GRID_111161097_5`, `CAMPO` `ESTADOF`) solo se llena en la rama `PRJ_SANTA_ROSA` de `BTN_BUSCAR_CLICK`. Pasa a armarse en ambas ramas: el texto de `ESTADO` sobre el color `COLOR_WEB` del estado de la parcela.
- **Sin "Color Web"**: se elimina la columna `CONTROL_GRID_111161097_10` (`COLOR_WEB`). El dato sigue llegando del SP y se usa para pintar el estado.
- **Fechas en DD/MM/YYYY**: `FECHA_PEDIDO`, `FECHA_COLOCACION` y `FECHA_DESDE_COSTO` se formatean con `moment(...).format("DD/MM/YYYY")` antes de llenar la grilla, en ambas ramas. Una fecha vacía queda vacía.
- **Costo en prod vía migraciones**: se vuelve a aplicar en DESARROLLO, con la etiqueta de este change, el mismo `CREATE OR ALTER` de `LIST_CONSULTA_PARCELAS` (idempotente, sin cambio de lógica), para que la auditoría lo registre en este change y `jkmate-archive` lo suba a ClienteFlutterMigraciones.

## Capabilities

### New Capabilities
- `consultaDeParcelas/presentacion-grilla-parcelas`: cómo muestra `GRILLA_PARCELAS` el estado de la parcela, qué columnas técnicas no se muestran y el formato de las fechas.

### Modified Capabilities
- `consultaDeParcelas/costo-parcela`: "Costo desde" pasa de formato ISO a DD/MM/YYYY.

## Impact

- **Formulario**: `JK3-ADA/Forms/111161051-consultaDeParcelas/`
  - `eventos/111161051-111161095-BTN_BUSCAR_CLICK.js` (evento existente, edición del `.js`).
  - Evento nuevo `SCRIPTS` (cod 1030) del formulario con la función de preparación de resultados.
  - `GRILLA_PARCELAS`: se elimina la columna `CONTROL_GRID_111161097_10`.
- **Tools MCP**: `eliminar_columna_grilla`, `crear_evento_formulario` (`SCRIPTS`), `compilar_y_previsualizar`.
- **BD**: `db-scripts/consultaDeParcelas/pendientes/list-consulta-parcelas-costo.sql` (`CREATE OR ALTER PROCEDURE LIST_CONSULTA_PARCELAS`, mismo contenido que `aplicados/20261118-reaplicar-list-consulta-parcelas-costo.sql`). Sin cambios de esquema de tablas.
- **Consumidores de `LIST_CONSULTA_PARCELAS`** (`JKMT_DONDE_SE_USA`):
  - `abm/consultaDeParcelas` vía webservice `listarConsultaParcela` (riesgo BAJO: agrega campos de resultado; en DESARROLLO ya está aplicado).
  - Browser `List_consulta_parcelas` (`SELECT FIRST 100 *`) (riesgo BAJO: agrega campos de resultado).
  - `abm/actualizar_zonas_parc_masivo` aparece por coincidencia de texto con `LIST_CONSULTA_PARCELAS_MAS`, otro SP: no afectado.
- **Dependencias nuevas**: ninguna (`moment` es parte de la API de la plataforma).
- **Fuera de alcance**: la corrección de datos de las parcelas "no disponibles" sin propuesta (la hace el desarrollador) y el criterio del filtro `tipo_estado`, que sigue siendo el estado de la parcela.
