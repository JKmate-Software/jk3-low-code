# plantilla_liquidacion_haberes/copia-conceptos-plantilla Specification

## Purpose

Permite armar la plantilla de liquidación de haberes de un empleado copiando, en el mismo orden, los
conceptos de la plantilla de otro empleado elegido como ejemplo.

## Requirements

### Requirement: Selección del empleado ejemplo
El formulario SHALL ofrecer el SELECT AJAX `ddlEmpleadoEjemplo` ("Empleado Ejemplo"), cargado desde
`PROC_LIST_EMPL_CON_PLANT_LIQ`, que lista solo los empleados con plantilla en `PLANTILLAS_LIQUIDACIONES`
y al menos un concepto en `DET_PLANTILLAS_LIQUIDACIONES`. Su valor no se graba con el registro.

#### Scenario: Empleados listados
- **GIVEN** el empleado A tiene plantilla con 3 conceptos, B tiene plantilla sin conceptos y C no tiene plantilla
- **WHEN** el usuario abre `ddlEmpleadoEjemplo` y busca entre los empleados
- **THEN** aparece A y no aparecen B ni C

#### Scenario: Guardar el registro con un empleado ejemplo elegido
- **WHEN** el usuario elige un empleado en `ddlEmpleadoEjemplo` y guarda la plantilla sin presionar "Copiar Conceptos Empleado"
- **THEN** `PLANTILLAS_LIQUIDACIONES` y `DET_PLANTILLAS_LIQUIDACIONES` no cambian por esa selección

### Requirement: Copia de conceptos en el mismo orden
Al confirmar "Copiar Conceptos Empleado" (`btnCopiarConceptosEmpleado`), `PROC_INS_DET_PLANT_LIQ_COPIA`
SHALL borrar todos los conceptos de la plantilla en pantalla y copiar los del empleado ejemplo con el
mismo orden relativo, con `ORDEN` renumerado de 1 a N. Después la grilla `CONTROL_FORM_100921053` SHALL
recargarse.

#### Scenario: Reemplazar una plantilla con conceptos
- **GIVEN** la plantilla en pantalla tiene X (ORDEN 1) e Y (ORDEN 2), y la del empleado ejemplo tiene A (ORDEN 1), B (ORDEN 3) y C (ORDEN 4)
- **WHEN** el usuario elige el empleado ejemplo, presiona "Copiar Conceptos Empleado" y confirma
- **THEN** `DET_PLANTILLAS_LIQUIDACIONES` queda, para la plantilla en pantalla, con A (ORDEN 1), B (ORDEN 2) y C (ORDEN 3), sin X ni Y, y la grilla muestra A, B, C

#### Scenario: Plantilla vacía
- **GIVEN** la plantilla en pantalla no tiene conceptos
- **WHEN** el usuario elige un empleado ejemplo y presiona "Copiar Conceptos Empleado"
- **THEN** los conceptos se copian sin pedir confirmación y la grilla los muestra en el orden del ejemplo

#### Scenario: La plantilla del ejemplo no cambia
- **WHEN** se copian los conceptos de un empleado ejemplo
- **THEN** la plantilla del empleado ejemplo en `DET_PLANTILLAS_LIQUIDACIONES` queda igual que antes

### Requirement: Solo se copia concepto y orden
Cada concepto copiado SHALL quedar como un alta del botón Agregar: `EN_CONTRIBUCION`, `EN_EXT_REM` y
`EN_EXT_NO_REM` en 0 y `VIGENCIA_DESDE`, `VIGENCIA_HASTA`, `MESES_HABILITADO`, `EN_SUELDO`,
`EN_AGUINALDO`, `EN_VACACIONES` y `PERIODO_LIQUIDAR` con el valor por defecto de la tabla, sin
importar los valores que tenga el empleado ejemplo.

#### Scenario: Concepto con configuración propia en el ejemplo
- **GIVEN** en la plantilla del ejemplo el concepto A tiene `MESES_HABILITADO = 'E00000000000'` y `EN_CONTRIBUCION = 1`
- **WHEN** se copian sus conceptos
- **THEN** en la plantilla en pantalla A queda con `MESES_HABILITADO = 'EFMAMJJASOND'` y `EN_CONTRIBUCION = 0`

### Requirement: Confirmación antes de reemplazar
Si la grilla `CONTROL_FORM_100921053` tiene conceptos, el formulario SHALL pedir confirmación con
`BSConfirm` antes de llamar a `PROC_INS_DET_PLANT_LIQ_COPIA`, indicando que se reemplazarán los
conceptos actuales. Si el usuario cancela, nada cambia.

#### Scenario: El usuario cancela
- **GIVEN** la plantilla en pantalla tiene conceptos
- **WHEN** el usuario presiona "Copiar Conceptos Empleado" y cancela la confirmación
- **THEN** no se invoca `PROC_INS_DET_PLANT_LIQ_COPIA` y la plantilla queda igual

### Requirement: Validaciones de la copia
El formulario y `PROC_INS_DET_PLANT_LIQ_COPIA` SHALL rechazar la copia sin modificar datos y mostrar el
mensaje con `BSAlert` cuando falta el empleado ejemplo, la plantilla no está guardada, el ejemplo es el
mismo empleado o el ejemplo no tiene conceptos.

#### Scenario: Sin empleado ejemplo
- **WHEN** el usuario presiona "Copiar Conceptos Empleado" sin elegir un empleado en `ddlEmpleadoEjemplo`
- **THEN** el formulario muestra "Seleccione el empleado ejemplo." y no invoca `PROC_INS_DET_PLANT_LIQ_COPIA`

#### Scenario: Plantilla sin guardar
- **WHEN** el usuario presiona "Copiar Conceptos Empleado" en un registro nuevo, sin `clave` de plantilla
- **THEN** el formulario muestra "Guarde la plantilla antes de copiar conceptos." y no invoca `PROC_INS_DET_PLANT_LIQ_COPIA`

#### Scenario: El ejemplo es el mismo empleado
- **WHEN** `PROC_INS_DET_PLANT_LIQ_COPIA` recibe como `P_COD_EMPLEADO_ORIGEN` al empleado dueño de la plantilla destino
- **THEN** devuelve `RESULTADO = 0` con "El empleado ejemplo es el mismo empleado de la plantilla." y no modifica datos

#### Scenario: El ejemplo ya no tiene conceptos
- **WHEN** `PROC_INS_DET_PLANT_LIQ_COPIA` recibe un empleado sin plantilla o con la plantilla vacía (por ejemplo, otro usuario la vació)
- **THEN** devuelve `RESULTADO = 0` con "El empleado ejemplo no tiene conceptos en su plantilla de liquidacion." y no borra los conceptos de la plantilla destino

### Requirement: Errores visibles al usuario
Si la invocación del webservice `PROC_INS_DET_PLANT_LIQ_COPIA` falla, el formulario SHALL mostrar el
error con `BSAlert`, y la plantilla destino SHALL quedar como estaba (borrado y copia son atómicos).

#### Scenario: Falla del webservice
- **WHEN** `PROC_INS_DET_PLANT_LIQ_COPIA` lanza una excepción de la base durante la copia
- **THEN** el formulario muestra el error con `BSAlert` y `DET_PLANTILLAS_LIQUIDACIONES` conserva los conceptos previos de la plantilla
