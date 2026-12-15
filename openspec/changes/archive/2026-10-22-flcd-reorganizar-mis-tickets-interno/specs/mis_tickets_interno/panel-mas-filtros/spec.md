## Purpose

Separa los filtros de `abm/misTicketsInterno` en un grupo siempre visible y un panel colapsable
"Más filtros" para los de uso ocasional, y reemplaza "Vista reducida" por un switch "Vista ampliada"
apagado por defecto.

## ADDED Requirements

### Requirement: Filtros siempre visibles
`abm/misTicketsInterno` SHALL mantener siempre visibles, fuera de cualquier panel colapsable: Nro de
ticket (`input-nro-ticket`), Buscar (`barraBusqueda`, por asunto o cliente), Responsable
(`select-responsable`), Cliente (`select-cliente`) y el selector "Mostrar" (Abiertos/Cerrados).

#### Scenario: Los filtros principales están disponibles sin abrir ningún panel
- **WHEN** el operador abre `abm/misTicketsInterno` sin interactuar con ningún botón
- **THEN** puede escribir en Nro de ticket, Buscar, elegir Responsable, Cliente y Mostrar sin
  necesidad de expandir "Más filtros"

### Requirement: Responsable arranca en "Todo el equipo"
`select-responsable` SHALL tener como valor inicial "Todo el equipo" (sin filtrar por ningún
responsable puntual), no el usuario actualmente logueado.

#### Scenario: Carga inicial de la pantalla
- **WHEN** cualquier operador abre `abm/misTicketsInterno` por primera vez en la sesión
- **THEN** `select-responsable` muestra "Todo el equipo" seleccionado y la grilla no está filtrada
  por responsable

### Requirement: Panel "Más filtros" agrupa los filtros secundarios
Detrás de un botón "Más filtros", un panel colapsable SHALL agrupar: Prioridad (`select-prioridad`),
Tipo sistema (`select-tipo`), Agendado a (`select_agendado_a`), Fecha desde (`filtro-fecha-desde`),
Fecha hasta (`filtro-fecha-hasta`), Fecha de agenda (`filtro-fecha-agenda`) y Ordenar por
(`CONTROL_FORM_1704278`).

#### Scenario: Abrir el panel de más filtros
- **WHEN** el operador hace click en el botón "Más filtros"
- **THEN** se despliega el panel con Prioridad, Tipo sistema, Agendado a, las 3 fechas y Ordenar por

### Requirement: El botón "Más filtros" indica la cantidad de filtros ocultos activos
Cuando al menos uno de los filtros del panel colapsable tiene un valor distinto del default, el
botón "Más filtros" SHALL mostrar esa cantidad entre paréntesis (ej. "Más filtros (2)"). Cuando
ninguno está activo, el botón SHALL mostrarse sin cantidad.

#### Scenario: Dos filtros ocultos activos
- **WHEN** el operador tiene `select-prioridad = "Alta"` y `filtro-fecha-desde` con un valor cargado,
  y ningún otro filtro del panel activo
- **THEN** el botón muestra el texto "Más filtros (2)"

### Requirement: Orden por defecto en Abiertos es "última actualización más reciente"
`CONTROL_FORM_1704278` (Ordenar por) SHALL incluir las opciones "Más tiempo sin movimiento primero"
y "Última actualización más reciente", además de las 4 opciones de fecha de creación/agenda ya
existentes, y SHALL usar "Última actualización más reciente" como valor por defecto cuando el
selector "Mostrar" está en "Abiertos".

#### Scenario: Orden por defecto al entrar en Abiertos
- **WHEN** el operador abre `abm/misTicketsInterno` (Mostrar=Abiertos por defecto) sin tocar
  "Ordenar por"
- **THEN** la grilla está ordenada por última actualización más reciente primero

### Requirement: Nro de ticket exacto abre el ticket directamente
Si el valor ingresado en `input-nro-ticket` coincide exactamente con el número de un ticket
existente, SHALL abrirse ese ticket directamente en vez de solo filtrar la grilla.

#### Scenario: Buscar por un número de ticket exacto
- **WHEN** el operador escribe "74819" en `input-nro-ticket` y ese ticket existe
- **THEN** se abre el detalle del ticket #74819 directamente

### Requirement: Switch "Vista ampliada" apagado por defecto, sin persistencia
`chk_modo_reducido` SHALL reemplazarse por un switch "Vista ampliada" ubicado sobre la grilla (fuera
del panel "Más filtros"), apagado por defecto en cada carga de la pantalla, sin recordar la última
elección del operador entre sesiones. Apagado (vista reducida) SHALL mostrar las columnas Nro,
Asunto, Próxima acción · Estado, Cliente, Responsable, Últ. movimiento y Acciones. Prendido (vista
ampliada) SHALL sumar Tipo, Prioridad y Agenda.

#### Scenario: Carga inicial siempre en vista reducida
- **WHEN** un operador que la sesión anterior dejó "Vista ampliada" prendida vuelve a abrir
  `abm/misTicketsInterno`
- **THEN** el switch aparece apagado y la grilla muestra solo las columnas de la vista reducida

#### Scenario: Activar vista ampliada suma columnas
- **WHEN** el operador prende el switch "Vista ampliada"
- **THEN** la grilla agrega las columnas Tipo, Prioridad y Agenda sin recargar desde el webservice
