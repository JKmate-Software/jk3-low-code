## MODIFIED Requirements

### Requirement: Carga automática de retiros asignados al empleado logueado para el día actual
Al abrir el formulario `abm/retirosFuneraria`, el evento `onLoad` SHALL leer `_usuario.COD_EMPLEADO` de
la sesión e invocar el webservice que ejecuta `PROC_GET_RETIROS_EMPLEADO` con ese código, poblando la
grilla principal sin ninguna acción previa del usuario, restringida a los retiros con
`FECHA_HORA_COMPROM_RETIRO` dentro del día actual y en los que ese empleado figura en
`SERVICIOS_SEPELIOS_OPERADORES` (`OPERACION = 'Retiro Extinto'`) con una función cuyo
`FUNCIONES_OPERACIONES_SERV_SEP.TIPO_FUNCION` es exactamente `'ACOMPAÑANTE'` (literal del dominio
`T_TIPO_FUNCION`, no la `DESCRIPCION`).

#### Scenario: Empleado acompañante con retiros asignados para hoy
- **WHEN** un usuario cuyo `_usuario.COD_EMPLEADO` tiene una o más filas en
  `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Retiro Extinto'` y un
  `COD_FUNCION_OPERACION_SERV_SEP` cuyo `TIPO_FUNCION = 'ACOMPAÑANTE'`, para un
  `COD_SERVICIO_SEPELIO` con `FECHA_HORA_COMPROM_RETIRO` dentro del día actual, abre `abm/retirosFuneraria`
- **THEN** la grilla muestra una fila por cada uno de esos `COD_SERVICIO_SEPELIO`, sin que el
  usuario haga ningún click previo

#### Scenario: Empleado asignado al retiro con otra función
- **WHEN** el `_usuario.COD_EMPLEADO` logueado figura en `SERVICIOS_SEPELIOS_OPERADORES` con
  `OPERACION = 'Retiro Extinto'` para un retiro de hoy, pero con una función cuyo `TIPO_FUNCION` no es
  `'ACOMPAÑANTE'` (p. ej. `CONDUCTOR`)
- **THEN** ese retiro no aparece en la grilla

#### Scenario: Empleado sin retiros como acompañante para hoy
- **WHEN** el `_usuario.COD_EMPLEADO` logueado no tiene ninguna fila en `SERVICIOS_SEPELIOS_OPERADORES`
  con `OPERACION = 'Retiro Extinto'` y `TIPO_FUNCION = 'ACOMPAÑANTE'` para un servicio con
  `FECHA_HORA_COMPROM_RETIRO` dentro del día actual (sea porque no tiene asignaciones, porque son de otro día
  o porque cumple otra función)
- **THEN** la grilla se muestra vacía, sin error
