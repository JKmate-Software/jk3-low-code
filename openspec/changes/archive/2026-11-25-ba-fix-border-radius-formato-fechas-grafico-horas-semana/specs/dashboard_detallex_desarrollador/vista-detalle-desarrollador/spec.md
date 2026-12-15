## MODIFIED Requirements

### Requirement: Panel "Horas por semana"
El formulario SHALL mostrar, en una columna `col-md-7`, un panel titulado "Horas por semana" con un
gráfico de barras apiladas Chart.js de 8 semanas de datos reales (verde = atención de tickets, azul
= tareas del backlog), calculados en base a la agenda del desarrollador seleccionado, una leyenda
con los dots de color correspondientes, y el texto auxiliar "últimas 8 semanas". La etiqueta del
eje X correspondiente a la semana actual SHALL mostrarse en negrita para diferenciarla del resto.
Al cambiar el desarrollador seleccionado en `COMBO_DESARROLLADOR`, el gráfico SHALL recalcularse
con los datos reales de ese desarrollador.

El header (`.card-header`) de este panel SHALL quedar con la misma altura visual que el header del
panel "En que se fue el tiempo", sin importar si el título de alguno de los dos envuelve a más de
una línea dentro de su columna.

En cada columna del stack, el `borderRadius` SHALL aplicarse únicamente al segmento que queda
visualmente arriba — el dataset "Tareas del backlog" cuando esa columna tiene valor > 0 en ambos
datasets, o el único dataset con valor > 0 si la columna solo tiene uno de los dos — de forma que
el borde superior visual del stack quede redondeado y la unión entre ambos segmentos (cuando ambos
tienen valor) quede recta, sin redondeo. El segmento que queda abajo en una columna con ambos
valores SHALL NOT recibir `borderRadius` en su borde superior.

La etiqueta de cada columna de semana (eje X) SHALL mostrarse siempre como `"DD/MM - DD/MM"`, con
ambos extremos completos (día y mes), incluso cuando el inicio y el fin de esa semana caen dentro
del mismo mes calendario — SHALL NOT abreviarse a la forma `"DD-DD/MM"` en ese caso.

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

#### Scenario: Headers de ambos paneles quedan a la misma altura
- **WHEN** el formulario se renderiza en un viewport de escritorio (`min-width: 768px`)
- **THEN** el header de `PANEL_HORAS_POR_SEMANA` y el header de `PANEL_EN_QUE_SE_FUE_EL_TIEMPO`
  tienen la misma altura visual, aunque el título de alguno de los dos ocupe más de una línea

#### Scenario: Columna con ambas barras tiene el redondeo solo en el segmento de arriba
- **WHEN** una columna del gráfico "Horas por semana" tiene horas tanto de atención de tickets como
  de tareas del backlog (ambos datasets > 0 para esa semana)
- **THEN** el dataset "Tareas del backlog" (segmento de arriba) muestra `borderRadius` en su borde
  superior, y el dataset "Atención de tickets" (segmento de abajo) no tiene redondeo en su borde
  superior, quedando la unión entre ambos segmentos recta

#### Scenario: Columna con una sola barra mantiene el redondeo arriba
- **WHEN** una columna del gráfico "Horas por semana" tiene valor > 0 en un solo dataset (solo
  atención de tickets, o solo tareas del backlog, para esa semana)
- **THEN** esa única barra mantiene el `borderRadius` en su borde superior, como corresponde a una
  barra simple

#### Scenario: Label de semana con formato completo dentro del mismo mes
- **WHEN** el gráfico "Horas por semana" muestra una columna cuya semana (lunes a domingo) cae
  completa dentro de un mismo mes calendario
- **THEN** la etiqueta de esa columna se muestra como `"DD/MM - DD/MM"` con ambos extremos
  completos, nunca como `"DD-DD/MM"`

#### Scenario: Label de semana con formato completo cruzando de mes
- **WHEN** el gráfico "Horas por semana" muestra una columna cuya semana cruza de un mes calendario
  al siguiente
- **THEN** la etiqueta de esa columna se muestra como `"DD/MM - DD/MM"` con ambos extremos
  completos, igual que una semana dentro del mismo mes
