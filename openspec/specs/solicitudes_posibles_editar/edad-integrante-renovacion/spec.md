# solicitudes_posibles_editar/edad-integrante-renovacion Specification

## Purpose

Edición, desde `abm/solicitudes_posibles_editar`, de los datos de cada integrante de una renovación
pendiente de confirmar por el cliente, manteniendo la edad guardada consistente con la fecha de
nacimiento.

## Requirements

### Requirement: Edad calculada al guardar la fecha de nacimiento
Al guardar un integrante desde el modal del formulario (`BTNGUARDAR` → `guardarCliente()` →
webservice `PROC_SET_CLIENTE_PRECONFIG`), el sistema SHALL guardar en `PRE_CONFIG_CLIENTE.EDAD` los
años cumplidos a la fecha actual según la `FECHA_NACIMIENTO` recibida, en la misma operación que
actualiza `FECHA_NACIMIENTO`. Un año cuenta como cumplido el mismo día del cumpleaños.

#### Scenario: Cambio de fecha con cumpleaños ya pasado en el año
- **WHEN** se guarda la fila (`COD_CONFIGURACION`, `COD_CLIENTE`, `ORDEN`) con `FECHA_NACIMIENTO` = 06/03/1996 y la fecha actual es 26/11/2026
- **THEN** `PRE_CONFIG_CLIENTE.FECHA_NACIMIENTO` queda en 06/03/1996 y `PRE_CONFIG_CLIENTE.EDAD` en 30

#### Scenario: Cumpleaños todavía no alcanzado en el año
- **WHEN** se guarda la fila con `FECHA_NACIMIENTO` = 10/12/1977 y la fecha actual es 26/11/2026
- **THEN** `PRE_CONFIG_CLIENTE.EDAD` queda en 48

#### Scenario: Cumpleaños el mismo día
- **WHEN** se guarda la fila con `FECHA_NACIMIENTO` = 26/11/2000 y la fecha actual es 26/11/2026
- **THEN** `PRE_CONFIG_CLIENTE.EDAD` queda en 26

#### Scenario: Guardado sin cambiar la fecha
- **WHEN** se guarda la fila cambiando solo nombre, apellido o categoría, con la misma `FECHA_NACIMIENTO` que ya tenía
- **THEN** `PRE_CONFIG_CLIENTE.EDAD` se recalcula igual a la fecha actual a partir de esa `FECHA_NACIMIENTO`

### Requirement: Resto del guardado sin cambios
El cálculo de la edad MUST NOT alterar el resto del comportamiento de `PROC_SET_CLIENTE_PRECONFIG`:
misma firma, mismas actualizaciones de `NOMBRE`, `APELLIDO`, `COD_CATEGORIA_AFILIADO`,
`FECHA_NACIMIENTO` y `COD_USUARIO_CAMBIO_PRECONFIG` en `PRE_CONFIG_CLIENTE`, misma actualización de
`COD_CATEGORIA_AFILIADO` en `CONFIG_CUOTA_PER_CLI_TEMP`, y mismo `RESULTADO`. No se recalculan cuota
ni plan.

#### Scenario: Otros campos y tablas
- **WHEN** se guarda una fila desde el modal
- **THEN** `PRE_CONFIG_CLIENTE` y `CONFIG_CUOTA_PER_CLI_TEMP` quedan con los mismos valores que antes del cambio en todos los campos salvo `PRE_CONFIG_CLIENTE.EDAD`, y el formulario muestra "Datos actualizados correctamente." y recarga `GRILLA_SOLICITUDES`

#### Scenario: Filas no editadas
- **WHEN** se guarda una fila de una configuración
- **THEN** la `EDAD` de las demás filas de `PRE_CONFIG_CLIENTE` (de esa u otras configuraciones) no cambia
