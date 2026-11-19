**Tarea JKmate:** #6437 -- Orden Médica - Cabecera: diagnóstico desde la API (innovamedDiagnostico), indicaciones, observaciones y confidencial

## Why

Este change completa la cabecera del ABM Orden Médica (`1000010195-ordenmedica`) rearmado sobre el
modelo del Recetario (`1000010155-recetario`). La base y `setInsertaOrdenMed` ya aceptan
`DIAGNOSTICO`, `COD_DIAGNOSTICO`, `INDICACIONES` y `CONFIDENCIAL`, pero la pantalla todavía no los
pide. Además, `insertarOrdenMedica()` envía `OBSERVACIONES: obs`, una variable que en ese momento no
existe: solo se asigna en `setInsertarDetalleOrdenMedica()`. Por eso lo que se escribe en el
textarea `OBSERVACIONES` no se graba, y lo más probable es que la generación falle con
`ReferenceError`.

## What Changes

- **Diagnóstico**:
  - Nuevo INPUT SEARCH `search_diag` ("Diagnóstico", `col-md-4`) en la cabecera
    (`CONTROL_FORM_11208982`), después de `search_os`.
  - Evento `ClickBuscar`, copiado del Recetario: pasa el texto a `dxQueryField`, ejecuta
    `runDxLookup()` y abre el modal (`dxModalController.show()`).
  - Evento `ClickLimpiar`: borra el texto y el diagnóstico elegido. En el Recetario este evento apunta
    por error a la misma función de buscar.
  - Nuevo HTMLBOX en la raíz con el modal de diagnósticos (`dxLookupModal`), copia del `TEXTO` de
    `CONTROL_FORM_11258121` del Recetario: llama a `innovamedDiagnostico` y, al elegir, a
    `btn_seleccionarDiagnostico`.
  - `btn_seleccionarDiagnostico(obj)` y las variables globales `_COD_DIAGNOSTICO`/`_DIAGNOSTICO` en
    `FORM_SCRIPTS.js`. Ejecuta `PROC_SET_INNOVAME_TO_DIAG`, que sincroniza en `CODIGOS_CIES_10` y
    devuelve `COD_DIAGNOSTICO`. El texto queda en `_DIAGNOSTICO` (recortado a 200) para grabarlo en
    `ORDENES_MEDICAS.DIAGNOSTICO` y para que la tarea del detalle lo use como valor inicial de cada
    renglón.
- **Indicaciones**: nuevo TEXTAREA `INDICACIONES` (`col-md-12`, hasta 200 caracteres) antes de
  `divObservaciones`.
- **Observaciones**: el textarea `OBSERVACIONES` (10001662) queda como está.
  `insertarOrdenMedica()` pasa a enviar `$("#OBSERVACIONES").val()` en lugar de `obs`.
- **Confidencial**: nuevo INPUT CHECK `CONFIDENCIAL` (`col-md-4`), destildado por defecto, después de
  `divObservaciones`. Siempre se envía 1 o 0.
- **Generar** (`insertarOrdenMedica()`): si falta diagnóstico, indicaciones u observaciones, avisa con
  `BSAlert` y no genera la orden. Si están todos, envía `DIAGNOSTICO`, `COD_DIAGNOSTICO`,
  `INDICACIONES`, `OBSERVACIONES` y `CONFIDENCIAL`.
- **Reabrir** (`getOrdenMedica()`): muestra todos esos datos. `getOrdenMedica` ya los devuelve.
- **Dependencia**: se linkea `PROC_SET_INNOVAME_TO_DIAG`, con confirmación.

## Capabilities

### New Capabilities
- `ordenmedica/cabecera-diagnostico-indicaciones`: cómo la cabecera del ABM Orden Médica elige el
  diagnóstico en `innovamedDiagnostico` y carga indicaciones, observaciones y confidencial, los exige
  al generar la orden y los muestra al reabrirla.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`:
  - Controles `search_diag`, `INDICACIONES`, `CONFIDENCIAL` y el HTMLBOX del modal.
  - Eventos `ClickBuscar`/`ClickLimpiar` de `search_diag`.
  - `eventos/1000010195-FORM_SCRIPTS.js`: `btn_seleccionarDiagnostico`, variables,
    `insertarOrdenMedica()` y `getOrdenMedica()`.
- **Tools MCP para cambio estructural**:
  - `crear_control` (x4) y `modificar_control` (para `ORDEN`).
  - `crear_evento_control` (x2).
  - `linkear_webservice_formulario` y `compilar_y_previsualizar`.
- **Cambios de BD**: ninguno. `PROC_GET_ORDEN_MEDICA` ya devuelve `DIAGNOSTICO`, `COD_DIAGNOSTICO`,
  `INDICACIONES`, `OBSERVACIONES` y `CONFIDENCIAL`. `setInsertaOrdenMed` ya tiene esos parámetros
  registrados (change `gr-ordenmedica-ws-nuevos-campos`). `PROC_SET_INNOVAME_TO_DIAG` no se toca.
- **Dependencias nuevas en `dependencias.json`**: `PROC_SET_INNOVAME_TO_DIAG` (webservice 111741832).
- **Consumidores**: no se modifica ningún SP, webservice, browser ni reporte existente. No aplica
  `JKMT_DONDE_SE_USA`.
