# sincronizacion-altura-paneles Specification

## Purpose

Mantener alineadas visualmente las alturas de los paneles "Actividad reciente" y "Pendientes por
responsable" del dashboard interno de tickets, dejando que "Actividad reciente" defina la altura
natural y que "Pendientes por responsable" la siga dinámicamente con scroll interno cuando haga
falta.

## Requirements

### Requirement: Altura natural del panel "Actividad reciente"
El panel "Actividad reciente" (`CONTROL_FORM_17042128`) del formulario
`170421174-dashboardTicketsInterno` SHALL renderizarse con la altura que requiera su propio
contenido (según la cantidad de actividades pintadas por `cargarActividadReciente`), sin ninguna
clase o estilo que lo fuerce a igualar la altura de otro panel de la misma fila ni de la fila en
sí.

#### Scenario: Pocas actividades recientes
- **WHEN** `cargarActividadReciente` pinta una cantidad de actividades cuyo contenido renderizado
  es más bajo que el panel "Pendientes por responsable"
- **THEN** el panel "Actividad reciente" no deja espacio en blanco al final de su body: su altura
  final coincide con la del contenido que pintó, sin estirarse para igualar al panel vecino

#### Scenario: Muchas actividades recientes
- **WHEN** `cargarActividadReciente` pinta una cantidad de actividades cuyo contenido renderizado
  es más alto que el que tendría "Pendientes por responsable" con sus propios datos
- **THEN** el panel "Actividad reciente" crece para mostrar su contenido completo, sin verse
  recortado ni forzado a una altura menor

### Requirement: Sincronización dinámica de altura en "Pendientes por responsable"
El panel "Pendientes por responsable" (`CONTROL_FORM_17042129`, listado
`#pendientes-responsable-lista` dentro de `CONTROL_FORM_17042134`) SHALL tomar como altura máxima
un valor calculado en tiempo de ejecución (después de que ambos paneles terminaron de pintar sus
datos) tal que la altura total de la card `CONTROL_FORM_17042129` (header + padding + listado)
iguale la altura final renderizada de la card "Actividad reciente" (`CONTROL_FORM_17042128`) cuando
el contenido del listado alcanza o supera ese máximo -- no la altura completa de
`CONTROL_FORM_17042128` aplicada tal cual al listado interno, ya que eso ignora el propio
header/padding de `CONTROL_FORM_17042129` y produce una card más alta que su referencia. En vez de
un valor fijo en píxeles o rem.

#### Scenario: Sincronización tras cargar ambos paneles
- **WHEN** `cargarActividadReciente` y `pendientesPorResponsable` ya pintaron sus datos en el DOM
- **THEN** el sistema mide la altura final renderizada de `CONTROL_FORM_17042128` y la aplica como
  altura al listado `#pendientes-responsable-lista`

#### Scenario: Redimensión de ventana en desktop
- **WHEN** el usuario redimensiona la ventana del navegador estando ambos paneles ya pintados
- **THEN** el sistema vuelve a medir la altura de "Actividad reciente" y la reaplica a "Pendientes
  por responsable", manteniéndolas sincronizadas

### Requirement: Scroll interno condicional en "Pendientes por responsable"
El listado `#pendientes-responsable-lista` SHALL mostrar scroll vertical interno
(`overflow-y: auto`) únicamente cuando la cantidad de pendientes renderizados supere la altura
sincronizada desde "Actividad reciente"; cuando los pendientes entran completos dentro de esa
altura, SHALL no mostrar scroll.

#### Scenario: Pendientes exceden la altura disponible
- **WHEN** `pendientesPorResponsable` pinta más elementos de los que entran en la altura
  sincronizada desde "Actividad reciente"
- **THEN** el listado `#pendientes-responsable-lista` muestra scroll vertical interno, sin alterar
  la altura del panel

#### Scenario: Pendientes entran completos
- **WHEN** `pendientesPorResponsable` pinta una cantidad de elementos cuyo contenido renderizado es
  menor o igual a la altura sincronizada desde "Actividad reciente"
- **THEN** el listado `#pendientes-responsable-lista` no muestra scroll vertical
