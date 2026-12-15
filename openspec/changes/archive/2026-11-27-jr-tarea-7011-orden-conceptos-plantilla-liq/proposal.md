**Tarea JKmate:** #7011 -- Plantilla de liquidación de haberes (web): cambiar el orden de los conceptos

# Proposal

## Why

En la versión desktop de la Plantilla de liquidación de haberes (`TFormSueldoPlantillaIndividual`) el
usuario puede subir o bajar un concepto con los botones "Desplazar conceptos", y así define el orden de
liquidación. El formulario web `abm/plantilla_liquidacion_haberes` no tiene esa función: los conceptos
quedan en el orden en que se cargaron y la única forma de cambiarlo es borrarlos y volver a agregarlos.

## What Changes

- La grilla de conceptos de la plantilla (`CONTROL_FORM_100921053`) pasa a permitir seleccionar una fila
  (hoy la selección está oculta por `FuncionesGrillas.ocultarSeleccion` en `FORM_ONLOAD`).
- Se agrega a la grilla una columna oculta `COD_CONCEPTO` como clave primaria, para identificar la fila
  seleccionada.
- Debajo de la grilla se agrega el bloque "Desplazar conceptos" con dos botones: subir y bajar.
- Al presionar uno de los botones, el concepto seleccionado intercambia su `ORDEN` con el concepto
  anterior o siguiente de la misma plantilla, el cambio se guarda en `DET_PLANTILLAS_LIQUIDACIONES`, la
  grilla se recarga en el orden nuevo y el concepto movido queda seleccionado.
- Nuevo SP `PROC_UPD_ORDEN_DET_PLANT_LIQ` (con contrato `RESULTADO`/`MENSAJE_ERROR`) y su webservice
  homónimo, que hacen el intercambio sin violar la PK `(COD_PLANTILLA_LIQUIDACION, ORDEN)`.

Fuera de alcance:

- Editar el importe u otros valores de un concepto guardado (corresponde a otro formulario).
- `PROC_INSERTAR_DET_PLANTILLA_LIQ`: la tarea pedía corregir su validación de duplicado invertida y el
  `MAX(ORDEN)` nulo, pero el botón Agregar del formulario web (`CONTROL_FORM_100921073`) usa
  `PROC_INSERTAR_DET_PLANT_LIQJK3`, que ya tiene ambas correcciones. El SP viejo solo figura linkeado en
  `dependencias.json`; queda como está (decisión del desarrollador).
- Cambios en el cálculo de la liquidación.

## Capabilities

### New Capabilities

- `plantilla_liquidacion_haberes/orden-conceptos-plantilla`: reordenamiento de los conceptos de la
  plantilla de liquidación de un empleado (subir/bajar el concepto seleccionado y persistir el orden).

### Modified Capabilities

(ninguna)

## Impact

- **Formulario afectado:** `JK3-ADA/Forms/100924740-plantilla_liquidacion_haberes/` (COD_PROCESO_SISTEMA
  100924740).
  - Eventos existentes a editar (archivo `.js` completo): `eventos/100924740-FORM_ONLOAD.js` (deja de
    ocultar la selección de `CONTROL_FORM_100921053`) y `eventos/100924740-FORM_SCRIPTS.js` (nueva
    función `moverConcepto`).
  - Eventos nuevos: `CLICK` de los dos botones nuevos (`crear_evento_control`).
- **Tools MCP para el cambio estructural:** `agregar_columna_grilla` (columna `COD_CONCEPTO` en
  `CONTROL_FORM_100921053`), `crear_control` (contenedor, texto y botones bajo la grilla, dentro de
  `CONTROL_FORM_100921041`), `crear_evento_control`, `crear_webservice_desde_procedure`,
  `compilar_y_previsualizar`.
- **Base de datos:** sin cambios de esquema. SP nuevo `PROC_UPD_ORDEN_DET_PLANT_LIQ`
  (`db-scripts/plantilla_liquidacion_haberes/pendientes/PROC_UPD_ORDEN_DET_PLANT_LIQ.sql`). Escribe sobre
  `DET_PLANTILLAS_LIQUIDACIONES`, que no tiene triggers ni FKs entrantes hacia su PK (verificado en
  DESARROLLO), así que el intercambio de `ORDEN` no arrastra otras tablas.
- **Dependencias nuevas a declarar:** webservice `PROC_UPD_ORDEN_DET_PLANT_LIQ` (lo linkea
  `crear_webservice_desde_procedure`).
- **Objetos existentes modificados:** ninguno de BD, webservice, browser ni reporte. No aplica
  `JKMT_DONDE_SE_USA`.
- **Uso por la liquidación:** el orden de `DET_PLANTILLAS_LIQUIDACIONES.ORDEN` es el que ya define el
  orden de los conceptos (desktop y `PROC_GET_DET_PLANTILLA_LIQ` ordenan por él); el change solo permite
  modificarlo desde la web.
