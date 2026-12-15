# indicador-carga-traer-datos Specification

## Purpose

Indicar al usuario de `actualizacionImporteSolicitudesPlanes` que la carga de `GRILLA_DATOS_PLANES` disparada por
`btnTraerDatos` está en curso, impedir que la relance mientras dura, y dejar el formulario operable si falla.

## Requirements

### Requirement: Overlay de carga mientras se traen los datos
Cuando el usuario confirma el `BSConfirm` de `btnTraerDatos` y la tabla está preparada, el sistema SHALL mostrar el
overlay `#spinner` y poner en `#estadoProceso` el texto "Trayendo datos..." antes de invocar
`PROC_GET_VARIABLES_SERV_SOC`. El overlay MUST quedar visible hasta que la grilla `GRILLA_DATOS_PLANES` termine de
cargarse o el webservice falle.

#### Scenario: Consulta en curso
- **WHEN** el usuario hace click en `btnTraerDatos`, confirma y `PROC_GET_VARIABLES_SERV_SOC` todavía no respondió
- **THEN** `#spinner` está visible y `#estadoProceso` muestra "Trayendo datos..."

#### Scenario: Usuario cancela la confirmación
- **WHEN** el usuario hace click en `btnTraerDatos` y cancela el `BSConfirm`
- **THEN** `#spinner` no se muestra y no se invoca `PROC_GET_VARIABLES_SERV_SOC`

#### Scenario: Tabla no preparada
- **WHEN** el usuario confirma pero ni `#estadoProceso` ni `#estadoPasos` dicen "Preparado para traer datos..."
- **THEN** `#spinner` no se muestra y aparece `BSAlert("No puede traer datos porque la tabla no está preparada.")`

### Requirement: No se puede relanzar la consulta mientras está en curso
Mientras `PROC_GET_VARIABLES_SERV_SOC` está en curso, el overlay `#spinner` MUST cubrir el formulario, de modo que
`btnTraerDatos` no pueda volver a clickearse.

#### Scenario: Intento de doble clic
- **WHEN** la consulta de `btnTraerDatos` está en curso y el usuario intenta volver a hacer click en `btnTraerDatos`
- **THEN** el click no llega al botón y `PROC_GET_VARIABLES_SERV_SOC` se invoca una sola vez

### Requirement: Fin exitoso de la carga
Cuando `FuncionesGrillas.llenarGrillaConPost("GRILLA_DATOS_PLANES", ...)` termina, el sistema SHALL ocultar
`#spinner`, restablecer `#estadoProceso` a "Preparado para traer datos..." y mostrar
`BSAlert("Datos cargados en la grilla")`.

#### Scenario: Datos cargados
- **WHEN** `PROC_GET_VARIABLES_SERV_SOC` responde bien y la grilla `GRILLA_DATOS_PLANES` se termina de llenar
- **THEN** `#spinner` está oculto, `#estadoProceso` muestra "Preparado para traer datos..." y aparece el alert
  "Datos cargados en la grilla"

### Requirement: Recuperación ante error del webservice
Si `PROC_GET_VARIABLES_SERV_SOC` falla, el sistema SHALL ocultar `#spinner`, restablecer `#estadoProceso` a
"Preparado para traer datos..." y mostrar el error con `BSAlert(error, "error")`. El sistema MUST NOT usar `alert()`
nativo, y `btnTraerDatos` MUST poder volver a usarse sin recargar el formulario.

#### Scenario: Error y reintento
- **WHEN** `PROC_GET_VARIABLES_SERV_SOC` devuelve error
- **THEN** `#spinner` está oculto, se muestra un `BSAlert` de tipo "error" con el mensaje, `#estadoProceso` muestra
  "Preparado para traer datos..." y un nuevo click en `btnTraerDatos` vuelve a ejecutar la consulta
