## MODIFIED Requirements

### Requirement: Panel "Horas por semana"
El formulario SHALL mostrar, en una columna `col-md-7`, un panel titulado "Horas por semana" con un
gráfico de barras apiladas Chart.js de 8 semanas de datos reales (verde = atención de tickets, azul
= tareas del backlog), calculados en base a la agenda del desarrollador seleccionado, una leyenda
con los dots de color correspondientes, y el texto auxiliar "últimas 8 semanas". La etiqueta del
eje X correspondiente a la semana actual SHALL mostrarse en negrita para diferenciarla del resto.
Al cambiar el desarrollador seleccionado en `COMBO_DESARROLLADOR`, el gráfico SHALL recalcularse
con los datos reales de ese desarrollador.

#### Scenario: Render del gráfico de horas por semana
- **WHEN** el formulario termina de cargar
- **THEN** el panel "Horas por semana" invoca `WebserviceJKMT.Ejecutar()` para obtener las horas
  reales de agenda del desarrollador actual y renderiza un gráfico Chart.js de barras apiladas con
  8 semanas de datos reales y su leyenda de dos colores

#### Scenario: Semana actual resaltada
- **WHEN** el gráfico de "Horas por semana" se renderiza
- **THEN** la etiqueta del eje X correspondiente a la semana actual se muestra en negrita, a
  diferencia de las etiquetas de las demás semanas

#### Scenario: Cambio de desarrollador recalcula el gráfico
- **WHEN** el usuario (con `_usuario.ES_ADMIN = 1`) cambia el valor de `COMBO_DESARROLLADOR`
- **THEN** el panel "Horas por semana" vuelve a invocar `WebserviceJKMT.Ejecutar()` y renderiza el
  gráfico con las horas reales del desarrollador recién seleccionado

### Requirement: Sin conexión a datos reales en este alcance
Ningún control del formulario SHALL invocar `WebserviceJKMT.Ejecutar()`, `WebapiJKMT.llamada()`, ni
ningún procedure o webservice nuevo para poblar stat cards u otros paneles, **con la excepción del
panel "Horas por semana"**, que SHALL obtener sus datos reales mediante `WebserviceJKMT.Ejecutar()`.
Toda la demás información mostrada (stat cards, "En que se fue el tiempo", "Tickets donde es
responsable", "Sus tareas del backlog", "Cumplimiento") SHALL seguir proviniendo de datos
hardcodeados en el JavaScript/HTML del formulario.

#### Scenario: Ningún panel llama a un webservice
- **WHEN** se inspecciona el código de los eventos del formulario
- **THEN** la única llamada a `WebserviceJKMT.Ejecutar()` asociada a los paneles del formulario es
  la que alimenta el panel "Horas por semana"; ningún otro panel invoca
  `WebserviceJKMT.Ejecutar()` ni `WebapiJKMT.llamada()`
