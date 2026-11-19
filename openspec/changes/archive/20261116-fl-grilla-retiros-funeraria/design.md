## Context

`abm/retirosFuneraria` (`1125813957-retirosFuneraria`) está en blanco. No es un ABM sobre
`SERVICIOS_SEPELIOS_OPERADORES` ni sobre `SERVICIO_SEPELIO` (no graba nada): es una pantalla de
consulta para el empleado logueado. Ver proposal.md para la motivación.

## Goals / Non-Goals

**Goals:**
- Resolver esta pantalla con el patrón estándar del repo para una grilla de consulta: SELGRID
  (`COD_TIPO_CONTROL` 20) llenada por webservice, no DATAGRID (GRID-01 de
  `docs/convenciones/preferencias-formularios.md`), porque el formulario no tiene `NOMBRE_TABLA`.
- Reusar el patrón de lectura de `PROC_GET_SALIDAS_FUN_DIA` (subselect `LIST()` para
  Chofer/Acompañante) en vez de reinventar el armado de esa columna.

**Non-Goals:**
- No se diseña el formulario de observaciones del retiro al que apunta el botón SERVICIO (fuera de
  alcance, confirmado con el desarrollador).
- No se diseña ningún flujo de alta/edición de retiros.

## Decisions

### Procedure nuevo: `PROC_GET_RETIROS_EMPLEADO`
- **Qué hace:** recibe `P_COD_EMPLEADO INTEGER`, devuelve una fila por `COD_SERVICIO_SEPELIO` donde
  ese empleado tiene una fila en `SERVICIOS_SEPELIOS_OPERADORES` con `OPERACION = 'Retiro Extinto'`.
  Columnas: `COD_SERVICIO_SEPELIO`, `FECHA_HORA_RETIRO`, `NOMBRE_EXTINTO`, `CHOFER_ACOMPANANTE`
  (mismo patrón `LIST()` que `VEHICULO_EMPLEADO` en `PROC_GET_SALIDAS_FUN_DIA`, pero agregando el
  rol via `FUNCIONES_OPERACIONES_SERV_SEP.DESCRIPCION`), `LUGAR_RETIRO` (`TRASLADA_DESDE`).
- **Por qué un procedure nuevo y no adaptar `PROC_GET_SALIDAS_FUN_DIA`:** ese procedure ya está en
  uso (filtra por fecha, `OPERACION = 'Traslado Destino Final'`, para otra pantalla) — cambiar su
  firma o su filtro para agregar un filtro por empleado le rompería el caso de uso actual. Un
  procedure nuevo, más chico, evita ese riesgo (sin consumidores existentes que proteger, confirmado
  con `get_dependencies`).
- **Por qué no reusar el patrón de "Sin coordinación" (segundo `SELECT` con `UNION ALL`) de
  `PROC_GET_SALIDAS_FUN_DIA`:** ese bloque lista servicios sin agendar todavía (sin
  `SERVICIOS_SEPELIOS_OPERADORES` asociado); acá el requisito es al revés, solo servicios que SÍ
  tienen un operador de "Retiro Extinto" asignado, así que ese bloque no aplica.
- **`LUGAR_RETIRO`:** se usa `SERVICIO_SEPELIO.TRASLADA_DESDE` (texto libre con la dirección del
  retiro), verificado con datos reales de DESARROLLO — es el único campo de domicilio poblado de
  forma consistente en los retiros existentes (`COD_ENTIDAD_RET_INSTAL`/`DOMICILIO_RETIRA_INSTAL`
  pertenecen al circuito de "Traslado Instalación", no al de retiro del extinto, y están siempre en
  NULL en estos casos).
- **Contrato de retorno:** sin `RESULTADO`/`MENSAJE_ERROR` — mismo patrón que
  `PROC_GET_SALIDAS_FUN_DIA` (un `FOR SELECT ... SUSPEND` de solo lectura para alimentar una grilla,
  no una operación que pueda fallar de forma significativa para el usuario).
- **Filtro por día actual (ajuste post-implementación, 2026-11-16):** agrega `S.FECHA_HORA_RETIRO
  >= CURRENT_DATE AND S.FECHA_HORA_RETIRO < CURRENT_DATE + 1`. Reemplaza la decisión original de
  abajo ("sin filtrar por fecha, a diferencia de `PROC_GET_SALIDAS_FUN_DIA`"): el desarrollador pidió
  que la grilla muestre solo los retiros coordinados para hoy, no el histórico completo. Rollback
  (versión sin filtro) en `db-scripts/retirosFuneraria/rollback/20261116-proc-get-retiros-empleado-rollback.sql`.

### Webservice y carga de la grilla
- Webservice nuevo sobre `PROC_GET_RETIROS_EMPLEADO` vía `crear_webservice_desde_procedure`
  (idempotente, linkea al formulario en la misma llamada).
- La grilla (`COD_TIPO_CONTROL` 20, SELGRID) se llena en el evento `onLoad` del formulario con
  `FuncionesGrillas.llenarGrilla`, pasando `_usuario.COD_EMPLEADO` como parámetro — sin botón
  "Buscar" ni acción del usuario, según el pedido original.

### Columna SERVICIO (botón)
- **Corregido tras probarlo en runtime** (la hipótesis original de abajo, basada solo en
  `esquema-eventos.json`, resultó incorrecta): `onPintarCelda` de columna (`COD_TIPO_EVENTO` 4000)
  nunca se ejecuta para una grilla — `cFuncionesGrillas.js` (`inicializarData`) busca
  `window[<ID_GRILLA>.toUpperCase() + "_ONPINTARCELDA"]` (una función por grilla, no por columna).
  El mecanismo real, confirmado contra `abm/encuestasConfSerFut` (columna `ACCIONES_HTML`): la
  columna lleva `EDITABLE: 1`, `MACRO: "HTMLBOX"`, `TIPO_CONTROL_HTML: "DIV"` (vía
  `modificar_columna_grilla`), lo que hace que el contenedor de la grilla quede con
  `data-EDICION_COMPLETA="1"` y renderice el `HTML_CONTROL` de la columna en cada fila. El
  `HTML_CONTROL` en sí no se puede cargar por MCP (`compilar_y_previsualizar` lo pisa por un panel
  vacío) — lo carga el desarrollador a mano en el HTMLBOX desde el IDE. El handler
  (`abrirObservacionesRetiro`, en `FORM_SCRIPTS`) recibe el botón clickeado (`this`) y resuelve la
  fila con `FuncionesGrillas.obtenerFila(idGrilla, idx)`, con `idx` leído del `data-fila` del
  `.controlembedgrid` ancestro — no hay forma de interpolar el dato de la fila directamente en el
  `HTML_CONTROL` (es una plantilla estática por columna, solo soporta `%ROW%` → índice de fila).
- La hipótesis original (ya no vigente): "la columna botón y el handler de su click se resuelven
  contra `skills/esquema-eventos.json`... el mecanismo real es `onPintarCelda`" — descartada por lo
  de arriba.
- El formulario destino del botón se deja como parámetro a completar en `tasks.md` cuando el
  desarrollador confirme cuál es (ver proposal.md - Non-Goals): la tarea de ese botón no se da por
  terminada hasta tener el nombre real del formulario de observaciones.

## Risks / Trade-offs

- [El formulario de observaciones del retiro no existe todavía o su nombre cambia] → el botón
  SERVICIO queda con un placeholder documentado en tasks.md hasta que el desarrollador lo confirme;
  no bloquea el resto de la grilla.
- [Un mismo servicio podría, en teoría, tener más de una fila con `OPERACION = 'Retiro Extinto'` y
  el mismo rol repetido] → se listan todas con `LIST()` en la columna Chofer/Acompañante, igual que
  hace `PROC_GET_SALIDAS_FUN_DIA` con `VEHICULO_EMPLEADO`; no se deduplica porque el dato real
  (varios operadores con el mismo rol) sería información válida a mostrar, no un error.
