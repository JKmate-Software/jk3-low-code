# panel-visual-progreso Specification

## Purpose

Define el layout visual del panel "Mis Manuales" (control `htmlMisManuales` del formulario
`1125813953-misManuales`): cómo se presenta el progreso general, el próximo manual a leer, y el
listado agrupado de manuales/módulos/ayudas, sin alterar cómo se calculan esos datos.

## Requirements

### Requirement: Tarjeta de progreso general con anillo y contadores
El control `htmlMisManuales` SHALL mostrar, arriba del listado, una tarjeta de progreso general
con un anillo circular cuyo porcentaje relleno sea el promedio de completitud de todos los
manuales del usuario, mostrando ese porcentaje numérico en el centro del anillo. Junto al anillo
SHALL mostrar tres contadores: cantidad de manuales completados, cantidad de manuales
pendientes, y cantidad de módulos asignados al usuario.

#### Scenario: Progreso general recalculado con los datos de PROC_GET_MANUALES_USUARIO
- **WHEN** `WebserviceJKMT.Ejecutar("PROC_GET_MANUALES_USUARIO", ...)` devuelve filas con al
  menos un manual completo (`PORC_MANUAL = 100`) y al menos un manual pendiente
  (`PORC_MANUAL < 100`)
- **THEN** la tarjeta de progreso general muestra el anillo con el porcentaje promedio
  correspondiente y los contadores de completados/pendientes reflejan esas cantidades

### Requirement: Tarjeta "Seguí por acá" con el próximo manual pendiente
Cuando exista al menos un manual con `PORC_MANUAL < 100`, el control `htmlMisManuales` SHALL
mostrar una tarjeta "Seguí por acá" con el nombre del primer manual pendiente (según el orden
que ya devuelve `PROC_GET_MANUALES_USUARIO`), su módulo y la cantidad de ayudas que lo componen.
Esta tarjeta SHALL incluir los textos "Abrir manual" y "Marcar como leído" como elementos
puramente visuales — sin ningún manejador de click ni acción asociada. Cuando no exista ningún
manual pendiente, esta tarjeta NO SHALL mostrarse.

#### Scenario: Usuario con manuales pendientes ve la tarjeta de continuación
- **WHEN** el usuario tiene al menos un manual con `PORC_MANUAL < 100`
- **THEN** ve la tarjeta "Seguí por acá" con el nombre de ese manual y los textos "Abrir
  manual"/"Marcar como leído", y hacer click sobre ellos no dispara ninguna acción

#### Scenario: Usuario con todos los manuales completos no ve la tarjeta de continuación
- **WHEN** todos los manuales del usuario tienen `PORC_MANUAL = 100`
- **THEN** la tarjeta "Seguí por acá" no se muestra

### Requirement: Fila de filtros visuales sin funcionalidad de filtrado
El control `htmlMisManuales` SHALL mostrar una fila de filtros con las etiquetas "Todos",
"Pendientes (n)" y "Completados (n)" (donde `n` es la cantidad real de manuales pendientes o
completados calculada a partir de `PROC_GET_MANUALES_USUARIO`). Estos filtros SHALL ser
puramente visuales: hacer click sobre cualquiera de ellos NO SHALL ocultar ni reordenar ningún
manual del listado.

#### Scenario: Los contadores de los filtros reflejan los datos reales
- **WHEN** el usuario tiene 3 manuales pendientes y 1 completado
- **THEN** la fila de filtros muestra "Pendientes (3)" y "Completados (1)", y el listado
  completo sigue visible sin importar cuál filtro se clickee

### Requirement: Listado agrupado por manual, módulo y ayuda con indicadores de estado
El control `htmlMisManuales` SHALL reemplazar el listado de cards simples actual por un listado
agrupado en tres niveles: por cada manual (`COD_MANUAL`/`NOMBRE_MANUAL`), un encabezado con
avatar de iniciales y una barra de progreso con el `PORC_MANUAL`; dentro, por cada módulo
(`COD_MODULO`/`NOMBRE_MODULO`), su nombre y el `PORC_MODULO`; dentro de cada módulo, cada ayuda
(`COD_AYUDA_ASISTIDA_JK3`/`NOMBRE_AYUDA`) SHALL mostrarse con un badge de estado
("Completada" si `COMPLETADO = 1`, "Pendiente" en caso contrario) con colores distintos para
cada estado, y el texto de acción "Abrir" (ayuda pendiente) o "Repasar" (ayuda completada). Al
hacer click sobre ese texto de acción, el sistema SHALL disparar la ejecución de la ayuda
asistida real correspondiente a `COD_AYUDA_ASISTIDA_JK3` -- la misma experiencia que tiene el
usuario cuando corre esa ayuda asistida desde el formulario/proceso original. El resto de la
fila de ayuda (fuera del texto de acción) sigue sin ninguna acción real asociada.

#### Scenario: Ayuda completada se distingue visualmente de una pendiente
- **WHEN** una ayuda tiene `COMPLETADO = 1` en la respuesta de `PROC_GET_MANUALES_USUARIO`
- **THEN** se muestra con badge "Completada" y el texto de acción "Repasar", con un color
  distinto al de una ayuda con `COMPLETADO = 0` (que muestra badge "Pendiente" y texto "Abrir")

#### Scenario: Click en el texto de acción abre la ayuda asistida real
- **WHEN** el usuario hace click en el texto "Abrir" de una ayuda pendiente, o "Repasar" de una
  ayuda completada
- **THEN** el sistema ejecuta la ayuda asistida real correspondiente al `COD_AYUDA_ASISTIDA_JK3`
  de esa fila, con la misma experiencia que tiene el usuario al correrla desde el
  formulario/proceso original

#### Scenario: Click sobre una fila de ayuda no navega a ningún lado
- **WHEN** el usuario hace click sobre una fila de ayuda del listado, fuera del texto de acción
  "Abrir"/"Repasar" (por ejemplo, sobre el título, el badge de estado o el círculo)
- **THEN** no se dispara ninguna navegación, apertura de ayuda asistida, ni llamada a
  `WebserviceJKMT.Ejecutar("PROC_INS_PROGRESO_AYUDA", ...)` -- el comportamiento no interactivo
  del resto de la fila se mantiene igual

### Requirement: Cards de manual colapsables, con los completos colapsados por defecto
Cada card de manual del listado SHALL ser colapsable: un click en su encabezado SHALL
alternar la visibilidad de su contenido (módulos y ayudas), sin afectar el resto de los
manuales. Al renderizar el listado, un manual con `PORC_MANUAL = 100` SHALL empezar
colapsado (para no ocupar espacio de pantalla con contenido ya completado); un manual con
`PORC_MANUAL < 100` SHALL empezar expandido.

#### Scenario: Manual completo empieza colapsado
- **WHEN** el listado se renderiza y un manual tiene `PORC_MANUAL = 100`
- **THEN** su card se muestra colapsada (sin sus módulos/ayudas visibles) hasta que el
  usuario haga click en su encabezado

#### Scenario: Manual pendiente empieza expandido
- **WHEN** el listado se renderiza y un manual tiene `PORC_MANUAL < 100`
- **THEN** su card se muestra expandida, con sus módulos y ayudas visibles

#### Scenario: Click en el encabezado alterna colapsado/expandido
- **WHEN** el usuario hace click en el encabezado de la card de un manual
- **THEN** esa card alterna entre colapsada y expandida, sin afectar la visibilidad de
  las demás cards de manual
