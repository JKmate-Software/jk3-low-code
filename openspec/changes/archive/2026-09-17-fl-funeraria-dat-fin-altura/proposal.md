**Tarea JKmate:** #6025 -- Agregar campo Altura en Condiciones fisicas y sociales - funeraria_dat_fin

## Why

La tabla `EXTINTOS` ya tiene la columna `ALTURA_CM` (INTEGER), pero ningún procedure la expone
todavía, así que el formulario `abm/funeraria_dat_fin` no puede mostrarla ni grabarla. El dato hoy
solo se puede cargar por fuera del formulario (no vía UI), lo que impide que el usuario registre la
altura del extinto junto con el resto de los datos físicos en la ficha.

## What Changes

- Agregar el control **Altura** al formulario `abm/funeraria_dat_fin`, en la sección "Condiciones
  físicas y sociales", al lado del control **Peso** (`txtPes`).
- Modificar `PROC_GET_DETALLE_EXT` para que devuelva `ALTURA_CM`.
- Modificar `PROC_AM_EXTINTOS_FICHA` para que reciba `ALTURA_CM` como parámetro de entrada y lo
  persista tanto en el `INSERT` (alta) como en el `UPDATE` (modificación).
- Actualizar el evento de carga (`cargarDatosFin()`) para pintar el valor recibido en el nuevo
  control, y el flujo de guardado para enviarlo como parámetro al webservice `Insertar_Ext_Ficha`.

## Capabilities

### New Capabilities

- `funeraria_dat_fin/altura-extinto`: registrar y consultar la altura (cm) de un extinto en la
  ficha de datos finales, junto con Peso y Complexión.

### Modified Capabilities

_(ninguna — no existe todavía spec para `funeraria_dat_fin`, es una capability nueva sobre un
formulario existente)_

## Impact

- **Formulario:** `JK3-ADA/Forms/100384966-funeraria_dat_fin/` (`abm/funeraria_dat_fin`,
  `COD_PROCESO_SISTEMA` 100384966). Nuevo control en el panel "Condiciones físicas y sociales"
  (`CONTROL_FORM_1123459`), entre `txtPes` (Peso, ORDEN 3) y `ddlCom` (Complexión, ORDEN 4).
- **Eventos:** `eventos/100384966-FORM_SCRIPTS.js` — función `cargarDatosFin()` (pinta el valor
  recibido, ~línea 111) y el bloque que arma `parametros` antes de invocar `Insertar_Ext_Ficha`
  (~líneas 388-392 y ~478).
- **Tools MCP para el cambio estructural:** `crear_control` (nuevo control Altura),
  `compilar_y_previsualizar` (regenerar `form.json`/`form.html`), y para el webservice
  `Insertar_Ext_Ficha`: `modificar_webservice` (agregar `@ALTURA_CM` al SSQL que invoca
  `PROC_AM_EXTINTOS_FICHA`) + `agregar_parametro_webservice` (registrar el parámetro nuevo —
  el registro de parámetros de un webservice es independiente de la firma del SP, no se actualiza
  solo con el `ALTER PROCEDURE`).
- **Cambios de BD:** `ALTER PROCEDURE` sobre dos objetos ya existentes (ninguna tabla/columna
  nueva, `EXTINTOS.ALTURA_CM` ya existe):
  - `PROC_GET_DETALLE_EXT` — agrega `ALTURA_CM` a `RETURNS`, al `SELECT` y al `INTO` (webservice
    `Get_Dat_Fin`, `COD_METODO_WEBSERVICE` 1003837).
  - `PROC_AM_EXTINTOS_FICHA` — agrega `ALTURA_CM` como parámetro de entrada y lo persiste en
    `INSERT` y `UPDATE` (webservice `Insertar_Ext_Ficha`, `COD_METODO_WEBSERVICE` 1003836).
  - Verificado: `EXTINTOS.TALLA` es un campo preexistente distinto de `ALTURA_CM` (ambos columns
    conviven en la tabla) — no hay solapamiento de significado entre "Talla" y "Altura".

- **Consumidores existentes detectados (`JKMT_DONDE_SE_USA`)** — el cambio en ambos procedures es
  puramente aditivo (agrega un campo de resultado / un parámetro nuevo opcional), así que todos
  quedan en **riesgo BAJO**, pero se listan para que no pasen desapercibidos:
  - `PROC_GET_DETALLE_EXT` (vía `select *`, así que el campo nuevo les llega automáticamente):
    - `abm/funeraria_dat_fin` (riesgo BAJO): consumo directo de este change, vía `Get_Dat_Fin`.
    - `abm/funeraria_parcelas` (riesgo BAJO): usa `Get_Dat_Fin` en `FORM_SCRIPTS` — fuera del
      alcance de este change (no se le agrega el control Altura), pero recibirá `ALTURA_CM` sin
      romper nada existente.
    - `abm/pedido_placas` (riesgo BAJO): usa `Get_Dat_Fin` en `FORM_ONLOADRECORD` — mismo caso,
      fuera de alcance, sin impacto negativo esperado.
    - `abm/funeraria_reg_civ` (riesgo BAJO): usa `Get_Detalle_Ext` (mismo procedure,
      `COD_METODO_WEBSERVICE` 1003859) en `FORM_SCRIPTS` — fuera de alcance, sin impacto negativo
      esperado.
  - `PROC_AM_EXTINTOS_FICHA`: único consumidor detectado es `abm/funeraria_dat_fin` (vía
    `Insertar_Ext_Ficha`, `FORM_SCRIPTS`) — es el propio formulario de este change.
- **Dependencias nuevas a declarar en `dependencias.json`:** ninguna — `Get_Dat_Fin` e
  `Insertar_Ext_Ficha` ya están declarados en
  `JK3-ADA/Forms/100384966-funeraria_dat_fin/dependencias/dependencias.json`.
- **Checkout previo requerido:** confirmar que `Get_Dat_Fin` e `Insertar_Ext_Ficha` estén tomados
  (checkout) en la instancia de trabajo antes de modificarlos vía `modificar_webservice`/tools de
  procedure — si no lo están, tomarlos primero.
