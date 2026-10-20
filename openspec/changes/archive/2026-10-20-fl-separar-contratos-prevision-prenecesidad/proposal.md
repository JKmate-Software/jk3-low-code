**Tarea JKmate:** #6398 -- Analizar separación de contratos de previsión en abm/funeraria_contratos

## Why

`/abm/funeraria_contratos` (formulario `100385092-funeraria_contratos`) muestra hoy los contratos de
prenecesidad de un servicio sepelio (vía `Get_Contrato_Ser_Sep_Prenecesidad` →
`PROC_GET_CONTRATOS_SERV_SEPELIO`, sobre `CONTRATOS`/`SERVICIOS_SEPELIOS_CONTRATOS`). Los contratos
de previsión **no viven en esa tabla** -- son filas de `CONFIG_CUOTAS_PERIODICAS`, vinculadas al
servicio vía `SERVICIO_SEPELIO_ARTICULOS` (ver `design.md`, Context), así que no hay mezcla real que
filtrar ahí: verificado con datos reales de esta instancia, `CONTRATOS.ES_PRENECESIDAD` nunca vale
`0` (solo `NULL` en 29 filas o `1` en 14921) y `SERVICIOS_SEPELIOS_CONTRATOS` tiene un único vínculo
cargado en total. Lo que falta es que los contratos de previsión tengan una visibilización propia
dentro del módulo de funeraria, ya que hoy no aparecen en ningún listado.

## What Changes

- `/abm/funeraria_contratos` **no se modifica**: su fuente de datos ya es, en los hechos, solo de
  prenecesidad -- no hay filtro que agregar ni procedure nuevo que crear para este formulario.
- Crear un formulario nuevo `funeraria_contratos_prevision` (a definir código de proceso al
  implementar) que muestre exclusivamente los contratos de previsión del servicio. La entidad real
  es `CONFIG_CUOTAS_PERIODICAS`, pero el vínculo confiable con un servicio puntual es vía
  `SERVICIO_SEPELIO_ARTICULOS.COD_CONFIGURACION` (artículos del servicio cubiertos por un plan de
  previsión), **no** vía `CONFIG_CUOTA_PER_CLIENTES.COD_SERVICIO_SEPELIO` (se comprobó con datos
  reales que ese campo pierde servicios -- un mismo contrato de previsión cubrió artículos de 3
  servicios distintos, pero ese campo solo registraba 1). El procedure huérfano
  `PROC_GET_CONTR_SS_X_SERV` filtra justamente por ese campo no confiable -- no se usa como base.
  Las acciones "ver"/"eliminar" de `funeraria_contratos` NO se reusan (están parametrizadas por
  `COD_CONTRATO`, que no aplica a previsión). Confirmado con el developer: "Ver detalle" muestra los
  artículos del servicio cubiertos por esa configuración de previsión (procedure nuevo
  `PROC_LIST_ART_X_CONTR_PREV`, ver `design.md`); "Eliminar" no se implementa.
- Agregar un ítem nuevo al menú lateral de funeraria (`PROC_GET_MENU_LAT_FUN`), condicionado a
  `TIPO_SERVICIO.CONTRATOS_PREV_UTILI = 1`, que apunte al formulario nuevo -- mismo patrón `HAB_*`
  que ya usan los ~26 ítems existentes del procedure (no se toca el ítem `HAB_CONTRATOS` actual).
- Agregar un botón nuevo al panel de acciones de `consulta_serv_sepelio` (formulario
  `1000110352-consulta_serv_sepelio`), condicionado al mismo flag `TIPO_SERVICIO.CONTRATOS_PREV_UTILI`,
  que navegue al formulario nuevo -- mismo patrón que el botón "Contratos" (`TAB_CON`) existente, que
  ya navega a `/abm/funeraria_contratos` condicionado por `TIPO_SERVICIO.PERMITE_MODIF_CONTRATOS`
  (ver `design.md`, Decisions).

Fuera de alcance de esta propuesta (según la tarea de análisis #6398): la implementación en sí queda
para una tarea de desarrollo posterior a partir de este change ya aprobado.

## Capabilities

### New Capabilities
- `funeraria_contratos_prevision/listado-contratos-prevision`: formulario nuevo que lista los
  contratos de previsión de un servicio sepelio, con acceso desde el menú lateral de funeraria
  condicionado a `TIPO_SERVICIO.CONTRATOS_PREV_UTILI`.
- `consulta_serv_sepelio/listado-contratos-sepelio`: no existe como capability todavía (la
  capability existente de este formulario, `modcliente-solo-lectura`, no cubre contratos) -- se
  especifica cómo se muestra o distingue la información de contratos de previsión ahí.

### Modified Capabilities
(ninguna -- las dos capabilities de arriba son nuevas dentro de `openspec/specs/`; `consulta_serv_sepelio`
ya existe en código sin spec previo, `funeraria_contratos_prevision` es un formulario enteramente
nuevo.)

## Impact

- **Formulario nuevo**: `funeraria_contratos_prevision` (a crear con `crear_formulario`, código de
  proceso asignado por el sistema al crear) -- controles/grilla/eventos vía tools MCP
  (`crear_control`, `crear_evento_control`, etc.), siguiendo el mismo patrón visual que
  `funeraria_contratos`.
- **Formulario afectado**: `JK3-ADA/Forms/1000110352-consulta_serv_sepelio/` -- agregar botón
  `TAB_PREV` al panel de acciones (`form.json`, HTMLBOX `CONTROL_FORM_100381406`) y su lógica de
  show/hide + navegación en `eventos/1000110352-FORM_SCRIPTS.js`, mismo patrón que `TAB_CON`.
- **Procedures/BD**: `PROC_LIST_CONTR_PREV_X_SERV` (nuevo, listado de previsión del formulario
  nuevo, `SELECT DISTINCT` desde `SERVICIO_SEPELIO_ARTICULOS` -> `CONFIG_CUOTA_PER_CLIENTES` ->
  `CONFIG_CUOTAS_PERIODICAS` -- ver query verificada con datos reales en `design.md`, Context).
  `PROC_LIST_ART_X_CONTR_PREV` (nuevo, acción "Ver detalle" del formulario nuevo -- artículos de
  `SERVICIO_SEPELIO_ARTICULOS` join `ARTICULOS` cubiertos por una fila de previsión puntual, ver
  `design.md`, Decisions/Context).
  `PROC_GET_MENU_LAT_FUN` se **modifica** (agregar ítem condicionado a `CONTRATOS_PREV_UTILI`, sin
  tocar los ítems existentes). `PROC_GET_BOTONES_X_SSEP` se **modifica** (agregar columna
  `HAB_CONTRATOS_PREVISION`, mismo flag `CONTRATOS_PREV_UTILI`, sin tocar las columnas existentes;
  script en `db-scripts/consulta_serv_sepelio/pendientes/`, ya que ese procedure es propio de ese
  formulario). `PROC_GET_CONTRATOS_SERV_SEPELIO` y `PROC_GET_CONTR_SS_X_SERV` quedan **sin
  modificar** -- no corresponde tocarlos (ver "Why"). Sin cambios de esquema (ninguna tabla nueva ni
  columna nueva) -- ver hallazgos técnicos en `design.md`. Todo script de procedure nuevo se redacta
  en el `pendientes/` del formulario que corresponda y espera confirmación explícita del
  desarrollador antes de ejecutarse.
- **Dependencias a declarar**: el webservice nuevo de previsión (`PROC_LIST_CONTR_PREV_X_SERV`)
  deberá declararse en `dependencias/dependencias.json` del formulario nuevo al implementarlo.
- **Riesgo/consumidores existentes**: `PROC_GET_MENU_LAT_FUN` no tiene consumidores detectados por
  `JKMT_DONDE_SE_USA` fuera de su propio uso como generador de menú (riesgo BAJO: solo se agrega un
  ítem nuevo, no se toca lógica existente).
