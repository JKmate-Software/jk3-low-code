## MODIFIED Requirements

### Requirement: Panel "Tickets donde es responsable"
El formulario SHALL mostrar un panel titulado "Tickets donde es responsable" con el texto auxiliar
"X abiertos hoy", y, en su cuerpo, los valores reales del desarrollador seleccionado para "Esperan
su respuesta", "Con tarea en curso", "Esperan al cliente" y "Tiempo promedio de primera respuesta"
(este último con comparativo contra el promedio histórico del desarrollador), obtenidos invocando
`WebserviceJKMT.Ejecutar()` sobre el webservice del stored procedure cuyo nombre termina en
`_DASH_X_DES` (recibe `cod_desarrollador`/`cod_usuario` como parámetro). Al cambiar el desarrollador
seleccionado en `COMBO_DESARROLLADOR`, el panel SHALL recalcularse con los datos reales de ese
desarrollador.

Las 3 stat-cards de este panel ("Esperan su respuesta", "Con tarea en curso", "Esperan al cliente")
SHALL obtener su color mediante `data-stat-metrica` + `COLORES_METRICA_STATCARD` /
`aplicarColoresStatCardsDesdeDataAttrs()` (mismo mecanismo centralizado que las stat-cards de
`HTMLBOX_STAT_CARDS_RESUMEN`), en vez de un estilo `border-top` inline.

#### Scenario: Render del panel de tickets responsable
- **WHEN** el formulario termina de cargar
- **THEN** se invoca `WebserviceJKMT.Ejecutar()` sobre el webservice `*_DASH_X_DES` con el
  `cod_desarrollador`/`cod_usuario` preseleccionado, y el panel "Tickets donde es responsable"
  muestra los 4 indicadores (abiertos hoy, esperan su respuesta, con tarea en curso, esperan al
  cliente, tiempo promedio de primera respuesta y su comparativo) con los valores reales devueltos

#### Scenario: Cambio de desarrollador recalcula el panel
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Tickets donde es responsable" vuelve a invocar `WebserviceJKMT.Ejecutar()` sobre
  `*_DASH_X_DES` y repinta sus indicadores con los valores reales del desarrollador recién
  seleccionado

#### Scenario: Color de las stat-cards vía mecanismo centralizado
- **WHEN** el panel "Tickets donde es responsable" se renderiza
- **THEN** cada una de sus 3 stat-cards obtiene su color mediante `data-stat-metrica` +
  `aplicarColoresStatCardsDesdeDataAttrs()`, sin ningún `style="border-top: ..."` inline en el HTML

### Requirement: Sin conexión a datos reales en este alcance
Ningún control del formulario SHALL invocar `WebserviceJKMT.Ejecutar()`, `WebapiJKMT.llamada()`, ni
ningún procedure o webservice nuevo para poblar los paneles "Sus tareas del backlog" y
"Cumplimiento", **con la excepción de los paneles "Horas por semana", "En que se fue el tiempo" y
"Tickets donde es responsable"** y de las stat cards de `HTMLBOX_STAT_CARDS_RESUMEN`, que SHALL
obtener sus datos reales mediante `WebserviceJKMT.Ejecutar()` (ver Requirements "Panel Horas por
semana", "Panel \"En que se fue el tiempo\"", "Panel \"Tickets donde es responsable\"" y "Stat cards
de resumen"). Toda la demás información mostrada ("Sus tareas del backlog", "Cumplimiento") SHALL
seguir proviniendo de datos hardcodeados en el JavaScript/HTML del formulario.

#### Scenario: Ningún panel llama a un webservice
- **WHEN** se inspecciona el código de los eventos del formulario
- **THEN** las únicas llamadas a `WebserviceJKMT.Ejecutar()` asociadas a los paneles del formulario
  son las que alimentan el panel "Horas por semana", el panel "En que se fue el tiempo", el panel
  "Tickets donde es responsable" y las stat cards de `HTMLBOX_STAT_CARDS_RESUMEN`; ningún otro panel
  invoca `WebserviceJKMT.Ejecutar()` ni `WebapiJKMT.llamada()`
