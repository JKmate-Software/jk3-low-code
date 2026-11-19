## Context

Ver proposal.md - Why. Estado actual (2026-10-23):

- **`CONTROL_FORM_11208987`**, por `ORDEN`:
  1. `search_practica` (170811243, `col-md-4`)
  2. `PRACTICA` (oculto por JS)
  3. `DIAGNOSTICO` (texto)
  4. `COD_CODIGO_CIE` (SELECT AJAX)
  5. `DETALLES` (textarea "Detalles", `col-md-12`)
  6. HTMLBOX `CONTROL_FORM_10001713`

  `BAGREGAR` está en `CONTROL_FORM_10001663`.
- **`GRILLADETALLES`** (SELGRID), columnas por número:
  1. `COD_ORDEN_MEDICA` "Codigo" (`OCULTA = 1`)
  2. `EXAMEN` "Examen"
  3. `DIAGNOSTICO` "Diagnóstico"
  4. `OPERACIONES` (`POSICION` 10)

  `getDetOrdenesMed` ya devuelve `PRACTICA`, `COD_PRACTICA`, `COD_DIAGNOSTICO`, `CANTIDAD` y
  `OBSERVACIONES`.
- **`FORM_SCRIPTS.js`**:
  - `setInsertarDetalleOrdenMedica()` usa variables implícitas y lee `PRACTICA`, `DIAGNOSTICO`,
    `DETALLES` y `COD_CODIGO_CIE`. No avisa si el webservice falla.
  - `limpiarCampos()` llama a `limpiarPracticaElegida()` y limpia los controles viejos, incluido
    `JKSelectInstances["COD_CODIGO_CIE"].clean()`.
  - `btn_seleccionarDiagnostico(obj)` escribe en `search_diag`/`_DIAGNOSTICO`/`_COD_DIAGNOSTICO`.
  - `btn_seleccionarPractica` también carga `#PRACTICA`.
  - `verificarOrden()`, con orden existente, llama a `getOrdenMedica()`, que deja `_DIAGNOSTICO` y
    `_COD_DIAGNOSTICO`, y después a `bloquearCabecera(true)`.
- **Modal de diagnósticos** (HTMLBOX 170811242): declara en el ámbito global `dxQueryField`,
  `runDxLookup` y `dxModalController`, y al elegir llama a `btn_seleccionarDiagnostico`. El evento
  `SEARCH_DIAG_CLICKBUSCAR` de la cabecera ya los usa desde fuera del HTMLBOX.

## Goals / Non-Goals

**Goals:**
- Un único modal de diagnósticos para cabecera y renglón.
- Alta del renglón con variables declaradas, validaciones y errores visibles
  (`jk3-javascript-conventions`).

**Non-Goals:**
- Editar un renglón ya grabado.
- Usar `CODIGOS_CIES_10`/`COD_CODIGO_CIE`.
- Tocar el contenido del modal de diagnósticos.

## Decisions

- **Destino del modal con `dxDestino`.** Es una variable global en `FORM_SCRIPTS.js`, con valor
  inicial `"cabecera"`. Cada `ClickBuscar` la fija antes de abrir el modal. `btn_seleccionarDiagnostico`
  guarda el destino en una variable local antes de llamar a `PROC_SET_INNOVAME_TO_DIAG`, para que el
  callback asíncrono escriba en las variables correctas, y la vuelve a `"cabecera"` al terminar.
  Alternativa descartada: un segundo modal, porque duplicaría el HTMLBOX.
- **Valor inicial con `restaurarDiagnosticoRenglon()`**, que copia `_DIAGNOSTICO`/`_COD_DIAGNOSTICO`
  al renglón. Se llama en `verificarOrden()` (orden existente) después de `getOrdenMedica()`, y desde
  `limpiarCampos()`.
- **Controles viejos con `ACTIVO = 0`** (`modificar_control`), no ocultos por JS. Ya no los usa
  ningún código. `ACTIVO = 0` los saca del HTML sin borrarlos de la base, lo que cumple "desactivar,
  sin borrar". `PRACTICA` deja de hacer falta, porque el alta pasa a usar `_PRACTICA`. Las líneas JS
  que los referencian (el `hide` de `PRACTICA`, el `.val` en `btn_seleccionarPractica` y en
  `limpiarPracticaElegida`, y `limpiarCampos`) se comentan con fecha.
- **`setInsertarDetalleOrdenMedica()` se reescribe** (el cuerpo viejo queda comentado con fecha).
  - Valida, en este orden, práctica, diagnóstico y cantidad. La cantidad se valida con
    `/^\d+$/` y `> 0`.
  - Llama a `WebserviceJKMT.Ejecutar('setInsertaDetOrMed', params, ok, error)`. En el ok revisa
    `resultados[0].RESULTADO == 1`; si no, avisa con `BSAlert`. El callback de error también avisa.
- **`CANTIDAD` como INPUT INT (24) sin clase numérica**: es la excepción de CTRL-03 para cantidades
  enteras, que prevalece sobre GRID-02. Se usa el mismo criterio para la columna Cantidad de la
  grilla. El valor inicial 1 se pone por JS al cargar y en `limpiarCampos()`.
- **Grilla**: `modificar_columna_grilla` de la columna 2 (`CAMPO` `PRACTICA`, `TITULO` "Práctica").
  `agregar_columna_grilla` dos veces y `modificar_columna_grilla` de las columnas 5 y 6:
  - Cantidad: `CAMPO` `CANTIDAD`, `COD_TIPO_CONTROL` 24, `POSICION` 4;
  - Observaciones: `CAMPO` `OBSERVACIONES`, `POSICION` 5.

  Así quedan antes de `OPERACIONES` (`POSICION` 10). Las columnas nuevas no son editables, ni
  clave, ni se graban.
- **Distribución del renglón** (`modificar_control`):
  - `search_practica`: `col-md-12`, `ORDEN` 1;
  - `search_diag_det`: `col-md-8`, `ORDEN` 2;
  - `CANTIDAD`: `col-md-4`, `ORDEN` 3;
  - `DETALLES`: título "Observaciones", `ORDEN` 4;
  - el HTMLBOX `CONTROL_FORM_10001713` al final.

## Risks / Trade-offs

- [`btn_seleccionarDiagnostico` es asíncrono: si se agrega el renglón antes de que responda,
  `_COD_DIAGNOSTICO_DET` puede quedar con el valor anterior] → Al elegir, el código anterior del
  destino se pone en `null` antes de llamar al SP, así la validación avisa en lugar de grabar un
  código viejo.
- [`OBSERVACIONES` de `getDetOrdenesMed` es BLOB de texto] → `FuncionesGrillas.llenarGrilla` recibe
  el texto, como hoy con las demás columnas. Se verifica a mano.
- [Órdenes viejas con renglones sin `COD_PRACTICA`] → La grilla los muestra igual (`PRACTICA` =
  alias de `EXAMEN`). Hoy no hay datos.

## Migration Plan

1. Controles nuevos, desactivación de los viejos, distribución y columnas de la grilla. Eventos
   nuevos y la línea en `SEARCH_DIAG_CLICKBUSCAR`.
2. `FORM_SCRIPTS.js`, con relectura en frío.
3. `compilar_y_previsualizar` y verificación.
4. Prueba manual.

Rollback: `ACTIVO = 1` en los controles viejos, `eliminar_control` de los nuevos, revertir las
columnas y volver los `.js` a sus copias.
