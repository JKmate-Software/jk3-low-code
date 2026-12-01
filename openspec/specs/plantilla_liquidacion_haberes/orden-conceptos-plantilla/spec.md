# plantilla_liquidacion_haberes/orden-conceptos-plantilla Specification

## Purpose

Permite cambiar desde el formulario web el orden de los conceptos de la plantilla de liquidación de
haberes de un empleado, igual que los botones "Desplazar conceptos" de la versión desktop.

## Requirements

### Requirement: Selección de un concepto en la grilla de la plantilla
La grilla de conceptos `CONTROL_FORM_100921053` SHALL permitir seleccionar un único concepto a la vez,
identificado por su `COD_CONCEPTO`.

#### Scenario: Seleccionar un concepto
- **WHEN** el usuario abre la plantilla de un empleado y marca la fila de un concepto en `CONTROL_FORM_100921053`
- **THEN** esa fila queda seleccionada, se desmarca cualquier otra y `FuncionesGrillas.seleccionado("CONTROL_FORM_100921053")` devuelve su `COD_CONCEPTO`

### Requirement: Subir un concepto
Con un concepto seleccionado, el botón subir de "Desplazar conceptos" (`btnSubirConcepto`) SHALL intercambiar su `ORDEN` con el
del concepto de `ORDEN` inmediato anterior de la misma plantilla en `DET_PLANTILLAS_LIQUIDACIONES`, vía
`PROC_UPD_ORDEN_DET_PLANT_LIQ`.

#### Scenario: Subir un concepto intermedio
- **GIVEN** una plantilla con los conceptos A (ORDEN 1), B (ORDEN 2) y C (ORDEN 3)
- **WHEN** el usuario selecciona B y presiona subir
- **THEN** `DET_PLANTILLAS_LIQUIDACIONES` queda con B en ORDEN 1 y A en ORDEN 2, C sin cambios, y la grilla muestra B, A, C

#### Scenario: Subir con huecos en el orden
- **GIVEN** una plantilla con A (ORDEN 1) y C (ORDEN 3), porque se eliminó el concepto de ORDEN 2
- **WHEN** el usuario selecciona C y presiona subir
- **THEN** C queda en ORDEN 1 y A en ORDEN 3

### Requirement: Bajar un concepto
Con un concepto seleccionado, el botón bajar de "Desplazar conceptos" (`btnBajarConcepto`) SHALL intercambiar su `ORDEN` con el
del concepto de `ORDEN` inmediato siguiente de la misma plantilla en `DET_PLANTILLAS_LIQUIDACIONES`, vía
`PROC_UPD_ORDEN_DET_PLANT_LIQ`.

#### Scenario: Bajar un concepto intermedio
- **GIVEN** una plantilla con A (ORDEN 1), B (ORDEN 2) y C (ORDEN 3)
- **WHEN** el usuario selecciona B y presiona bajar
- **THEN** B queda en ORDEN 3 y C en ORDEN 2, A sin cambios, y la grilla muestra A, C, B

### Requirement: Persistencia y continuidad del orden
Después de mover un concepto, la grilla SHALL recargarse desde `PROC_GET_DET_PLANTILLA_LIQ` en el orden
nuevo, con el concepto movido todavía seleccionado, y el orden SHALL mantenerse al reabrir la plantilla.

#### Scenario: Mover varias posiciones seguidas
- **WHEN** el usuario selecciona un concepto y presiona subir dos veces sin volver a seleccionarlo
- **THEN** el concepto sube dos posiciones, porque sigue seleccionado tras cada recarga

#### Scenario: Reabrir la plantilla
- **WHEN** el usuario mueve un concepto, cierra el formulario y vuelve a abrir la plantilla del mismo empleado
- **THEN** los conceptos aparecen en el orden guardado

### Requirement: Límites y validaciones del desplazamiento
`PROC_UPD_ORDEN_DET_PLANT_LIQ` SHALL devolver `RESULTADO = 0` con un `MENSAJE_ERROR` descriptivo, sin
modificar datos, cuando el movimiento no es posible; el formulario SHALL mostrar ese mensaje y no mover
nada.

#### Scenario: Subir el primer concepto
- **WHEN** el usuario selecciona el concepto de menor ORDEN y presiona subir
- **THEN** no cambia ningún ORDEN y el formulario muestra "El concepto ya es el primero de la plantilla."

#### Scenario: Bajar el último concepto
- **WHEN** el usuario selecciona el concepto de mayor ORDEN y presiona bajar
- **THEN** no cambia ningún ORDEN y el formulario muestra "El concepto ya es el último de la plantilla."

#### Scenario: Sin concepto seleccionado
- **WHEN** el usuario presiona subir o bajar sin un concepto seleccionado en `CONTROL_FORM_100921053`
- **THEN** el formulario muestra "Seleccione un concepto de la plantilla." y no invoca `PROC_UPD_ORDEN_DET_PLANT_LIQ`

#### Scenario: Concepto que ya no está en la plantilla
- **WHEN** `PROC_UPD_ORDEN_DET_PLANT_LIQ` recibe un `P_COD_CONCEPTO` que no existe en la plantilla (por ejemplo, otro usuario lo eliminó)
- **THEN** devuelve `RESULTADO = 0` con "El concepto no pertenece a la plantilla." y no modifica datos

### Requirement: Errores visibles al usuario
Si la invocación del webservice `PROC_UPD_ORDEN_DET_PLANT_LIQ` falla, el formulario SHALL mostrar el error
con `BSAlert` y no SHALL recargar la grilla como si el movimiento se hubiera hecho.

#### Scenario: Falla del webservice
- **WHEN** la llamada a `PROC_UPD_ORDEN_DET_PLANT_LIQ` entra por el callback de error
- **THEN** el usuario ve un `BSAlert` con el detalle del error
