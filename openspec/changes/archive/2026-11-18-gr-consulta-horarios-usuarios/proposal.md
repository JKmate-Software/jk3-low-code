**Tarea JKmate:** #6802 -- Control de horarios 9 - PROC_LIST_HORARIOS_USUARIOS y formulario de consulta de registros por fechas

## Why

Las marcaciones de entrada/salida (`REGISTRO_HORARIO`) se consultan hoy en "Informe Horarios
Empleados" (`abm/informe_horarios_empleados`, 1125015039) con `CONSULTA_HORARIOS`, que solo admite un
usuario o todos. Es la tarea 9 de 9 del desarrollo "Control de horarios de usuarios": hace falta
consultar uno, varios o todos los usuarios, filtrar los que tienen control de horario y ver sucursal,
franja y tipo de marcación. En vez de crear un formulario nuevo se adapta ese informe, que ya tiene
fechas, botón y grilla de resultados.

## What Changes

- **SP nuevo `PROC_LIST_HORARIOS_USUARIOS`** (`P_FECHA_DESDE DATE`, `P_FECHA_HASTA DATE`,
  `P_LISTA_USUARIOS VARCHAR(2000)`): marcaciones de `REGISTRO_HORARIO` en el rango (día completo de
  la fecha hasta), de todos los usuarios (lista vacía/NULL) o de los códigos de la lista (separada
  por coma, tolera espacios, ignora códigos inexistentes o no numéricos). Devuelve `ACCION`
  Entrada/Salida, `HORAS_PERIODO` solo en la fila de salida (0 en la entrada, mismo criterio que
  `CONSULTA_HORARIOS`), sucursal por `LOCATION_ID` ↔ `SUCURSALES.LEGAJO_EXTERNO`, `FRANJA_HORARIA`,
  `TIPO_MARCACION` y `OBSERVACIONES`, ordenado por usuario y fecha/hora, con el contrato
  `RESULTADO`/`MENSAJE_ERROR` (fechas vacías o desde > hasta → una fila con `RESULTADO = 0`).
- **SP nuevo `PROC_LIST_USUARIOS_CTRL_HORARIO`** (`P_SOLO_CON_CONTROL SMALLINT`): usuarios activos
  (`FECHA_BAJA` nula o futura, mismo criterio que `PROC_GET_USUARIOS_ACTIVOS`) con `COD_USUARIO`,
  `ALIAS` y `NOMBRE`; con `P_SOLO_CON_CONTROL = 1`, solo los que tienen
  `REQUIERE_CONTROL_HORARIO = 1`. No se reutiliza `PROC_GET_USUARIOS_ACTIVOS` porque devuelve
  `CLAVE_ACCESO` y no filtra por el flag.
- **Webservices** `PROC_LIST_HORARIOS_USUARIOS` y `PROC_LIST_USUARIOS_CTRL_HORARIO`, con el mismo
  nombre que su SP (convención vigente; la tarea mencionaba `WS_PROC_LIST_HORARIOS_USUARIOS`).
- **Formulario existente "Informe Horarios Empleados"** (`abm/informe_horarios_empleados`,
  1125015039), en lugar de uno nuevo:
  - Se reemplazan el SELECT AJAX `usuarios` (un usuario) y el check `todos_usuarios` por el campo de
    solo lectura `txtUsuarios` ("Todos" o los alias elegidos, `A, B, C … (+N)` si son más de 3) y el
    botón `btnBuscarUsuarios`, que abre el modal `modalUsuarios` con el check `chkSoloConControl`
    "Solo usuarios con control" (tildado por defecto), la SELGRID `gridUsuarios` con multiselección
    (modelo `gridBancos` de 100841332) y los botones "Todos" y "Aceptar".
  - `fecha_desde`/`fecha_hasta` (INPUT DATE2, se conservan) abren con el mes actual y se validan.
  - `btn_listar` pasa a llamar a `PROC_LIST_HORARIOS_USUARIOS` en vez de `CONSULTA_HORARIOS`, con
    errores por `BSAlert` (hoy usa `alert`) y aviso cuando no hay resultados.
  - Grilla `info_horarios_empleados`: columna Legajo pasa a `COD_USUARIO`; se agregan Sucursal,
    Franja y Tipo marcación; Horas periodo con `jk_Numero`; se quitan Fecha y Hora (repiten
    Fecha/Hora y el SP nuevo no las devuelve).

## Capabilities

### New Capabilities
- `informe_horarios_empleados/consulta-marcaciones-usuarios`: consultar las marcaciones de entrada y
  salida de uno, varios o todos los usuarios entre dos fechas, con las horas de cada par.

### Modified Capabilities
_(ninguna: el formulario no tiene spec previa en `openspec/specs/`)_

## Impact

- **Formulario afectado (existente):** `JK3-ADA/Forms/1125015039-informe_horarios_empleados/`
  (`abm/informe_horarios_empleados`, módulo PERSONAL, categoría 288, sin tabla). Hoy **no está
  montado** en esta instancia: hay que tomarlo antes de implementar. Sus eventos figuran modificados
  el 2026-11-18 08:58 por otra vía: revisar el código vigente al montarlo.
- **Tools MCP:** `tomar_formulario_vcs`, `eliminar_control` (`usuarios`, `todos_usuarios`),
  `crear_control` (`chkSoloConControl`, `gridUsuarios`, `txtUsuarios`, `btnBuscarUsuarios`, `modalUsuarios`, `btnTodosUsuarios`, `btnAceptarUsuarios`), `mover_control`, `agregar_columna_grilla`,
  `modificar_columna_grilla`, `eliminar_columna_grilla`, `modificar_control` (fechas/grilla si hace
  falta), `crear_webservice_desde_procedure` (crea y linkea los dos webservices),
  `crear_evento_formulario` (`onLoad`), `crear_evento_control` (change de `chkSoloConControl`, click de los tres botones nuevos),
  edición del `.js` existente de `FORM_SCRIPTS` y `BTN_LISTAR_CLICK`, `compilar_y_previsualizar`.
- **BD:** dos procedures nuevos, sin cambios de esquema:
  - `db-scripts/informe_horarios_empleados/pendientes/PROC_LIST_HORARIOS_USUARIOS.sql`
  - `db-scripts/informe_horarios_empleados/pendientes/PROC_LIST_USUARIOS_CTRL_HORARIO.sql`
  Leen `REGISTRO_HORARIO`, `USUARIOS` (incluido `REQUIERE_CONTROL_HORARIO`, de la tarea 1),
  `SUCURSALES` y `SPLIT_STRING` (sin modificarlos). No se modifica ningún SP, webservice, browser ni
  reporte existente: no corresponde `JKMT_DONDE_SE_USA`. `CONSULTA_HORARIOS` sigue igual y queda
  linkeado al formulario aunque deje de usarse ahí.
- **Dependencias a declarar en `dependencias.json`:** webservices `PROC_LIST_HORARIOS_USUARIOS` y
  `PROC_LIST_USUARIOS_CTRL_HORARIO` (los linkea `crear_webservice_desde_procedure`).
- **Depende de:** "Control de horarios 1" (`USUARIOS.REQUIERE_CONTROL_HORARIO`, change
  `gr-usuarios-requiere-control-horario`; en AREVALO la columna ya existe) y "Control de horarios 2"
  (recálculo de `PERIODO`/`HORAS_PERIODO`: hasta entonces la consulta muestra los valores grabados).
- **Fuera de alcance:** modificar `CONSULTA_HORARIOS` o [JK3] Modificar Horarios Medicos; crear un
  formulario nuevo; alta, modificación o baja de marcaciones; reporte Stimulsoft; totales por usuario
  o liquidación de horas.
