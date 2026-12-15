## MODIFIED Requirements

### Requirement: Panel "En que se fue el tiempo"
El formulario SHALL mostrar, en una columna `col-md-5`, un panel titulado "En que se fue el tiempo"
con el texto auxiliar "por tipo de tarea, últimos 30 días", una barra horizontal segmentada de 0 a
100% por categoría, y una lista de detalle con una fila por categoría mostrando horas y porcentaje,
con los valores reales del desarrollador seleccionado por tipo de tarea (`TIPO_ASIGNACION_JK3`),
obtenidos invocando `WebserviceJKMT.Ejecutar()` sobre el webservice del stored procedure cuyo
nombre termina en `_DASH_X_DES` (recibe `P_COD_USUARIO` como parámetro). El procedure SHALL
devolver una fila por cada tipo de tarea existente en `TIPO_ASIGNACION_JK3`, incluyendo los que no
tengan horas cargadas para ese desarrollador en los últimos 30 días (horas = 0 en ese caso). El
porcentaje de cada categoría SHALL calcularse en el cliente (JavaScript), en base a las horas
devueltas por el procedure, nunca hardcodeado ni precalculado en el servidor. Al cambiar el
desarrollador seleccionado en `COMBO_DESARROLLADOR`, el panel SHALL recalcularse con los datos
reales de ese desarrollador. El control `HTMLBOX_EN_QUE_SE_FUE_EL_TIEMPO` SHALL tener la clase
Bootstrap `pt-2` aplicada.

#### Scenario: Render del detalle de tiempo por categoría
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice `*_DASH_X_DES` con el
  `P_COD_USUARIO` preseleccionado, y el panel "En que se fue el tiempo" muestra la barra segmentada
  0-100% y la lista de detalle con las horas reales y los porcentajes calculados en el cliente para
  cada tipo de tarea de `TIPO_ASIGNACION_JK3`

#### Scenario: Tipo de tarea sin horas cargadas igual aparece
- **WHEN** el stored procedure `*_DASH_X_DES` calcula las horas por tipo de tarea para un
  desarrollador que no tiene horas cargadas en un tipo determinado (por ejemplo "UX/UI") en los
  últimos 30 días
- **THEN** ese tipo de tarea igual aparece en la respuesta del procedure y en el panel, con 0 horas
  y 0%

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "En que se fue el tiempo" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `*_DASH_X_DES` y repinta la barra segmentada y la lista de detalle con las horas y porcentajes
  reales del desarrollador recién seleccionado

### Requirement: Sin conexión a datos reales en este alcance
Ningún control del formulario SHALL invocar `WebserviceJKMT.Ejecutar()`, `WebapiJKMT.llamada()`, ni
ningún procedure o webservice nuevo para poblar los paneles "Tickets donde es responsable", "Sus
tareas del backlog" y "Cumplimiento", **con la excepción de los paneles "Horas por semana" y "En
que se fue el tiempo"** y de las stat cards de `HTMLBOX_STAT_CARDS_RESUMEN`, que SHALL obtener sus
datos reales mediante `WebserviceJKMT.Ejecutar()` (ver Requirements "Panel Horas por semana",
"Panel \"En que se fue el tiempo\"" y "Stat cards de resumen"). Toda la demás información mostrada
("Tickets donde es responsable", "Sus tareas del backlog", "Cumplimiento") SHALL seguir
proviniendo de datos hardcodeados en el JavaScript/HTML del formulario.

#### Scenario: Ningún panel llama a un webservice
- **WHEN** se inspecciona el código de los eventos del formulario
- **THEN** las únicas llamadas a `WebserviceJKMT.Ejecutar()` asociadas a los paneles del formulario
  son las que alimentan el panel "Horas por semana", el panel "En que se fue el tiempo" y las stat
  cards de `HTMLBOX_STAT_CARDS_RESUMEN`; ningún otro panel invoca `WebserviceJKMT.Ejecutar()` ni
  `WebapiJKMT.llamada()`
