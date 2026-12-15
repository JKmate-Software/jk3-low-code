**Tarea JKmate:** #6440 -- Orden Médica - Detalle: diagnóstico por renglón (hereda el de cabecera), cantidad, observaciones y grilla

## Why

Este change cierra el detalle del ABM Orden Médica (`1000010195-ordenmedica`). Hoy el renglón se
graba con texto libre (`PRACTICA`, `DIAGNOSTICO`, `COD_CODIGO_CIE`) desde
`setInsertarDetalleOrdenMedica()`, que además usa variables implícitas. La base, `setInsertaDetOrMed`
y `getDetOrdenesMed` ya aceptan y devuelven `COD_PRACTICA`, `COD_DIAGNOSTICO` y `CANTIDAD`, y la
práctica ya se elige con `innovamedPracticas`. Falta el diagnóstico por renglón, la cantidad, grabar
todo eso y mostrarlo en la grilla.

## What Changes

- **Diagnóstico por renglón**:
  - Nuevo INPUT SEARCH `search_diag_det` ("Diagnóstico", `col-md-8`) en `CONTROL_FORM_11208987`.
  - Reutiliza el modal de diagnósticos de la cabecera (`dxLookupModal`). Una variable `dxDestino`
    (`"cabecera"`/`"detalle"`) le indica a `btn_seleccionarDiagnostico` dónde dejar el resultado: en
    el renglón se usa `_COD_DIAGNOSTICO_DET`/`_DIAGNOSTICO_DET`, sin tocar la cabecera.
  - El `ClickBuscar` de cabecera existente (`SEARCH_DIAG_CLICKBUSCAR`) pasa a fijar
    `dxDestino = "cabecera"`.
  - Valor inicial: el diagnóstico de cabecera, al habilitarse el detalle y después de cada Agregar
    (`restaurarDiagnosticoRenglon()`).
- **Cantidad**: nuevo INPUT INT `CANTIDAD` (`col-md-4`, sin clase numérica, según la excepción de
  CTRL-03), que arranca en 1. Es obligatorio y debe ser un entero mayor a 0.
- **Observaciones**: `DETALLES` (10001692) se mantiene y su título pasa a "Observaciones".
- **Controles viejos**: `PRACTICA` (10001690), `DIAGNOSTICO` (10001691) y `COD_CODIGO_CIE`
  (10001711) se desactivan con `ACTIVO = 0`, sin borrarlos. Las referencias JS a esos controles se
  comentan con fecha.
- **Distribución del renglón** (mockup): `search_practica` con `col-md-12`; `search_diag_det` y
  `CANTIDAD` en una fila (`col-md-8` + `col-md-4`); `DETALLES` con `col-md-12`; después `BAGREGAR`.
- **Agregar renglón**: `setInsertarDetalleOrdenMedica()` se reescribe con variables declaradas.
  - Valida práctica (`_COD_PRACTICA`), diagnóstico (`_COD_DIAGNOSTICO_DET`) y cantidad, y avisa con
    `BSAlert`.
  - Envía `COD_ORDEN_MEDICA`, `COD_PRACTICA`, `PRACTICA`, `COD_DIAGNOSTICO`, `DIAGNOSTICO`,
    `CANTIDAD` y `OBSERVACIONES`. `COD_ARTICULO` y `COD_CODIGO_CIE` no se envían (quedan NULL).
  - Si `RESULTADO` no es 1, o si falla el webservice, avisa.
  - Si sale bien, `limpiarCampos()` limpia la práctica, deja la cantidad en 1, vacía las
    observaciones y restaura el diagnóstico de cabecera.
- **Grilla `GRILLADETALLES`**:
  - la columna 2 pasa a `CAMPO` `PRACTICA` y título "Práctica";
  - se agregan las columnas Cantidad (`CANTIDAD`, tipo 24) y Observaciones (`OBSERVACIONES`) antes
    de las operaciones;
  - "Codigo" (`COD_ORDEN_MEDICA`) ya está oculta (`OCULTA = 1`) y se deja así;
  - el borrado no cambia.

## Capabilities

### New Capabilities
- `ordenmedica/detalle-renglon`: qué datos lleva cada renglón del detalle del ABM Orden Médica
  (práctica, diagnóstico heredado de la cabecera, cantidad y observaciones), cómo se validan y se
  graban, y cómo se ven en la grilla.

### Modified Capabilities
(ninguna. El comportamiento de `ordenmedica/cabecera-diagnostico-indicaciones` no cambia: el modal
sigue llenando la cabecera cuando se lo abre desde `search_diag`)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`:
  - controles `search_diag_det` y `CANTIDAD`;
  - `ACTIVO`, `TITULO`, `RESPONSIVE` y `ORDEN` de los controles del renglón;
  - columnas de `GRILLADETALLES`;
  - eventos nuevos de `search_diag_det`, y en el existente `SEARCH_DIAG_CLICKBUSCAR`, una línea;
  - `eventos/1000010195-FORM_SCRIPTS.js`: `setInsertarDetalleOrdenMedica`, `limpiarCampos`,
    `btn_seleccionarDiagnostico`, `btn_seleccionarPractica`, `verificarOrden` y las
    inicializaciones.
- **Tools MCP para cambio estructural**:
  - `crear_control` (x2) y `modificar_control`;
  - `modificar_columna_grilla` y `agregar_columna_grilla` (x2);
  - `crear_evento_control` (x2) y `compilar_y_previsualizar`.

  Los eventos existentes se editan en su `.js`.
- **Cambios de BD**: ninguno. Los parámetros y salidas ya existen (change
  `gr-ordenmedica-ws-nuevos-campos`).
- **Dependencias nuevas en `dependencias.json`**: ninguna. `PROC_SET_INNOVAME_TO_DIAG` ya está
  linkeado.
- **Consumidores**: no se modifica ningún SP, webservice, browser ni reporte. No aplica
  `JKMT_DONDE_SE_USA`.
