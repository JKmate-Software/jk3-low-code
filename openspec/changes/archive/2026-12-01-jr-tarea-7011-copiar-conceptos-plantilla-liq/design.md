# Design

## Context

Motivación y alcance: ver `proposal.md`. Requisitos: ver
`specs/plantilla_liquidacion_haberes/copia-conceptos-plantilla/spec.md`.

Estado actual relevante del formulario `100924740-plantilla_liquidacion_haberes` (después del change
archivado `2026-11-27-jr-tarea-7011-orden-conceptos-plantilla-liq`):

- Es un ABM sobre `PLANTILLAS_LIQUIDACIONES` (`COD_PLANTILLA_LIQUIDACION` PK, `COD_EMPLEADO` con UK: una
  plantilla por empleado). El empleado se elige en el SELECT AJAX `CONTROL_FORM_100921069` (`CAMPO`
  `COD_EMPLEADO`, dataset `SELECT * FROM PROC_GET_EMPLEADOS`, clave `COD_EMPLEADO`, descripción
  `APELLIDO_NOMBRE`).
- La plantilla en pantalla se identifica por `RequestJKMT.Query.get("clave")`. En un registro nuevo viene
  vacía y los conceptos no se pueden cargar hasta guardar (igual que con Agregar).
- `CONTROL_FORM_100921041` (DIV `col-md-12`) contiene la grilla de la plantilla `CONTROL_FORM_100921053`
  (SELGRID) y el bloque "Desplazar conceptos" `CONTROL_FORM_112333195`. `getDETALLES_PLANTILLAS()` en
  `FORM_SCRIPTS` recarga la grilla de forma sincrónica.
- El botón Agregar usa `PROC_INSERTAR_DET_PLANT_LIQJK3`, que inserta con `EN_CONTRIBUCION`,
  `EN_EXT_REM` y `EN_EXT_NO_REM` en 0 y deja el resto con el `DEFAULT` de la tabla.
- `DET_PLANTILLAS_LIQUIDACIONES` tiene PK `(COD_PLANTILLA_LIQUIDACION, ORDEN)` y FK a `CONCEPTOS`. No
  tiene triggers ni FKs entrantes.

## Goals / Non-Goals

**Goals:**
- Reemplazar la plantilla completa en una sola llamada atómica: si algo falla, la plantilla queda como
  estaba.
- Reusar la recarga existente de la grilla y el patrón de mensajes del formulario.

**Non-Goals:**
- Excluir de la lista del SELECT AJAX al empleado que se edita (ver decisión 2).
- Copiar la configuración de cada concepto.

## Decisions

### 1. Un SP público que borra y copia (`PROC_INS_DET_PLANT_LIQ_COPIA`)
`DELETE` de la plantilla destino seguido de `INSERT ... SELECT` desde la plantilla del origen, en la
misma invocación. Sin `WHEN ... DO`: ante una excepción, Firebird deshace el `DELETE` y el `INSERT`
(undo automático). El JS no borra fila por fila ni llama a `PROC_INSERTAR_DET_PLANT_LIQJK3` en un loop:
lo prohíbe la convención (nada de webservices en loop) y dejaría la plantilla a medias ante un error.
El nombre usa `PROC_INS_` porque el efecto neto es un alta de filas. Tiene 28 caracteres, dentro del
límite de 31. Parámetros: `P_COD_PLANTILLA_LIQUIDACION` (destino) y `P_COD_EMPLEADO_ORIGEN`. El SP
resuelve la plantilla del origen por la UK `COD_EMPLEADO`. Devuelve `CANT_CONCEPTOS` además del contrato.

### 2. Lista del SELECT AJAX sin parámetros
`PROC_LIST_EMPL_CON_PLANT_LIQ` no recibe parámetros: lista los empleados con plantilla y al menos un
concepto (`JOIN` + `GROUP BY`). Mismo patrón que `CONTROL_FORM_100921069` (`SELECT * FROM PROC_...`,
sin filtros). No se excluye al empleado en pantalla porque el `DATASET` de un SELECT AJAX no recibe
valores de otros controles. Si se lo elige, el SP lo rechaza con "El empleado ejemplo es el mismo
empleado de la plantilla.". Alternativa descartada: reusar `PROC_GET_EMPLEADOS`, que lista también a
quienes no tienen conceptos (el desarrollador pidió solo empleados con conceptos).

### 3. Renumerar el `ORDEN` 1..N
`ROW_NUMBER() OVER (ORDER BY D.ORDEN)` (Firebird 3) mantiene el orden relativo del ejemplo y elimina
sus huecos. Como antes se borraron todas las filas de la plantilla destino, la PK no choca. Alternativa
descartada: copiar el `ORDEN` tal cual. También es válido, pero arrastra los huecos del ejemplo sin
ningún beneficio.

### 4. Solo concepto y orden
Las columnas que no se copian quedan como en `PROC_INSERTAR_DET_PLANT_LIQJK3`: 0 en `EN_CONTRIBUCION`,
`EN_EXT_REM` y `EN_EXT_NO_REM`, y el `DEFAULT` de la tabla en el resto. Lo decidió el desarrollador, así
una plantilla copiada se ve igual que una armada a mano con Agregar.

### 5. Controles arriba de la grilla, dentro de `CONTROL_FORM_100921041`
Un DIV `col-md-12` (`divCopiarConceptos`) antes de `CONTROL_FORM_100921053`, con:
- el SELECT AJAX `ddlEmpleadoEjemplo` (`COD_TIPO_CONTROL` 17, título "Empleado Ejemplo", `col-md-6`,
  `DATASET` `SELECT * FROM PROC_LIST_EMPL_CON_PLANT_LIQ`, `CAMPO_CLAVE_DATASET` `COD_EMPLEADO`,
  `CAMPO_DESC_DATASET` `APELLIDO_NOMBRE`, **sin `CAMPO`**, para que el ABM no intente grabarlo en
  `PLANTILLAS_LIQUIDACIONES`);
- el BUTTON `btnCopiarConceptosEmpleado` ("Copiar Conceptos Empleado", `col-md-3`).
Anchos solo por `RESPONSIVE`. El SELECT no necesita evento `onSelectItem`: el valor se lee al presionar
el botón.

### 6. `copiarConceptosEmpleado()` en `FORM_SCRIPTS`
El `CLICK` del botón solo llama a `copiarConceptosEmpleado();`. La función:
1. Lee `codEmpleadoEjemplo = $("#ddlEmpleadoEjemplo").val()` y `codPlantilla =
   RequestJKMT.Query.get("clave")`. Sin empleado: `BSAlert("Seleccione el empleado ejemplo.")`. Sin
   plantilla: `BSAlert("Guarde la plantilla antes de copiar conceptos.")`.
2. `cantActual = FuncionesGrillas.data("CONTROL_FORM_100921053").filas.length`. Si es mayor que 0,
   muestra `BSConfirm("Se reemplazarán los " + cantActual + " conceptos de la plantilla por los del
   empleado ejemplo. ¿Continuar?", function () { ejecutarCopiaConceptos(...); })`. Si no, ejecuta la copia
   directamente.
3. `ejecutarCopiaConceptos` llama a `WebserviceJKMT.Ejecutar('PROC_INS_DET_PLANT_LIQ_COPIA',
   {P_COD_PLANTILLA_LIQUIDACION, P_COD_EMPLEADO_ORIGEN}, ok, error, false)`. Si la respuesta viene vacía o
   con `RESULTADO != 1`, muestra `BSAlert(MENSAJE_ERROR)`. Si sale bien, llama a `getDETALLES_PLANTILLAS()`.
   En el callback de error, `BSAlert` con el detalle.
Solo `let`, jQuery para el DOM, sin `alert`, y un objeto de parámetros propio por llamada (EVT-02).

## Risks / Trade-offs

- [Los datos de `ddlEmpleadoEjemplo` se cargan al abrir o tipear] → un empleado que se queda sin
  conceptos después de cargarse la lista lo rechaza el SP sin borrar nada (escenario "El ejemplo ya no
  tiene conceptos").
- [La copia descarta la configuración por concepto de la plantilla destino] → es lo pedido. La
  confirmación con la cantidad de conceptos avisa antes de reemplazar.
- [Si `crear_control` no guarda las propiedades del SELECT AJAX (falso error "No se obtuvo ID", conocido)]
  → completarlas con `modificar_control` y verificar `DATASET`/`CAMPO_*` en `form.json` después de
  compilar.
- [Selección de `CONTROL_FORM_100921053` tras la recarga] → después de copiar no queda ningún concepto
  seleccionado. Es aceptable porque el usuario empieza una plantilla nueva.

## Migration Plan

1. Aplicar en DESARROLLO los dos scripts de `db-scripts/plantilla_liquidacion_haberes/pendientes/`
   (con la confirmación del programador, vía `jkmate-apply`).
2. Dar de alta el webservice, los controles y el evento, y compilar.
3. Rollback: `DROP PROCEDURE` de los dos SPs (en el encabezado de cada script), eliminar el DIV y sus
   controles con `eliminar_control` y quitar `copiarConceptosEmpleado`/`ejecutarCopiaConceptos` de
   `FORM_SCRIPTS`. Las copias ya hechas son plantillas válidas: no necesitan rollback de datos.
