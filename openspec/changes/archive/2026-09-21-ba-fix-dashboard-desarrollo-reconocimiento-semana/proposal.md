**Tarea JKmate:** #6049 -- Investigar cuelgue del webservice PROC_GET_DASH_DES_RECONOC (Reconocimiento de la semana)

## Why

El bloque "Reconocimiento de la semana" de `abm/dashboardDesarrollo` no funciona en la práctica: el
sub-bloque "Destrabó el más viejo" no trae datos, y el webservice que alimenta todo el bloque
(`PROC_GET_DASH_DES_RECONOC`) tarda más de 30 segundos en responder -- muy por encima de los otros 5
webservices del mismo dashboard, que cargan bien y rápido.

La tarea #6049, tal como quedó redactada, da por cerrado el problema de datos ("Mejor Desarrollador"/
"Destrabó el más viejo"/"Racha sin reaperturas" confirmados correctos vía `query_database`) y acota
el alcance a un único bug de la capa de transporte del motor de webservices (cuelgue indefinido,
nunca resuelve). El desarrollador que retoma la tarea corrige ese diagnóstico: "Mejor Desarrollador" y
"Racha sin reaperturas" sí funcionan, pero "Destrabó el más viejo" **no** trae datos, y la demora real
observada es de +30 segundos (no un cuelgue eterno). Este change reabre la investigación con ese
diagnóstico corregido como punto de partida, en vez de asumir que el único problema es el motor de
webservices.

## What Changes

- Diagnosticar por qué `TICKET_VIEJO_*` (sub-bloque "Destrabó el más viejo") no devuelve datos reales
  al usuario final, pese a que el SP `PROC_GET_DASH_DES_RECONOC` corrió bien vía `query_database` en
  la investigación previa -- puede ser un problema de datos/condición de filtro (no hay ningún ticket
  que matchee el criterio en el período real), un problema de mapeo en el JS que pinta el bloque, o
  ambos.
- Diagnosticar y corregir la demora de +30 segundos del webservice `PROC_GET_DASH_DES_RECONOC`
  (`COD_METODO_WEBSERVICE` 1704240) -- la investigación previa (tarea #6049) descartó causas de
  datos/SQL/NULL y quedó sin acceso a logs del motor de webservices; este change retoma esa
  investigación desde la capa de transporte/servidor.
- Corregir el SP y/o el JS de pintado según lo que confirme el diagnóstico anterior. La llamada a
  `PROC_GET_DASH_DES_RECONOC` en `FORM_ONLOAD` ya está activa (no hace falta reactivarla, a
  diferencia de lo que registraba la investigación previa) -- ver `design.md` para el detalle.

## Capabilities

### New Capabilities
- `dashboard_desarrollo/reconocimiento-semana`: comportamiento esperado del bloque "Reconocimiento de
  la semana" (los 3 sub-bloques con datos reales, tiempo de carga comparable al resto del dashboard).

### Modified Capabilities
(ninguna -- `dashboard_desarrollo/dashboard-estadisticas-equipo` todavía no está sincronizada a
`openspec/specs/` porque el change que la introdujo, `ba-dashboard-desarrollo-estadisticas-equipo`,
sigue abierto; este change no depende de esa sincronización y define su propia capability acotada al
bloque puntual que hay que corregir)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421184-dashboardDesarrollo/` --
  `eventos/170421184-FORM_ONLOAD.js` (reactivar la llamada a `PROC_GET_DASH_DES_RECONOC`) y
  `eventos/170421184-FORM_SCRIPTS.js` (`pintarReconocimientoSemana`, ya escrita, revisar si necesita
  ajustes según el diagnóstico).
- **Tools MCP**: edición directa del `.js` de eventos ya existentes (no hace falta
  `crear_evento_formulario`, el evento ya existe); `compilar_y_previsualizar` después de cualquier
  cambio de JS. Si el diagnóstico requiere resincronizar el webservice, `crear_webservice_desde_procedure`
  (reutilizado, ya se probó una vez sin éxito en la investigación previa).
- **Cambios de BD**: posible `ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC` si el diagnóstico confirma un
  bug de datos en `TICKET_VIEJO_*` -- el script va en
  `db-scripts/dashboardDesarrollo/pendientes/` (ver tasks.md), no se ejecuta directo. Si el bug
  resulta ser puramente de la capa de transporte del motor de webservices, puede no requerir ningún
  cambio de BD.
- **Impacto en consumidores existentes (`JKMT_DONDE_SE_USA`)**: corrido con `query_database` ya
  disponible -- `SELECT * FROM JKMT_DONDE_SE_USA('PROC_GET_DASH_DES_RECONOC', NULL, NULL, NULL)`
  devuelve un único consumidor: `abm/dashboardDesarrollo`, evento `FORM_ONLOAD` (aparece también como
  `FORM_onLoad` y sin `NOMBRE_FUNCION`, mismas 3 filas referidas al mismo link
  proceso/webservice). **Riesgo: bajo** -- ningún otro formulario, browser ni reporte consume este
  webservice, así que un `ALTER PROCEDURE` sobre `PROC_GET_DASH_DES_RECONOC` no afecta a otros
  consumidores.
- **Dependencias**: sin cambios -- el webservice `PROC_GET_DASH_DES_RECONOC` (1704240) ya está
  linkeado a `abm/dashboardDesarrollo` en `dependencias/dependencias.json` desde el change anterior.
