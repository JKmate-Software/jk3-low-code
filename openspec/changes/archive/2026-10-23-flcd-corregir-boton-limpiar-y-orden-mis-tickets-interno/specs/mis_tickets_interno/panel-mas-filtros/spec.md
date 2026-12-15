## MODIFIED Requirements

### Requirement: Filtros siempre visibles
`abm/misTicketsInterno` SHALL mantener siempre visibles, fuera de cualquier panel colapsable: Nro de
ticket (`input-nro-ticket`), Buscar (`barraBusqueda`, por asunto o cliente), Responsable
(`select-responsable`), Cliente (`select-cliente`), el selector "Mostrar" (Abiertos/Cerrados) y
Ordenar por (`CONTROL_FORM_1704278`).

#### Scenario: Los filtros principales están disponibles sin abrir ningún panel
- **WHEN** el operador abre `abm/misTicketsInterno` sin interactuar con ningún botón
- **THEN** puede escribir en Nro de ticket, Buscar, elegir Responsable, Cliente, Mostrar y Ordenar
  por, sin necesidad de expandir "Más filtros"

### Requirement: Panel "Más filtros" agrupa los filtros secundarios
Detrás de un botón "Más filtros", un panel colapsable SHALL agrupar: Prioridad (`select-prioridad`),
Tipo sistema (`select-tipo`), Agendado a (`select_agendado_a`), Fecha desde (`filtro-fecha-desde`),
Fecha hasta (`filtro-fecha-hasta`) y Fecha de agenda (`filtro-fecha-agenda`). Ordenar por
(`CONTROL_FORM_1704278`) SHALL quedar fuera de este panel (ver "Filtros siempre visibles").

#### Scenario: Abrir el panel de más filtros
- **WHEN** el operador hace click en el botón "Más filtros"
- **THEN** se despliega el panel con Prioridad, Tipo sistema, Agendado a y las 3 fechas (sin incluir
  Ordenar por, que ya estaba visible)

### Requirement: El botón "Más filtros" indica la cantidad de filtros ocultos activos y si el panel está abierto
El botón "Más filtros" SHALL mostrar "Más filtros" cuando el panel está cerrado y "Ocultar filtros"
cuando está abierto. En ambos casos, cuando al menos uno de los filtros del panel colapsable tiene un
valor distinto del default, SHALL sumar esa cantidad entre paréntesis (ej. "Más filtros (2)" /
"Ocultar filtros (2)"). Cuando ninguno está activo, SHALL mostrarse sin cantidad.

#### Scenario: Dos filtros ocultos activos, panel cerrado
- **WHEN** el operador tiene `select-prioridad = "Alta"` y `filtro-fecha-desde` con un valor cargado,
  ningún otro filtro del panel activo, y el panel está cerrado
- **THEN** el botón muestra el texto "Más filtros (2)"

#### Scenario: Abrir el panel cambia el label a "Ocultar filtros"
- **WHEN** el operador hace click en "Más filtros" y el panel se despliega
- **THEN** el botón pasa a mostrar "Ocultar filtros" (sumando la cantidad entre paréntesis si hay
  filtros ocultos activos)

#### Scenario: Cerrar el panel vuelve el label a "Más filtros"
- **WHEN** el panel está abierto (botón en "Ocultar filtros") y el operador vuelve a hacer click
- **THEN** el panel se colapsa y el botón vuelve a mostrar "Más filtros" (con la cantidad entre
  paréntesis si corresponde)

### Requirement: Orden por defecto en Abiertos es "última actualización más reciente"
`CONTROL_FORM_1704278` (Ordenar por) SHALL incluir las opciones "Más tiempo sin movimiento primero"
y "Última actualización más reciente", además de las 4 opciones de fecha de creación/agenda ya
existentes, y SHALL usar "Última actualización más reciente" como valor por defecto cuando el
selector "Mostrar" está en "Abiertos" -- tanto en la carga inicial de la pantalla como al presionar
el botón "Limpiar".

#### Scenario: Orden por defecto al entrar en Abiertos
- **WHEN** el operador abre `abm/misTicketsInterno` (Mostrar=Abiertos por defecto) sin tocar
  "Ordenar por"
- **THEN** la grilla está ordenada por última actualización más reciente primero

#### Scenario: Limpiar restaura el orden por defecto
- **WHEN** el operador cambió "Ordenar por" a cualquier otro valor (ej. "Más tiempo sin movimiento
  primero") y presiona "Limpiar"
- **THEN** "Ordenar por" vuelve a "Última actualización más reciente" y la grilla se reordena en
  consecuencia

## ADDED Requirements

### Requirement: Botón "Limpiar" ubicado junto a "Más filtros"
`BTN_LIMPIAR` SHALL estar ubicado al lado o debajo del botón "Más filtros" (`btn-mas-filtros`), no
agrupado junto al selector "Mostrar" (Abiertos/Cerrados).

#### Scenario: Limpiar aparece junto a Más filtros
- **WHEN** el operador abre `abm/misTicketsInterno`
- **THEN** el botón "Limpiar" se ve al lado o inmediatamente debajo del botón "Más filtros"
