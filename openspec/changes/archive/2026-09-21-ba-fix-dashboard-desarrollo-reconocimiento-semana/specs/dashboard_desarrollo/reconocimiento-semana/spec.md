## Purpose

Que el bloque "Reconocimiento de la semana" de `abm/dashboardDesarrollo` (banner
`HTMLBOX_RECONOCIMIENTO_SEMANA`) muestre los 3 reconocimientos del equipo con datos reales y en un
tiempo de carga comparable al resto del dashboard, en vez de quedar deshabilitado por un webservice
que no responde en tiempo razonable o por un sub-bloque sin datos.

## ADDED Requirements

### Requirement: El webservice de reconocimiento carga en tiempo comparable al resto del dashboard
El webservice `PROC_GET_DASH_DES_RECONOC` (`COD_METODO_WEBSERVICE` 1704240), invocado desde el
`FORM_ONLOAD` de `abm/dashboardDesarrollo`, SHALL responder en un tiempo comparable al de los otros 5
webservices del mismo dashboard (`PROC_GET_DASH_DES_RESUMEN`, `PROC_GET_DASH_DES_TENDENCIA`,
`PROC_GET_DASH_DES_TIEMPO_RES`, `PROC_GET_DASH_DES_BACKLOG`, `PROC_GET_DASH_DES_CALIDAD`), no varios
segundos por encima.

#### Scenario: El dashboard carga el bloque de reconocimiento sin demora anómala
- **WHEN** un usuario abre `abm/dashboardDesarrollo` y el `FORM_ONLOAD` dispara las 6 llamadas a
  `WebserviceJKMT.Ejecutar`
- **THEN** la respuesta de `PROC_GET_DASH_DES_RECONOC` llega en un tiempo del mismo orden que la de
  los otros 5 webservices del dashboard, sin que el bloque "Reconocimiento de la semana" quede
  visiblemente atrasado respecto del resto

### Requirement: Los 3 sub-bloques de reconocimiento muestran datos reales
El bloque `HTMLBOX_RECONOCIMIENTO_SEMANA` SHALL mostrar datos reales, no vacíos ni placeholders, para
sus 3 sub-bloques: "Mejor Desarrollador" (`MEJOR_DEV_*`), "Destrabó el más viejo" (`TICKET_VIEJO_*`) y
"Racha sin reaperturas" (`RACHA_DIAS_SIN_REAPERTURAS`), cuando existan datos reales que lo justifiquen
en el período evaluado (últimos 7 días).

#### Scenario: Los 3 sub-bloques quedan pintados con datos reales
- **WHEN** `pintarReconocimientoSemana` recibe la respuesta de `PROC_GET_DASH_DES_RECONOC` con datos
  reales de los últimos 7 días
- **THEN** los 3 sub-bloques ("Mejor Desarrollador", "Destrabó el más viejo", "Racha sin
  reaperturas") muestran esos valores, sin quedar ninguno vacío o con el placeholder del mockup

#### Scenario: Sin ticket que matchee el criterio de "destrabó el más viejo" en el período
- **WHEN** no existe ningún ticket cerrado en los últimos 7 días que cumpla el criterio de
  `TICKET_VIEJO_*` (no hay backlog viejo destrabado en el período)
- **THEN** el sub-bloque "Destrabó el más viejo" muestra un estado explícito de "sin datos en el
  período" en vez de quedar en blanco o mostrar un valor incorrecto
