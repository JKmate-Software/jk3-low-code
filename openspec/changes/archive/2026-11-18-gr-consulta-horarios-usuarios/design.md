## Context

- `REGISTRO_HORARIO` (PK `COD_USUARIO, FECHA, TIPO_RESGISTRO`) tiene índices `IDX_REGISTRO_HORARIOZ`
  (`COD_USUARIO, FECHA`), `FK_REGISTRO_HORARIO` (`COD_USUARIO`) e `IDX_REGISTRO_HORARIO` (`PERIODO`);
  no hay índice por `FECHA` sola. En AREVALO tiene 11 filas; la tarea cita ~82.000 en ODONTOSDEV.
- `CONSULTA_HORARIOS` (webservice `CONSULTA_HORARIOS`, 1125042) ya resuelve un usuario o todos, con
  `HORAS_PERIODO = 0` en la entrada y la sucursal por `CAST(LOCATION_ID AS VARCHAR(20))`. No se toca.
- `SPLIT_STRING(P_STRING, P_SPLITTER) → PART` es el estándar de la base para separar listas.
- `PROC_GET_USUARIOS_ACTIVOS` define "activo" como `FECHA_BAJA IS NULL OR FECHA_BAJA >= 'TODAY'`, pero
  devuelve `CLAVE_ACCESO`.
- Modelo de filtro múltiple: [JK3] Listado de Movimientos de Cheques (100841332), `gridBancos`
  (SELGRID, `MULTISELECCION` 1) con `FuncionesGrillas.modoMultiseleccion(true, "gridBancos")` en
  `onLoad` y `FuncionesGrillas.obtenerDatosSeleccionados("gridBancos")` al procesar. Ese formulario
  manda cada código a una tabla temporal en loop; acá se descarta ese patrón (ver D3).
- Firebird 3.0.13 (identificadores ≤ 31 caracteres).

## Goals / Non-Goals

**Goals:**
- Un listado que use el índice `IDX_REGISTRO_HORARIOZ` cuando se piden usuarios puntuales.
- Una sola llamada al webservice por búsqueda.

**Non-Goals:**
- Paginación o límite de filas en el listado (el rango lo acota el usuario).
- Exportación propia: se usa la que traiga la SELGRID; si no trae, no se agrega en este change.

## Decisions

**D1. Fechas como `DATE` y día completo resuelto en el SP.** `P_FECHA_DESDE`/`P_FECHA_HASTA` son
`DATE` y el filtro es `R.FECHA >= :P_FECHA_DESDE AND R.FECHA < DATEADD(1 DAY TO :P_FECHA_HASTA)`.
Alternativa (la de la tarea): `TIMESTAMP` con `'... 23:59:59'` armado en el JS. Se descarta por la
convención JK3 (el límite superior de un rango `DATE` contra un `TIMESTAMP` lo resuelve el SP) y
porque el `<` del día siguiente incluye también fracciones de segundo después de 23:59:59.

**D2. Dos ramas en el SP.** Lista vacía: un `FOR SELECT` por rango de fechas (`ORDER BY
R.COD_USUARIO, R.FECHA`). Con lista: `FOR SELECT DISTINCT CAST(TRIM(S.PART) AS INTEGER) FROM
SPLIT_STRING(:P_LISTA_USUARIOS, ',') S WHERE TRIM(S.PART) SIMILAR TO '[0-9]{1,9}' ORDER BY 1` y,
dentro, un `FOR SELECT` por usuario (`R.COD_USUARIO = :V_COD_USUARIO AND R.FECHA ...`), que usa
`IDX_REGISTRO_HORARIOZ`. `DISTINCT` evita duplicar marcaciones si un código se repite; `{1,9}` evita
el desbordamiento de `INTEGER`; el `INNER JOIN USUARIOS` descarta los inexistentes. Alternativa
descartada: `',' || LISTA || ',' CONTAINING ...` del borrador (falla con espacios y no usa índice).

**D3. Lista de usuarios como texto, no tabla temporal.** El JS arma
`obtenerDatosSeleccionados("gridUsuarios").map(f => f.COD_USUARIO).join(",")` y hace una sola
llamada. Alternativa descartada: el patrón de 100841332 (`PROC_INSERT_TABLA_TEMP_FILTRO` en loop),
prohibido por la convención de llamadas en bloque. `VARCHAR(2000)` alcanza para ~200 usuarios de 9
dígitos.

**D4. Contrato `RESULTADO`/`MENSAJE_ERROR` en ambos SP.** Los invoca la app directamente. Parámetros
inválidos → una fila con `RESULTADO = 0`; sin marcaciones → cero filas (caso válido, el JS lo
informa). Mismo esquema que `PROC_LIST_CONFIG_X_COD_EXTERNO`.

**D5. SP propio para la lista de usuarios.** `PROC_LIST_USUARIOS_CTRL_HORARIO` (31 caracteres)
devuelve solo `COD_USUARIO`, `ALIAS`, `NOMBRE`. Alternativa descartada: `PROC_GET_USUARIOS_ACTIVOS`
(expone `CLAVE_ACCESO` y no filtra por `REQUIERE_CONTROL_HORARIO`). Criterio de activo copiado de
ese SP (`FECHA_BAJA` NULL o futura); la tarea decía "sin FECHA_BAJA": la diferencia es solo para
bajas programadas a futuro, que siguen marcando hasta esa fecha.

**D6. Webservices con el nombre del SP.** `crear_webservice_desde_procedure` crea
`PROC_LIST_HORARIOS_USUARIOS` y `PROC_LIST_USUARIOS_CTRL_HORARIO` y los linkea al formulario. La
tarea pedía `WS_PROC_LIST_HORARIOS_USUARIOS` con categoría 1000; la convención vigente es el nombre
del SP sin prefijo. Si la tool no los deja en categoría JKMTWEB3, se ajusta con
`modificar_webservice`.

**D7. Reutilizar "Informe Horarios Empleados" (1125015039) en vez de crear un formulario.** Ya tiene
`fecha_desde`/`fecha_hasta` (INPUT DATE2), `btn_listar` (con evento click `BTN_LISTAR_CLICK`) y la
SELGRID `info_horarios_empleados`, alimentados por `CONSULTA_HORARIOS`. Alternativa descartada: el
formulario nuevo `abm/consulta_horarios_usuarios` de la primera versión de este change (duplicaba un
informe que ya existe). Cambios:

```
Fila de filtros (raíz):
  fecha_desde (col-md-2), fecha_hasta (col-md-2)  INPUT DATE2 (se conservan)
  txtUsuarios        INPUT TEXT "Usuarios", solo lectura (col-md-4, nuevo): "Todos" o "A, B, C … (+N)"
  btnBuscarUsuarios  BUTTON "Buscar", CLASE fa fa-search (col-md-2, nuevo) -> abre modalUsuarios
  btn_listar         BUTTON (col-md-2, se conserva, evento existente reescrito)
modalUsuarios      MODAL (33) "Seleccionar usuarios" (col-md-12, nuevo; modelo modalAlicuotas de 1002011537)
  chkSoloConControl  INPUT CHECK "Solo usuarios con control" (col-md-12, mover_control desde la raíz)
  gridUsuarios       SELGRID MULTISELECCION (col-md-12, mover_control desde la raíz)
                     cols: COD_USUARIO "Código" (INPUT INT, clave primaria), ALIAS "Usuario"
  btnTodosUsuarios   BUTTON "Todos" (col-md-6, nuevo)
  btnAceptarUsuarios BUTTON "Aceptar" (col-md-6, nuevo)
usuarios (SELECT AJAX, 11250199), todos_usuarios (CHECK, 11250200) -> eliminados
info_horarios_empleados SELGRID:
  LEGAJO -> COD_USUARIO "Legajo" (modificar_columna_grilla), NOMBRE, ACCION, FECHA_HORA (se conservan)
  HORAS_PERIODO + CLASE jk_Numero, PERIODO (se conservan)
  FECHA, HORA -> eliminar_columna_grilla (repiten FECHA_HORA; el SP nuevo no las devuelve)
  + SUCURSAL "Sucursal", FRANJA_HORARIA "Franja", TIPO_MARCACION "Tipo marcación" (antes de OBSERVACIONES)
  OBSERVACIONES (se conserva, queda última)
```

`usuarios` y `todos_usuarios` no tienen eventos propios, así que eliminarlos no deja eventos
huérfanos (no hay tool para borrar eventos). `CONSULTA_HORARIOS` queda linkeado en
`dependencias.json` aunque el formulario deje de usarlo: no hay tool para deslinkear y no molesta.

**D8. Selección de usuarios en un modal, no en la pantalla principal.** La primera versión dejaba
`gridUsuarios` y el check a la vista. Se pasaron a un MODAL por pedido del desarrollador (estética):
la pantalla queda en una sola fila de filtros. Alternativa descartada: un browser
(`BrowsersJKMT.Iniciar` con multiselección), que no admite el check "Solo usuarios con control" dentro
del modal. Criterios:
- La selección aceptada se guarda en variables de `FORM_SCRIPTS` (`usuariosElegidos`: códigos y
  alias) y no se lee de la grilla al listar: cerrar con la × no cambia lo aceptado.
- `gridUsuarios` se carga la primera vez que se abre el modal, después de mostrarlo
  (`shown.bs.modal`), para que DataTables calcule los anchos con el contenedor visible. Al reabrir no
  se recarga: conserva lo marcado.
- Texto: hasta 3 alias separados por `, `; con más, los 3 primeros + ` … (+N)`.
- "Todos" usa `FuncionesGrillas.seleccionarNinguno("gridUsuarios")`.
- Las claves marcadas salen de `FuncionesGrillas.seleccionado("gridUsuarios")` (array en
  multiselección) y los alias de `FuncionesGrillas.buscarFila`/`obtenerFila` por `COD_USUARIO`.
  `obtenerDatosSeleccionados` no sirve: devuelve solo la primera fila seleccionada.
- `txtUsuarios` no tiene evento click.

JS: `FORM_SCRIPTS` (existente) se reescribe completo con `inicializarFiltros`, `cargarUsuarios`,
`abrirModalUsuarios`, `aceptarUsuarios`, `seleccionarTodosUsuarios`, `textoUsuarios`, `validarFiltros`
y `listarInfoHorariosEmpleados` (se conserva el nombre que ya llama `BTN_LISTAR_CLICK`), sin la
variable global implícita `parUsuario` y con `BSAlert` en vez de `alert`. `onLoad`: fechas por
defecto con `moment().startOf('month')`/`endOf('month')`, `txtUsuarios` en `Todos`, check tildado y
`modoMultiseleccion` (sin cargar la grilla). Los eventos click de `btnBuscarUsuarios`,
`btnAceptarUsuarios` y `btnTodosUsuarios`, el change de `chkSoloConControl` y `BTN_LISTAR_CLICK` solo
llaman funciones. Fechas al webservice con `moment(valor, 'DD/MM/YYYY').format('YYYY-MM-DD')`. Se
conserva el formateo de `FECHA_HORA` a `DD/MM/YYYY HH:mm`. DOM con jQuery.

## Risks / Trade-offs

- [Rama "todos" recorre `REGISTRO_HORARIO` por fecha sin índice] → aceptable con el volumen citado
  (~82.000 filas); si crece, un índice por `FECHA` va en otra tarea.
- [`HORAS_PERIODO` mal calculado hasta la tarea 2] → el listado muestra lo grabado; se aclara en la
  verificación manual.
- [`SPLIT_STRING` es un objeto existente que se usa sin modificar] → no hay riesgo de impacto; si en
  otra base no existe, el script falla al crear el SP y se detecta en el apply.
- [Columnas `INPUT INT`/fecha de la SELGRID y exportación dependen del componente] → se verifican al
  compilar; la SELGRID no trae exportación propia (verificado en `cFuncionesGrillas.js`).
- [Una SELGRID llena se parte en tres `table.dataTable` (scroll de DataTables) y el smoke de
  Playwright falla en la del pie, sin `<th>`] → con `gridUsuarios` dentro del modal oculto y sin
  cargar al abrir, el smoke no debería verla; si igual falla, se trata como falso positivo del helper,
  fuera de este change.
- [Los eventos de 1125015039 figuran modificados el 2026-11-18 08:58, fuera de este change] → al
  montarlo, leer el código vigente de `eventos/` antes de reescribirlo y avisar si difiere de lo
  relevado (solo `listarInfoHorariosEmpleados` con `CONSULTA_HORARIOS`).
- [Quien use hoy el informe pierde el selector de un usuario] → sigue pudiendo elegir uno solo en
  `gridUsuarios`; el informe no tiene permisos cargados en AREVALO.

## Migration Plan

Scripts `CREATE OR ALTER` idempotentes en `db-scripts/informe_horarios_empleados/pendientes/`
(aplicados por `jkmate-apply` con confirmación); despliegue a otras bases por el versionado habitual
(ClienteFlutterMigraciones al archivar) y el formulario por VCS. Rollback: `DROP PROCEDURE` de ambos
(encabezado de cada script) y volver a la versión anterior del formulario por VCS.

## Open Questions

- Menú, submenú y perfiles con permiso del informe: los indica el cliente (hoy no tiene permisos en
  AREVALO); se cargan al cerrar el apply sin cambiar specs ni tareas de estructura.
