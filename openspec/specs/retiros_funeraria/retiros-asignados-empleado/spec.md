# retiros_funeraria/retiros-asignados-empleado Specification

## Purpose

Al abrir `abm/retirosFuneraria`, mostrarle al empleado logueado (chofer o acompañante) la lista de
retiros de extinto que tiene asignados, con acceso directo a las observaciones de cada servicio.

## Requirements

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

### Requirement: Columnas de la grilla de retiros
La grilla SHALL mostrar, en este orden, las columnas: botón **SERVICIO**, **Fecha hora retiro**,
**Fallecido**, **Chofer / Acompañante** y **Lugar retiro**.

#### Scenario: Datos de una fila de retiro
- **WHEN** se pinta una fila de la grilla para un `COD_SERVICIO_SEPELIO` dado
- **THEN** "Fecha hora retiro" muestra `SERVICIO_SEPELIO.FECHA_HORA_RETIRO` formateada como
  `DD/MM/YYYY HH:mm`, "Fallecido" muestra `EXTINTOS.APELLIDO_NOMBRE` del extinto asociado,
  "Chofer / Acompañante" lista los empleados de `SERVICIOS_SEPELIOS_OPERADORES` para ese servicio
  con `OPERACION = 'Retiro Extinto'` junto a su rol (`FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION`),
  y "Lugar retiro" muestra `SERVICIO_SEPELIO.TRASLADA_DESDE`

### Requirement: Acceso a las observaciones del retiro
El botón SERVICIO de cada fila SHALL abrir `abm/observacionesRetiroExtinto` pasándole por
querystring el `COD_SERVICIO_SEPELIO` de esa fila.

#### Scenario: Click en el botón SERVICIO de una fila
- **WHEN** el empleado hace click en el botón SERVICIO de una fila de la grilla
- **THEN** se abre `abm/observacionesRetiroExtinto?COD_SERVICIO_SEPELIO=<valor>` con el
  `COD_SERVICIO_SEPELIO` de esa fila
