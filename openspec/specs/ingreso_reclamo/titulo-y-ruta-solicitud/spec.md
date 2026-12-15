# ingreso_reclamo/titulo-y-ruta-solicitud Specification

## Purpose

Deja en claro, al llegar al panel de carga de la solicitud del asistente de reclamos, qué acción se
espera del usuario y qué ruta de categorías siguió para llegar ahí, para que no pierda el contexto de
su elección justo antes de escribir su solicitud.

## Requirements

### Requirement: Título del panel de carga de la solicitud
El sistema DEBE mostrar el texto "Ingrese a continuacion su solicitud" (sin tilde — ver Nota) como
título del control `OBSERVACION` (`100201500`) cuando se muestra el panel `#DIVRECLAMO`.

**Nota**: el pedido original usaba "Ingrese a continuación su solicitud" (con tilde). Durante la
implementación, `modificar_control` corrompió la tilde a un carácter de reemplazo Unicode (bug de
encoding de la tool, no del contenido) — a pedido explícito del desarrollador se dejó el texto sin
tilde como workaround. Ver design.md > Decisión 2 (encoding).

#### Scenario: Se llega a una categoría hoja
- **WHEN** el usuario navega el árbol de categorías del asistente de `abm/ingreso_reclamo` hasta una
  categoría sin subcategorías (hoja) y no marcada como ayuda (`ES_AYUDA <> 1`)
- **THEN** el panel `#DIVRECLAMO` se muestra con el control `OBSERVACION` titulado
  "Ingrese a continuacion su solicitud"

### Requirement: Ruta completa de categorías recorrida
El sistema DEBE mostrar, como primer elemento dentro del panel `#DIVRECLAMO` (por encima del título
del control `OBSERVACION`), la ruta completa de categorías recorrida desde la primera categoría
seleccionada (segundo nivel del árbol, después del tipo de reclamo) hasta la categoría hoja, con cada
nombre de categoría separado por `/` — incluyendo todo nivel intermedio recorrido, no solo el primero
y el último. El texto de la ruta DEBE mostrarse en negrita y con un tamaño de fuente levemente mayor
al del resto del panel, con separación visual respecto del textarea `OBSERVACION` que le sigue
inmediatamente debajo (clases Bootstrap `fw-bold fs-5 mb-3`).

#### Scenario: Ruta de dos niveles (categoría → hoja directa)
- **WHEN** el usuario selecciona una categoría de 2do nivel cuya categoría hoja es hija directa de
  ella (sin niveles intermedios)
- **THEN** la ruta mostrada tiene el formato `nombre_categoria/nombre_hoja`

#### Scenario: Ruta de tres o más niveles (con subcategorías intermedias)
- **WHEN** el usuario navega a través de una o más subcategorías intermedias antes de llegar a la
  categoría hoja (ej. categoría → subcategoría intermedia → hoja)
- **THEN** la ruta mostrada incluye el nombre de cada nivel intermedio recorrido, en orden, separados
  por `/` (ej. `nombre_categoria/nombre_subcategoria_intermedia/nombre_hoja`), sin omitir ninguno

#### Scenario: Reinicio del asistente limpia la ruta
- **WHEN** el usuario reinicia el asistente (botón `REINICIAR`, control `100201424`) o vuelve a
  cargar el formulario
- **THEN** la ruta mostrada la próxima vez que se llegue a una categoría hoja no arrastra nombres de
  una navegación anterior

### Requirement: Texto del botón para registrar la solicitud
El sistema DEBE mostrar el texto "Registrar solicitud" como título del botón `100201508` en el panel
`#DIVRECLAMO` (en vez de "Registrar Reclamo").

#### Scenario: Se llega a una categoría hoja
- **WHEN** el usuario navega el árbol de categorías hasta una categoría hoja (`ES_AYUDA <> 1`)
- **THEN** el botón para confirmar la carga dice "Registrar solicitud"

### Requirement: Texto de ayuda de la categoría bajo la ruta
El sistema DEBE mostrar, inmediatamente debajo de la ruta de categorías recorrida y por encima del
título del control `OBSERVACION`, el texto cargado en el campo `TEXTO_AYUDA` de la categoría hoja
seleccionada (tabla de categorías de mensajes), en negrita, sin el tamaño de fuente mayor que sí
lleva la ruta de categorías (`fw-bold`, sin `fs-5`).

#### Scenario: Categoría hoja con texto de ayuda cargado
- **WHEN** el usuario llega a una categoría hoja (`ES_AYUDA <> 1`) cuyo registro en la tabla de
  categorías de mensajes tiene el campo `TEXTO_AYUDA` cargado
- **THEN** ese texto se muestra debajo de la ruta de categorías, en negrita

#### Scenario: Categoría hoja sin texto de ayuda cargado
- **WHEN** el usuario llega a una categoría hoja cuyo `TEXTO_AYUDA` es `null` o vacío
- **THEN** no se muestra ningún texto de ayuda (no se agrega espacio en blanco perceptible adicional)
