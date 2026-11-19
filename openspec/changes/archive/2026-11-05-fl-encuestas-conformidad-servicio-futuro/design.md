## Context

Ver `proposal.md` - Why. `SERVICIO_SEPELIO` no tiene columna `FALLECIDO` ni `FECHA_CIERRE`
propias: el nombre del fallecido vive en `EXTINTOS.APELLIDO_NOMBRE` (vía
`SERVICIOS_SEPELIOS_EXTINTOS.COD_EXTINTO`) y la fecha de cierre es
`SERVICIO_SEPELIO.FECHA_HORA_FIN_SERV` -- mismo criterio que ya usa
`PROC_GET_CALE_CIERRE_FUT`/`_CRE`/`_INH` (`funeraria_calendario_cierre`) para calcular
`ESTADO_DESTINO_FINAL = 'CERRADO'`. Esa misma familia de procedures confirma el patrón de sufijo
`_FUT` para objetos específicos de la instalación de FUTURO, sin parámetro de empresa -- la
instancia ya está acotada a ese cliente.

## Goals / Non-Goals

**Goals:**
- Listado de servicios de sepelio cerrados, filtrable por rango de fecha de cierre y/o código de
  servicio puntual.
- Reusar el flujo de apertura de servicio ya existente en `funeraria_calendario_cierre`
  (`Get_Serv_Sep_Fecha` + sesión `FILTRO_SS` + `/abm/consulta_serv_sepelio`) en vez de duplicar
  lógica de navegación.

**Non-Goals:**
- No se agrega todavía ninguna condición sobre el estado de la encuesta "Conformidad del
  Servicio" (`FORMULARIO_TEMA_ITEMS_CONFIG` macro `CONFSERV` / `HIST_FORM_TEMAS_ITEMS_TEMAS`) --
  confirmado explícitamente con el desarrollador (tarea #6665): por ahora el listado es de
  servicios en general, respetando los 3 filtros; la condición de encuesta queda para un change
  posterior.
- No se modifica `PROC_GET_CALE_CIERRE_FUT` ni ningún procedure de `funeraria_calendario_cierre`.
- No se agrega un filtro/columna de empresa: la instancia ya está acotada a FUTURO (mismo criterio
  que los procedures `_FUT` existentes).

## Decisions

**Nuevo `PROC_GET_ENCUESTAS_CONF_SER_FUT` en vez de reusar `PROC_GET_CALE_CIERRE_FUT`.** Este
último trae columnas de facturación/cobertura que esta pantalla no necesita y su `WHERE` excluye
cremaciones/inhumaciones (`SE.COD_CREMACION IS NULL AND SE.COD_INHUMACION IS NULL`), una regla de
negocio propia de ese calendario que no aplica acá. Un procedure nuevo, acotado a las 4 columnas
pedidas, es más simple de mantener que forzar un procedure ajeno a un caso que no es el suyo.
Nombre verificado en 31 caracteres (límite de Firebird 3): `PROC_GET_ENCUESTAS_CONF_SER_FUT`.

**Filtro de fecha contra `FECHA_HORA_FIN_SERV` (fecha de cierre), no contra `SERVICIO_SEPELIO.FECHA`
(fecha de alta/del servicio).** El propósito del formulario es ubicar servicios ya cerrados para
seguimiento de la encuesta; filtrar por fecha de cierre es lo que tiene sentido para ese caso de
uso (un servicio puede abrirse un día y cerrarse varios después). `P_FECHA_HASTA` es `DATE`
(formato `'AAAA-MM-DD'`); el procedure le agrega internamente `23:59:59` al comparar contra la
columna `TIMESTAMP`, siguiendo la convención de `jk3-javascript-conventions` (el SP, no el JS,
resuelve el límite superior del rango).

**Botón "servicio" abre `abm/funeraria_formularios_checklist?COD_SERVICIO_SEPELIO=<código>`
directo por URL, sin webservice ni sesión.** Decisión revisada durante `jkmate-apply` (confirmada
con el desarrollador): la opción original de reutilizar `Get_Serv_Sep_Fecha` + sesión `FILTRO_SS` +
`/abm/consulta_serv_sepelio` (mismo flujo de `1125813940-funeraria_calendario_cierre`,
`servicioSepelio`/`consultarServicio`) seguía siendo válida, pero se descartó a favor de esta más
simple. También se descartó abrir directo la encuesta
(`/abm/formulario_servicio_sepelios?macro=CONFSERV&COD_SERVICIO_SEPELIO=...&COD_FORMULARIO=26&...`):
esa URL trae varios parámetros (`COD_FORM_HIST_SERV_SEP`, `COD_FORMULARIO`) cuyo origen/cálculo no
está claro todavía (probablemente requiere ejecutar otro procedure antes) -- quedaría atada y
estática sin ese análisis, fuera de alcance de este change. `Get_Serv_Sep_Fecha` queda linkeado al
formulario pero sin uso real: evaluar deslinkearlo si no se retoma esta vía.

**Sin contrato `RESULTADO`/`MENSAJE_ERROR` en `PROC_GET_ENCUESTAS_CONF_SER_FUT`.** Es un listado
de solo lectura invocado directo por el webservice del grid, mismo caso que
`PROC_GET_CALE_CIERRE_FUT` (un `FOR SELECT ... SUSPEND` que no devuelve ese contrato) -- no hay
una operación que pueda fallar más allá de la consulta en sí.

## Risks / Trade-offs

- [El alcance actual sin condición de encuesta puede confundir al usuario -- la pantalla se llama
  "Encuestas Conformidad Servicio" pero hoy lista todos los servicios cerrados] → aceptado
  explícitamente por el desarrollador (tarea #6665); queda documentado como Non-Goal a resolver en
  un change posterior.
- [`Get_Serv_Sep_Fecha` queda usado por dos formularios distintos] → sin riesgo real: es de solo
  lectura y no cambia de firma; alcanza con linkearlo también acá.

## Migration Plan

1. `CREATE PROCEDURE PROC_GET_ENCUESTAS_CONF_SER_FUT` (único script de BD, sin dependencias de
   otro paso -- no toca filas existentes, no hace falta rollback).
2. Alta del formulario `abm/encuestas_conf_ser_fut` y sus controles (ver `tasks.md`).
3. Alta/link de webservices: `PROC_GET_ENCUESTAS_CONF_SER_FUT` (nuevo) y `Get_Serv_Sep_Fecha`
   (existente, solo linkear).
4. Eventos: buscar (llena la grilla) y botón "servicio" por fila (reusa el flujo de
   `funeraria_calendario_cierre`).
