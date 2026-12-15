## Context

Ver proposal.md (Why). Estado actual del formulario `abm/saldos_favor_clientes` (111741628):

- `grillaSaldos` tiene la columna `VENCIMIENTO` (`CONTROL_GRID_1117411094_16`, `OCULTA` 0, después de
  `NRO_DOCUMENTO`), agregada por `rg-saldos-favor-vencimiento-solicitud`.
- `FORM_ONLOAD` llama `FuncionesGrillas.ocultarSeleccion("grillaSaldos")`, que oculta la columna 0
  (selección) con `DataTable().column(0).visible(false)`, y `activarBuscador`.
- `BTNCONSULTAR_CLICK` vuelca todas las claves del webservice con `FuncionesGrillas.llenarGrilla`, que
  solo hace `row.add(...).draw()` sobre el DataTable ya creado: no lo reconstruye.
- `BTNEXPORTAR_CLICK` quita `keysToRemove` (`MOTIVO_USO`, `RECEPTOR`, `EQUIPO_VENTA`, `EXPEDIENTE`,
  `TIPO_COMPROBANTE`) y llama `generateAsExcel` (`FORM_SCRIPTS`), que vuelca todas las claves.
- `existePrecompilador(x)` es `_PRECOMPILADORES.indexOf(x) != -1` (`api/apiJKMT.js`).
- **DESARROLLO y `plenitud-test` tienen `PRJ_PLENITUD` activo** (`PROC_EXISTE_PRECOMPILADOR`, 2026-11-06,
  `EXISTE = 1` en ambas). El caso sin precompilador no se puede ver en DESARROLLO sin simularlo.

## Goals / Non-Goals

**Goals:**
- Sin `PRJ_PLENITUD`, ni la grilla ni el Excel muestran `VENCIMIENTO`.

**Non-Goals:**
- Tocar `PROC_SALDOS_FAVOR`/webservice (sigue devolviendo `VENCIMIENTO` en todas las instalaciones).
- Cambiar la definición de la columna en la BD (`modificar_columna_grilla`).

## Decisions

### 1. Condición solo en el JS
Decisión del desarrollador. El SP no consulta `PROC_EXISTE_PRECOMPILADOR`: evita un script de BD y un
nuevo despliegue del procedure. Alternativa descartada: que el SP devuelva `NULL` sin el
precompilador; no alcanza solo, porque la columna seguiría saliendo vacía en grilla y Excel.

### 2. Ocultar la columna en el DataTable, buscándola por `data-campo`
Función nueva en `FORM_SCRIPTS` (convención JK3: funciones en SCRIPT, eventos solo llaman), por
ejemplo `ocultarColumnaVencimiento()`, que recorre las columnas del DataTable de `grillaSaldos` y pone
`visible(false)` en la que tiene `$(header).data("campo") == "VENCIMIENTO"`. `FORM_ONLOAD` la llama
después de `ocultarSeleccion`, solo si `!existePrecompilador("PRJ_PLENITUD")`.

- No por índice de `th`: `ocultarSeleccion` ya sacó la columna 0 del DOM y el índice de `th` deja de
  coincidir con el índice de columna de DataTables.
- Una vez en el onLoad alcanza: `llenarGrilla` no recrea la tabla.
- Alternativa descartada: `modificar_columna_grilla` con `OCULTA` 1 + mostrarla con PRJ_PLENITUD; el
  default de la estructura quedaría al revés del cliente que la usa y `ocultarColumnas` solo oculta, no
  muestra.

### 3. Excel: sumar `VENCIMIENTO` a `keysToRemove`
En `BTNEXPORTAR_CLICK`, si `!existePrecompilador("PRJ_PLENITUD")`, agregar `'VENCIMIENTO'` a
`keysToRemove` antes del `map`. Reusa el mecanismo existente; `generateAsExcel` sin cambios.

### 4. Verificación del caso sin precompilador
Playwright simula la ausencia con `addInitScript` sobre `_PRECOMPILADORES` (patrón `forzarPrecompiladores`
de `playwright/specs/funerariaDatosGenerales.spec.js`). El caso con `PRJ_PLENITUD` se prueba real en
DESARROLLO (tests existentes del spec).

## Risks / Trade-offs

- [El SP sigue calculando `VENCIMIENTO` (una subconsulta por fila) en instalaciones que no lo usan] →
  Costo bajo (129 filas en el rango más grande medido); aceptado por la decisión 1.
- [Si `grillaSaldos` se reconstruyera en otro flujo, la columna volvería a verse] → Hoy no hay tal
  flujo; Playwright cubre consultar después del onLoad.
- [El buscador de la grilla (`activarBuscador`) sigue buscando sobre la columna oculta] → Sin efecto
  visible relevante.
