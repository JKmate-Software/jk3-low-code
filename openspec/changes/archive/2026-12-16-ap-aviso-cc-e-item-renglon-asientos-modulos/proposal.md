**Ticket JKmate:** #73822 -- Reporte para DIOT Infor de Comproba Y Traslado IVA

# Proposal

## Why

Al probar el change `ap-ticket-73822-centro-costo-al-cambiar-cuenta` en Asientos Módulos aparecieron dos
defectos previos:

- **El aviso de centros de costo no sirve.** Con `PRJ_PLENITUD`, al guardar un asiento se muestra un `alert`
  nativo con "Las siguientes cuentas no tienen CC: ...". Ese aviso no bloquea el guardado. Además se calcula
  sobre lo grabado antes del update, así que no refleja lo que se está guardando: puede nombrar una cuenta que
  ya se cambió y no ver un renglón recién agregado.
- **El número de ítem se arma concatenando texto.** Agregar renglones a un asiento con ítems 1-3 genera los
  ítems `31`, `311`, `3111`... El número crece hasta desbordar el INTEGER de `DET_ASIENTOS_MODULOS.ITEM` (el
  guardado falla) y, como toma la última fila y no el máximo, puede repetir un ítem existente (clave primaria
  `COD_ASIENTO, ITEM`).

## What Changes

- El aviso de centros de costo pasa del momento previo al guardado al posterior: se calcula con los datos ya
  grabados y se muestra con `BSAlert` al recargarse la página después de guardar. Sigue sin bloquear y sigue siendo solo para `PRJ_PLENITUD` y solo al
  modificar un asiento (no en el alta).
- Si la validación falla al ejecutarse, el error se muestra con `BSAlert`, en lugar del `alert` nativo actual.
- El renglón agregado a la grilla del detalle recibe como ítem el máximo numérico de los renglones vigentes
  (sin los eliminados) más uno, y 1 si la grilla está vacía.
- Los ítems ya grabados con la numeración vieja (`31`, `311`...) no se renumeran.

## Capabilities

### New Capabilities
- `asientos_modulos/aviso-centro-costo-al-guardar`: aviso, después de guardar un asiento modificado, de las
  cuentas que asignan centro de costo y no están distribuidas o no suman 100 % (solo `PRJ_PLENITUD`).
- `asientos_modulos/numeracion-renglones-asiento`: número de ítem que recibe un renglón nuevo del detalle del
  asiento.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario** (`JK3-ADA/Forms/1111111530-asientos_modulos/`, edición de eventos existentes):
  - `eventos/1111111530-FORM_SCRIPTS.js`: `validarGuardar` se reemplaza por `avisarCentrosCostoPendientes` y
    `mostrarAvisoCentrosCosto`.
  - `eventos/1111111530-FORM_ONBEFOREUPDATERECORD.js`: deja de llamar a `validarGuardar` (queda comentado).
  - `eventos/1111111530-FORM_ONAFTERUPDATERECORD.js`: llama a la validación después de
    `PROC_IMPUTAC_DET_MOD_DESDESEMI`.
  - `eventos/1111111530-FORM_ONLOAD.js`: muestra el aviso después de la recarga que hace la plataforma al guardar.
  - `eventos/1111111530-5540-CONTROL_FORM_5541_ANTESAGREGARFILAFORM.js`: cálculo del ítem nuevo.
- **Tools MCP**: ninguna estructural (no hay controles, columnas ni eventos nuevos); solo
  `compilar_y_previsualizar` después de editar los `.js`.
- **BD**: sin cambios de esquema. `PROC_VAL_CC_ASIENTO_MODULO` se usa tal como está.
- **Dependencias**: ninguna nueva (el webservice `PROC_VAL_CC_ASIENTO_MODULO` ya se usa en el formulario).
- **Relación con otros changes**: `ap-ticket-73822-centro-costo-al-cambiar-cuenta` también edita
  `FORM_SCRIPTS.js` (otras funciones). Si se implementan en paralelo, partir de la versión vigente del archivo.
