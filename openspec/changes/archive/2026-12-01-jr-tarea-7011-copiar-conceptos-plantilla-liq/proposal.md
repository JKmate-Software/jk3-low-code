**Tarea JKmate:** #7011 -- Plantilla de liquidación de haberes (web): cambiar el orden de los conceptos

# Proposal

## Why

Ampliación de la tarea #7011 (el change del orden de conceptos, `jr-tarea-7011-orden-conceptos-plantilla-liq`,
ya está archivado). Hoy, para armar la plantilla de un empleado en `abm/plantilla_liquidacion_haberes` hay
que agregar los conceptos uno por uno y después ordenarlos. Muchos empleados llevan la misma plantilla que
otro: el usuario necesita tomar la de un empleado de referencia y copiarla, en el mismo orden, al
empleado que está editando.

## What Changes

- Nuevo SELECT AJAX "Empleado Ejemplo" en el formulario. Lista solo los empleados que tienen plantilla
  con al menos un concepto (SP nuevo `PROC_LIST_EMPL_CON_PLANT_LIQ`). No está ligado a ninguna columna de
  `PLANTILLAS_LIQUIDACIONES` (sin `CAMPO`): no se graba con el registro.
- Nuevo botón "Copiar Conceptos Empleado". Con un empleado ejemplo elegido, pide confirmación con
  `BSConfirm` si la plantilla actual tiene conceptos. Después borra todos los conceptos de la plantilla
  en pantalla y copia los del empleado ejemplo en el mismo orden. Al terminar recarga la grilla
  `CONTROL_FORM_100921053`.
- Se copia solo el concepto y su orden: el resto de la fila queda como en un alta con el botón Agregar
  (`EN_CONTRIBUCION`, `EN_EXT_REM` y `EN_EXT_NO_REM` en 0 y las demás columnas con el `DEFAULT` de la tabla). El
  `ORDEN` se renumera 1..N, con el mismo orden relativo del ejemplo.
- Nuevo SP `PROC_INS_DET_PLANT_LIQ_COPIA` (contrato `RESULTADO`/`MENSAJE_ERROR`) y su webservice
  homónimo. Hace el borrado y la copia en una sola llamada atómica.

Fuera de alcance:

- Copiar la configuración de cada concepto (vigencias, meses habilitados, período a liquidar, `EN_*`).
  Lo decidió el desarrollador: solo concepto y orden.
- Agregar los conceptos del ejemplo a los que ya existen (merge). Siempre se reemplaza la plantilla
  completa.
- Copiar a varios empleados a la vez.
- Cambios en el orden de conceptos (subir/bajar), en Agregar o en Eliminar.

## Capabilities

### New Capabilities

- `plantilla_liquidacion_haberes/copia-conceptos-plantilla`: reemplazo de los conceptos de la plantilla
  de liquidación de un empleado por los de otro empleado elegido como ejemplo, respetando su orden.

### Modified Capabilities

(ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100924740-plantilla_liquidacion_haberes/` (COD_PROCESO_SISTEMA
  100924740, ABM sobre `PLANTILLAS_LIQUIDACIONES`).
  - Evento existente a editar (archivo `.js` completo): `eventos/100924740-FORM_SCRIPTS.js` (nueva
    función `copiarConceptosEmpleado`).
  - Evento nuevo: `CLICK` del botón `btnCopiarConceptosEmpleado` (`crear_evento_control`).
- **Tools MCP para el cambio estructural:** `crear_control` (DIV, SELECT AJAX `ddlEmpleadoEjemplo` y
  BUTTON `btnCopiarConceptosEmpleado` dentro de `CONTROL_FORM_100921041`, arriba de la grilla),
  `modificar_control` (completar propiedades si `crear_control` no las guarda), `mover_control` (si hace
  falta ubicarlo antes de la grilla), `crear_evento_control`, `crear_webservice_desde_procedure`,
  `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema. Dos SPs nuevos:
  - `db-scripts/plantilla_liquidacion_haberes/pendientes/PROC_LIST_EMPL_CON_PLANT_LIQ.sql` (solo lectura).
  - `db-scripts/plantilla_liquidacion_haberes/pendientes/PROC_INS_DET_PLANT_LIQ_COPIA.sql`. Borra e
    inserta en `DET_PLANTILLAS_LIQUIDACIONES`, que no tiene triggers ni FKs entrantes (verificado en el
    change del orden). La PK `(COD_PLANTILLA_LIQUIDACION, ORDEN)` no choca porque primero borra todas las
    filas de la plantilla destino.
- **Dependencias nuevas a declarar:** webservice `PROC_INS_DET_PLANT_LIQ_COPIA` (lo linkea
  `crear_webservice_desde_procedure`). `PROC_LIST_EMPL_CON_PLANT_LIQ` se usa como `DATASET` del SELECT
  AJAX, no como webservice.
- **Objetos existentes modificados:** ninguno de BD, webservice, browser ni reporte. No aplica
  `JKMT_DONDE_SE_USA`.
