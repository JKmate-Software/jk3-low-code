**Tarea JKmate:** #6436 -- Orden Médica - Cabecera: obra social y plan desde la API (innovamedOS) igual que en Recetario

## Why

El ABM Orden Médica (`1000010195-ordenmedica`) se rearma sobre el modelo del Recetario
(`1000010155-recetario`). La base y `setInsertaOrdenMed` ya aceptan `COD_OBRA_SOCIAL` y
`COD_PLAN_OBRA_SOCIAL`, pero la cabecera todavía no permite buscar la obra social en la función
externa `innovamedOS` ni grabarla.

## What Changes

- **Campo de búsqueda:** nuevo INPUT SEARCH `search_os` ("Obra social", tipo 34, `col-md-4`) en la
  cabecera (`CONTROL_FORM_11208982`), después de `NRO_AFILIADO`. Tiene dos eventos:
  - `ClickBuscar`: pasa el texto al filtro del modal (`rsGridFilterField`), ejecuta `runRsFetch()`
    y abre el modal (`rsModalApi.show()`).
  - `ClickLimpiar`: borra el texto y además los códigos `_COD_OBRASOCIAL`/`_COD_PLANOBRASOCIAL`.
    Esto es una diferencia con el Recetario, que solo borra el texto; ver design.md.
- **Modal:** nuevo HTMLBOX en la raíz del formulario con el modal "Buscar obra social"
  (`rsLookupModal`). Es copia exacta del `TEXTO` del control `CONTROL_FORM_11258120` del Recetario:
  llama a `WebserviceJKMT.FuncionExterna('innovamedOS', ...)` y, al elegir, a `btn_seleccionaOs`.
- **`FORM_SCRIPTS.js`:** se copian del Recetario `btn_seleccionaOs(obj)` y las variables
  `_COD_OBRASOCIAL`/`_COD_PLANOBRASOCIAL`.
  - `btn_seleccionaOs` pone el nombre en `search_os` y ejecuta `PROC_SET_INNOVAME_TO_OS`, que
    sincroniza la OS y el plan en `ENTIDADES`/`OBRAS_SOCIALES`/`PLANES_OBRAS_SOCIALES` y devuelve
    los códigos.
  - `insertarOrdenMedica()` no genera la orden si no hay OS elegida (avisa con `BSAlert`). Si hay
    OS, envía `COD_OBRA_SOCIAL`, y `COD_PLAN_OBRA_SOCIAL` solo si tiene valor.
  - `getOrdenMedica()` muestra el nombre de la OS en `search_os` y restaura los dos códigos.
- **Lectura de cabecera:** `PROC_GET_ORDEN_MEDICA` agrega la salida `OBRA_SOCIAL`
  (`ENTIDADES.NOMBRE`), para mostrar el nombre al reabrir.
- **Dependencias:** se linkea el webservice `PROC_SET_INNOVAME_TO_OS` en las dependencias del
  formulario, con confirmación.

## Capabilities

### New Capabilities
- `ordenmedica/cabecera-obra-social`: cómo la cabecera del ABM Orden Médica busca y elige la obra
  social y su plan en `innovamedOS`, los exige al generar la orden y los muestra al reabrirla.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`:
  - Control `search_os` y el HTMLBOX del modal.
  - Eventos `ClickBuscar`/`ClickLimpiar` de `search_os`.
  - `eventos/1000010195-FORM_SCRIPTS.js`: `btn_seleccionaOs`, variables, `insertarOrdenMedica()` y
    `getOrdenMedica()`.
- **Tools MCP para cambio estructural**:
  - `crear_control` (x2) y `mover_control`.
  - `crear_evento_control` (x2: `ClickBuscar`, `ClickLimpiar`).
  - `linkear_webservice_formulario` y `compilar_y_previsualizar`.

  `FORM_SCRIPTS.js` es un evento existente y se edita el `.js`.
- **Cambios de BD**: `CREATE OR ALTER` de `PROC_GET_ORDEN_MEDICA` (salida `OBRA_SOCIAL` al final).
  Script en `db-scripts/ordenmedica/pendientes/proc-get-orden-medica-obra-social.sql`, respaldo
  previo en `rollback/`. Sin cambios de esquema de tablas. `PROC_SET_INNOVAME_TO_OS` no se toca.
- **Dependencias nuevas en `dependencias.json`**: `PROC_SET_INNOVAME_TO_OS` (webservice 111741833).
  La función externa `innovamedOS` la llama el modal y no se declara como webservice.
- **Consumidores** (`JKMT_DONDE_SE_USA`, 2026-10-23):
  - `PROC_GET_ORDEN_MEDICA` → `getOrdenMedica` (`select *`) → `abm/ordenmedica`. Riesgo BAJO: solo
    se agrega un campo de resultado. No tiene otros consumidores.
