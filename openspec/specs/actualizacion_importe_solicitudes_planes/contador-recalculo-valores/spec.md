# contador-recalculo-valores Specification

## Purpose

Mostrar al usuario el avance real del recálculo masivo de importes que dispara `btnRecalcularValoresAfiliados`
en `actualizacionImporteSolicitudesPlanes`, mediante el contador "`#cantRegistros` registros de `#totalRegistros`".

## Requirements

### Requirement: El contador de recálculo acumula el avance por tanda
Al hacer click en `btnRecalcularValoresAfiliados`, el sistema SHALL iniciar `#cantRegistros` en 0 y
`#totalRegistros` con `CANTIDAD` devuelto por `PROC_GET_CANT_REG_EVAL_TEMP_VAR`. Después, cada vez que
`PROC_ACT_PRECIOS_TEMP_VAR_MASIV` devuelva `RESULTADO` > 0, SHALL incrementar `#cantRegistros` sumando
el tamaño de tanda (`PASO`) al valor que ya mostraba. El avance MUST NOT depender de ningún elemento del
DOM que no esté definido en el formulario.

#### Scenario: Varias tandas avanzan el contador
- **WHEN** `#totalRegistros` es 1300, `PASO` es 500 y `PROC_ACT_PRECIOS_TEMP_VAR_MASIV` devuelve `RESULTADO` > 0 dos veces seguidas
- **THEN** `#cantRegistros` muestra 500 después de la primera tanda y 1000 después de la segunda

#### Scenario: Recálculos consecutivos arrancan de cero
- **WHEN** el usuario termina un recálculo y vuelve a hacer click en `btnRecalcularValoresAfiliados`
- **THEN** `#cantRegistros` vuelve a 0 y acumula desde ahí, sin arrastrar el valor del recálculo anterior

### Requirement: El contador nunca supera el total
El valor mostrado en `#cantRegistros` MUST NOT superar el de `#totalRegistros` en ningún momento del recálculo.

#### Scenario: Última tanda incompleta
- **WHEN** `#totalRegistros` es 1300, `#cantRegistros` muestra 1000 y una tanda más de `PASO` 500 devuelve `RESULTADO` > 0
- **THEN** `#cantRegistros` muestra 1300, no 1500

### Requirement: El contador muestra el total al terminar
Cuando `PROC_ACT_PRECIOS_TEMP_VAR_MASIV` devuelve `RESULTADO` = 0 (no quedan registros por evaluar), el sistema
SHALL poner `#cantRegistros` igual a `#totalRegistros` antes de invocar `PROC_ACT_PORC_IMP_TEMP`.

#### Scenario: Fin del recálculo
- **WHEN** `PROC_ACT_PRECIOS_TEMP_VAR_MASIV` devuelve `RESULTADO` = 0
- **THEN** `#cantRegistros` muestra el mismo número que `#totalRegistros` y el flujo sigue con `PROC_ACT_PORC_IMP_TEMP` y `BSAlert("Calculos realizados con exito.")`

### Requirement: Spinner durante el cierre del recálculo
Cuando `PROC_ACT_PRECIOS_TEMP_VAR_MASIV` devuelve `RESULTADO` = 0, el sistema SHALL mostrar `#spinner` antes
de invocar `PROC_ACT_PORC_IMP_TEMP`. Cuando `PROC_ACT_PORC_IMP_TEMP` termine, SHALL ocultar `#spinner`, tanto
si termina con éxito como con error. En el caso de éxito, `#spinner` MUST quedar oculto antes de mostrar
`BSAlert("Calculos realizados con exito.")`.

#### Scenario: PROC_ACT_PORC_IMP_TEMP termina con éxito
- **WHEN** el recálculo llega a `RESULTADO` = 0 y `PROC_ACT_PORC_IMP_TEMP` responde sin error
- **THEN** `#spinner` se ve mientras `PROC_ACT_PORC_IMP_TEMP` está en curso, y queda oculto al mostrarse `BSAlert("Calculos realizados con exito.")`

#### Scenario: PROC_ACT_PORC_IMP_TEMP termina con error
- **WHEN** el recálculo llega a `RESULTADO` = 0 y `PROC_ACT_PORC_IMP_TEMP` devuelve error
- **THEN** `#spinner` queda oculto y se informa el error

### Requirement: Traer datos se ofrece una sola vez después del recálculo
Después de `BSAlert("Calculos realizados con exito.")`, el sistema SHALL abrir el `BSConfirm` de `btnTraerDatos`
recién cuando el usuario cierre ese aviso. `PROC_GET_VARIABLES_SERV_SOC` MUST ejecutarse solo si el usuario
confirma, y una sola vez. MUST NOT aparecer `BSAlert("No puede traer datos porque la tabla no está preparada.")`.

#### Scenario: El usuario cierra el aviso y confirma
- **WHEN** el usuario cierra `BSAlert("Calculos realizados con exito.")` y responde "Si" en el `BSConfirm` de traer datos
- **THEN** la grilla `GRILLA_DATOS_PLANES` se carga una vez, se muestra `BSAlert("Datos cargados en la grilla")` y no aparece `BSAlert("No puede traer datos porque la tabla no está preparada.")`

#### Scenario: El usuario cierra el aviso y cancela
- **WHEN** el usuario cierra `BSAlert("Calculos realizados con exito.")` y cancela el `BSConfirm` de traer datos
- **THEN** no se ejecuta `PROC_GET_VARIABLES_SERV_SOC` y `#estadoProceso` sigue en "Preparado para traer datos..."
