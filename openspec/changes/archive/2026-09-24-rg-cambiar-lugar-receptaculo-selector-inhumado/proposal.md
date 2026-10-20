**Tarea JKmate:** #6146 -- Cambio Receptaculo y Lugar de Inhumacion (111741458): selector de inhumado y cambio de receptaculo en el mismo lugar

## Why

En `abm/cambiar_lugar_receptaculo` (111741458) la cabecera y el receptáculo precargado se toman
siempre de la primera inhumación de la parcela, no de la elegida; no hay forma de elegir inhumado
cuando la búsqueda es por Propuesta/Contrato/Parcela; y no se puede cambiar el receptáculo sin
mover al fallecido, porque Fijar considera ocupados los lugares de la propia inhumación. Caso real:
parcela 80871 / legajo 25908, PENISI JUAN (Reducción → Cenizas en 3/5) tuvo que resolverse desde
Delphi. Además, Actualizar puede grabar sobre una inhumación el receptáculo de otra.

## What Changes

- Nuevo control `selInhumacion` ("Inhumado") de tipo SELECT AJAX en el bloque de cabecera,
  encima de `nroInhumacion`, con las inhumaciones activas (`EXHUMO = 0`) de la parcela buscada.
  DATASET: `SELECT COD_INHUMACION, NOMBRE_INHUMADO FROM PROC_GET_INHUMACIONES_X_PARCELA(@COD_PARCELA_ENTRADA, NULL)`
  (`CAMPO_CLAVE_DATASET` = `COD_INHUMACION`, `CAMPO_DESC_DATASET` = `NOMBRE_INHUMADO`); el tipo
  y el DATASET los carga manualmente el desarrollador.
  - Preseleccionado cuando la búsqueda trae `COD_INHUMACION` (búsqueda por Nombre Inhumado).
  - Autoseleccionado si la parcela tiene una sola inhumación activa.
- Al elegir inhumado se cargan cabecera (Número/Nombre), receptáculo, nivel/posición y el mapa,
  siempre de la inhumación elegida (se deja de usar `resultados[0]`).
- Fijar trata como libres los lugares que ya ocupa la inhumación seleccionada, permitiendo cambiar
  el receptáculo en el mismo lugar. Sigue rechazando lugares ocupados por otra inhumación.
- `PROC_SET_SEMI_LUGARES` y `PRV_SET_SEMI_LUGARES` reciben el nuevo parámetro
  `P_COD_INHUMACION` (**BREAKING** en la firma del SP/webservice; único consumidor es este
  formulario).
- Bugs menores: `crearLugarParcela` limpia `selNivel`/`selPos` antes de cargar; nivel/posición se
  asignan después de cargar las opciones (sin carrera); `LimpiarDatos_Callback` limpia también el
  selector y `COD_INHUMACION_HIDDEN`; `BTNSEL_CLICK` (evento huérfano: su control 111747527 ya no
  existe) queda comentado.

## Capabilities

### New Capabilities
- `cambiar_lugar_receptaculo/cambio-receptaculo-inhumacion`: selección del inhumado a modificar,
  carga de sus datos y fijación/actualización de receptáculo y lugar (incluido el mismo lugar).

### Modified Capabilities
_(ninguna — el formulario no tiene specs previas)_

## Impact

**Código/formulario afectado**
- `JK3-ADA/Forms/111741458-cambiar_lugar_receptaculo/` (`abm/cambiar_lugar_receptaculo`):
  - `eventos/111741458-FORM_SCRIPTS.js` (`BuscadorPropuestas_Callback`, `crearLugarParcela`,
    `LimpiarDatos_Callback`, funciones nuevas de carga de inhumado).
  - `eventos/111741458-111747517-BTNFIJAR_CLICK.js` (envía `P_COD_INHUMACION`).
  - `eventos/111741458-111747527-BTNSEL_CLICK.js` (se comenta, evento huérfano).
  - Evento nuevo `ONSELECTITEM` de `selInhumacion` (1117412293); el evento `change` creado para
    la versión de select plano (`111741458-1117412293-selInhumacion_CHANGE.js`) se comenta.
- Sin cambios: frame `abm/frame_buscadorpropuestas` (1002011525) y su browser
  `consComerPropuestaParcela`; `PROC_UPD_LUGAR_INHUMACION`, `PROC_GET_LUGARES_PARCELA`,
  `PROC_GET_LUGAR_INHUMACION_X_INH`, `PROC_GET_INHUMACIONES_X_PARCELA`.

**Tools MCP (estructura)**
- `crear_control` (`selInhumacion` en DIV `CONTROL_FORM_1117411646`, ya creado), `mover_control`
  para dejarlo antes de `nroInhumacion`; cambio de tipo a SELECT AJAX + DATASET/CAMPO_CLAVE/
  CAMPO_DESC hecho **manualmente por el desarrollador**; `crear_evento_control` (`ONSELECTITEM`
  de `selInhumacion`), `agregar_parametro_webservice` (`P_COD_INHUMACION` en
  `PROC_SET_SEMI_LUGARES`) + `modificar_webservice` (SSQL), `compilar_y_previsualizar`.

**Base de datos** (scripts en `db-scripts/cambiar_lugar_receptaculo/pendientes/`, se ejecutan solo
con confirmación)
- `PRV_SET_SEMI_LUGARES`: nuevo parámetro `P_COD_INHUMACION`; cuenta como libre un lugar con
  `DISPONIBLE_INHUMAR = 1` o con fila en `LUGAR_INHUMACION` para esa inhumación.
- `PROC_SET_SEMI_LUGARES`: nuevo parámetro `P_COD_INHUMACION`, lo pasa al privado.
- Sin cambios de esquema de tablas.

**Consumidores de los objetos modificados** (`JKMT_DONDE_SE_USA`)
- `abm/cambiar_lugar_receptaculo` / `BTNFIJAR_CLICK` (`btnFijar`) — riesgo **ALTO**: usa el
  webservice `PROC_SET_SEMI_LUGARES`, que agrega parámetro de entrada. Se actualiza en este mismo
  change (webservice + evento), así que el riesgo queda contenido.
- `PRV_SET_SEMI_LUGARES`: sin consumidores en código JK3; en `RDB$DEPENDENCIES` solo lo usa
  `PROC_SET_SEMI_LUGARES` (riesgo **ALTO** por nuevo parámetro, contenido en este change).

**Dependencias nuevas**: ninguna (todos los webservices usados ya están en `dependencias.json`).
