# informe_horarios_empleados/consulta-marcaciones-usuarios Specification

## Purpose

Consultar las marcaciones de entrada y salida (`REGISTRO_HORARIO`) de uno, varios o todos los
usuarios entre dos fechas, con las horas trabajadas de cada par entrada/salida, desde el formulario
"Informe Horarios Empleados" (`abm/informe_horarios_empleados`).

## Requirements

### Requirement: Listado de marcaciones por rango de fechas y usuarios
`PROC_LIST_HORARIOS_USUARIOS(P_FECHA_DESDE, P_FECHA_HASTA, P_LISTA_USUARIOS)` SHALL devolver las
filas de `REGISTRO_HORARIO` cuya `FECHA` esté entre el inicio de `P_FECHA_DESDE` y el final
(23:59:59 inclusive) de `P_FECHA_HASTA`, unidas a `USUARIOS`. Con `P_LISTA_USUARIOS` NULL o vacío
SHALL incluir a todos los usuarios; con valor, SHALL incluir solo los `COD_USUARIO` de la lista
separada por coma, ignorando espacios, duplicados, elementos no numéricos y códigos inexistentes sin
error. Cada fila SHALL traer `COD_USUARIO`, `NOMBRE` (`USUARIOS.ALIAS`), `ACCION`, `TIPO_RESGISTRO`,
`FECHA_HORA`, `PERIODO`, `HORAS_PERIODO`, `SUCURSAL`, `FRANJA_HORARIA`, `TIPO_MARCACION`,
`OBSERVACIONES` y `RESULTADO = 1`, ordenadas por `COD_USUARIO` y `FECHA_HORA`.

#### Scenario: Sin usuarios en la lista
- **WHEN** se ejecuta `PROC_LIST_HORARIOS_USUARIOS('2026-11-01', '2026-11-13', NULL)` (o con `''`)
- **THEN** devuelve las marcaciones de todos los usuarios con `FECHA` entre 2026-11-01 00:00:00 y
  2026-11-13 23:59:59, ordenadas por `COD_USUARIO` y `FECHA_HORA`

#### Scenario: Varios usuarios con espacios
- **WHEN** `P_LISTA_USUARIOS` es `'15, 12 ,12'`
- **THEN** devuelve solo las marcaciones de los usuarios 12 y 15, una vez cada marcación, primero
  las del 12

#### Scenario: Códigos inexistentes o inválidos
- **WHEN** `P_LISTA_USUARIOS` es `'12,999999,abc,'` y el usuario 999999 no existe
- **THEN** devuelve solo las marcaciones del usuario 12, sin error

#### Scenario: Marcación del último día al final de la jornada
- **WHEN** existe una marcación con `FECHA` 2026-11-13 23:59:30 y `P_FECHA_HASTA` es 2026-11-13
- **THEN** la marcación se incluye en el resultado

#### Scenario: Rango sin marcaciones
- **WHEN** no hay marcaciones en el rango para los usuarios pedidos
- **THEN** el procedure no devuelve filas (no es un error)

### Requirement: Acción y horas por par entrada/salida
`ACCION` SHALL ser `'Salida'` cuando `UPPER(TIPO_RESGISTRO)` es `'O'` o `'E'` y `'Entrada'` en
cualquier otro caso. `HORAS_PERIODO` SHALL ser el valor grabado en `REGISTRO_HORARIO` en las filas
de salida y `0` en las de entrada, de modo que sumar la columna no cuente dos veces las horas del
par.

#### Scenario: Par entrada/salida
- **WHEN** un usuario tiene una marcación `TIPO_RESGISTRO = 'I'` y otra `'E'` del mismo `PERIODO`,
  con `HORAS_PERIODO` 9,05 grabado en ambas
- **THEN** la fila de entrada devuelve `ACCION = 'Entrada'` y `HORAS_PERIODO = 0`, y la de salida
  `ACCION = 'Salida'` y `HORAS_PERIODO = 9,05`

### Requirement: Sucursal de la marcación
`SUCURSAL` SHALL ser el `NOMBRE` de la primera `SUCURSALES` cuyo `LEGAJO_EXTERNO` coincide con
`REGISTRO_HORARIO.LOCATION_ID` comparado como texto, y NULL si no hay coincidencia o `LOCATION_ID`
es NULL, sin error.

#### Scenario: Location sin sucursal
- **WHEN** una marcación tiene un `LOCATION_ID` que no coincide con ningún `LEGAJO_EXTERNO`
- **THEN** la fila se devuelve con `SUCURSAL` NULL

### Requirement: Validación de parámetros del listado
Cuando `P_FECHA_DESDE` o `P_FECHA_HASTA` es NULL, o `P_FECHA_DESDE` es mayor que `P_FECHA_HASTA`,
`PROC_LIST_HORARIOS_USUARIOS` SHALL devolver una sola fila con `RESULTADO = 0` y un
`MENSAJE_ERROR` que describa el problema, sin marcaciones.

#### Scenario: Fecha desde mayor que hasta
- **WHEN** se ejecuta con `P_FECHA_DESDE = '2026-11-13'` y `P_FECHA_HASTA = '2026-11-01'`
- **THEN** devuelve una fila con `RESULTADO = 0` y `MENSAJE_ERROR` indicando que la fecha desde no
  puede ser mayor que la fecha hasta

### Requirement: Usuarios disponibles para el filtro
`PROC_LIST_USUARIOS_CTRL_HORARIO(P_SOLO_CON_CONTROL)` SHALL devolver `COD_USUARIO`, `ALIAS`, `NOMBRE`
y `RESULTADO = 1` de los usuarios con `FECHA_BAJA` NULL o mayor o igual a la fecha actual, ordenados
por `ALIAS`. Con `P_SOLO_CON_CONTROL = 1` SHALL devolver solo los que tienen
`REQUIERE_CONTROL_HORARIO = 1`; con 0 o NULL, todos los activos. No SHALL devolver `CLAVE_ACCESO` ni
otros datos de acceso.

#### Scenario: Solo usuarios con control
- **WHEN** se ejecuta con `P_SOLO_CON_CONTROL = 1`
- **THEN** devuelve solo los usuarios activos con `REQUIERE_CONTROL_HORARIO = 1`

#### Scenario: Usuario dado de baja
- **WHEN** un usuario tiene `REQUIERE_CONTROL_HORARIO = 1` y `FECHA_BAJA` anterior a hoy
- **THEN** no aparece en el resultado con ningún valor de `P_SOLO_CON_CONTROL`

### Requirement: Filtros del formulario
El formulario "Informe Horarios Empleados" SHALL abrir con `fecha_desde` en el primer día y
`fecha_hasta` en el último día del mes actual, `txtUsuarios` (solo lectura) con el texto `Todos` y
sin cargar `gridUsuarios`. Hacer clic en `txtUsuarios` no SHALL abrir nada.

#### Scenario: Apertura
- **WHEN** el usuario abre el formulario el 2026-11-18
- **THEN** las fechas muestran 01/11/2026 y 30/11/2026, `txtUsuarios` muestra `Todos` y no se
  invoca `PROC_LIST_USUARIOS_CTRL_HORARIO`

### Requirement: Selección de usuarios en modal
`btnBuscarUsuarios` SHALL abrir el modal `modalUsuarios`, que contiene `chkSoloConControl` y
`gridUsuarios` (SELGRID en modo multiselección). La primera vez que se abre, `chkSoloConControl` SHALL
estar tildado y `gridUsuarios` SHALL cargarse con `PROC_LIST_USUARIOS_CTRL_HORARIO`; al reabrirlo SHALL
conservar la grilla y lo marcado. Al cambiar `chkSoloConControl` SHALL recargar `gridUsuarios` con el
valor del check y sin selección. `btnAceptarUsuarios` SHALL tomar las filas marcadas, guardar sus
`COD_USUARIO` para el listado y mostrar en `txtUsuarios` sus `ALIAS` separados por `, `: hasta 3
alias completos y, si hay más, los 3 primeros seguidos de ` … (+N)`, con N la cantidad restante; sin
filas marcadas, `Todos`. `btnTodosUsuarios` SHALL desmarcar todas las filas, mostrar `Todos` y vaciar
la lista guardada. Ambos botones SHALL cerrar el modal. Cerrar el modal con la × no SHALL cambiar la
selección guardada.

#### Scenario: Primera apertura del modal
- **WHEN** el usuario presiona `btnBuscarUsuarios` por primera vez
- **THEN** se abre `modalUsuarios` con el check tildado y `gridUsuarios` lista solo los usuarios
  activos con control de horario

#### Scenario: Aceptar con dos usuarios
- **WHEN** marca JPEREZ (12) y MGOMEZ (15) y presiona `btnAceptarUsuarios`
- **THEN** el modal se cierra, `txtUsuarios` muestra `JPEREZ, MGOMEZ` y el listado usará `12,15`

#### Scenario: Aceptar con más de tres usuarios
- **WHEN** marca 7 usuarios cuyos primeros alias son JPEREZ, MGOMEZ y LDIAZ y presiona
  `btnAceptarUsuarios`
- **THEN** `txtUsuarios` muestra `JPEREZ, MGOMEZ, LDIAZ … (+4)`

#### Scenario: Todos
- **WHEN** hay usuarios elegidos y el usuario presiona `btnTodosUsuarios`
- **THEN** se desmarcan las filas, el modal se cierra, `txtUsuarios` muestra `Todos` y el listado
  usará la lista vacía

#### Scenario: Cerrar sin aceptar
- **WHEN** el usuario marca otras filas y cierra el modal con la ×
- **THEN** `txtUsuarios` y la lista guardada quedan como estaban

#### Scenario: Destildar el check
- **WHEN** dentro del modal el usuario destilda `chkSoloConControl`
- **THEN** `gridUsuarios` se recarga con todos los usuarios activos y sin selección

### Requirement: Columnas del informe
La grilla `info_horarios_empleados` SHALL mostrar, en este orden, Legajo (`COD_USUARIO`), Nombre
(`NOMBRE`), Acción (`ACCION`), Fecha/Hora (`FECHA_HORA`, `DD/MM/YYYY HH:mm`), Horas periodo
(`HORAS_PERIODO`, con `jk_Numero`), Periodo (`PERIODO`), Sucursal (`SUCURSAL`), Franja
(`FRANJA_HORARIA`), Tipo marcación (`TIPO_MARCACION`) y Observaciones (`OBSERVACIONES`). El formulario
ya no SHALL tener el selector de un solo usuario (`usuarios`) ni el check `todos_usuarios`.

#### Scenario: Marcación del reloj
- **WHEN** una marcación tiene `TIPO_MARCACION = 'Fingerpint'` y `FRANJA_HORARIA = 'Diurna'`
- **THEN** la fila muestra esos valores en las columnas Tipo marcación y Franja

### Requirement: Búsqueda de marcaciones desde el formulario
Al presionar `btn_listar`, el formulario SHALL validar que las dos fechas estén cargadas y que la
desde no sea mayor que la hasta (avisando con `BSAlert` y sin llamar al webservice si no), y SHALL
invocar una sola vez `PROC_LIST_HORARIOS_USUARIOS` con las fechas en formato `YYYY-MM-DD` y
`P_LISTA_USUARIOS` con los `COD_USUARIO` guardados por `btnAceptarUsuarios` unidos por coma (vacío si
`txtUsuarios` dice `Todos`), cargando el resultado en `info_horarios_empleados`. Un error del webservice o una fila con
`RESULTADO != 1` SHALL mostrarse con `BSAlert`.

#### Scenario: Sin selección de usuarios
- **WHEN** `txtUsuarios` dice `Todos` y se presiona `btn_listar`
- **THEN** se envía `P_LISTA_USUARIOS` vacío y `info_horarios_empleados` muestra las marcaciones de todos los
  usuarios en el rango

#### Scenario: Con usuarios seleccionados
- **WHEN** se aceptaron en el modal los usuarios 12 y 15 y se presiona `btn_listar`
- **THEN** se envía `P_LISTA_USUARIOS = '12,15'` en una sola llamada y `info_horarios_empleados` muestra solo sus
  marcaciones

#### Scenario: Fecha vacía
- **WHEN** `fecha_hasta` está vacía y se presiona `btn_listar`
- **THEN** se muestra un `BSAlert` pidiendo la fecha hasta y no se invoca el webservice

#### Scenario: Sin resultados
- **WHEN** la búsqueda no devuelve filas
- **THEN** `info_horarios_empleados` queda vacía y se informa que no hay marcaciones para los filtros elegidos
