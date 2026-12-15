**Ticket JKmate:** #75200 -- Ajuste informe form saldos a favor clientes

## Why

El change `rg-saldos-favor-vencimiento-solicitud` (archivado el 2026-11-05) agregó la columna
`VENCIMIENTO` al Excel y a la grilla de *Saldos a Favor Clientes* para todas las instalaciones. El
pedido es de Plenitud y el dato (tipo de vencimiento de la solicitud) solo tiene sentido ahí. La
columna tiene que verse únicamente en instalaciones con el precompilador `PRJ_PLENITUD`.

## What Changes

- `grillaSaldos` (`btnConsultar`) muestra la columna "Vencimiento" solo si `PRJ_PLENITUD` está activo;
  sin el precompilador, la columna queda oculta.
- El Excel de `btnExportar` incluye la columna `VENCIMIENTO` solo con `PRJ_PLENITUD`; sin el
  precompilador, se quita de los registros antes de generar el archivo, igual que `MOTIVO_USO`,
  `RECEPTOR`, etc.
- `PROC_SALDOS_FAVOR` y su webservice no cambian: siguen devolviendo `VENCIMIENTO` en todas las
  instalaciones (decisión del desarrollador: la condición vive solo en el JS).
- Con `PRJ_PLENITUD`, el comportamiento es el mismo que hoy.

## Capabilities

### New Capabilities
<!-- Ninguna. -->

### Modified Capabilities
- `saldos_favor_clientes/exportacion-saldos-favor-clientes`: la columna `VENCIMIENTO` en el Excel y
  la columna "Vencimiento" en `grillaSaldos` pasan a depender del precompilador `PRJ_PLENITUD`; sin
  él, Excel y grilla quedan como antes del change anterior.

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/111741628-saldos_favor_clientes/`:
  - `eventos/111741628-FORM_SCRIPTS.js`: función nueva que oculta la columna `VENCIMIENTO` de
    `grillaSaldos`.
  - `eventos/111741628-FORM_ONLOAD.js`: la invoca si no está `PRJ_PLENITUD`.
  - `eventos/111741628-1117411095-BTNEXPORTAR_CLICK.js`: suma `VENCIMIENTO` a las claves que se
    quitan del Excel si no está `PRJ_PLENITUD`.
  - `BTNCONSULTAR_CLICK` sin cambios.
- **Tools MCP para cambio estructural:** ninguna; solo se editan eventos existentes (`.js` en
  `eventos/`), seguido de `compilar_y_previsualizar`. La columna `CONTROL_GRID_1117411094_16` sigue
  definida con `OCULTA` 0.
- **Cambios de BD:** sin cambios de esquema ni de procedures. Sin scripts en `db-scripts/`.
- **Impacto en otros consumidores:** ninguno; no se modifica ningún SP, webservice, browser ni
  reporte.
- **Dependencias nuevas en `dependencias.json`:** ninguna.
