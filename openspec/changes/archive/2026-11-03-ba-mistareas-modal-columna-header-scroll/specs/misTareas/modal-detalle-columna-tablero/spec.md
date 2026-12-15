## ADDED Requirements

### Requirement: Título de la modal con el color de la columna de origen
Al abrir `modal-tareas-columna`, el sistema SHALL anteponer al texto del título (que se mantiene en
negrita) un indicador circular de color (`<span class="p-2 rounded-circle d-inline-block" style="background-color: <color-columna>;">`)
correspondiente al color real de la columna (`data-status`) que originó la apertura de la modal —
el mismo color que ya identifica a esa columna en el tablero, nunca un valor fijo.

#### Scenario: El título de la modal muestra el círculo de color de la columna que la abrió
- **WHEN** un usuario hace click en el botón `icon-eye` de una columna con `data-status` `EN_CURSO`
- **THEN** el título de `modal-tareas-columna` SHALL mostrar el círculo de color con el mismo color
  que identifica a la columna `EN_CURSO` en el tablero, antepuesto al texto del título en negrita

#### Scenario: El color del círculo cambia según la columna de origen
- **WHEN** un usuario abre `modal-tareas-columna` primero desde la columna `POR INICIAR` y luego
  desde la columna `FINALIZADA`
- **THEN** el círculo de color del título SHALL reflejar, en cada apertura, el color propio de la
  columna que disparó esa apertura (no un color fijo compartido entre columnas)

### Requirement: Scroll vertical acotado a la grilla interna de la modal
El contenido de `modal-tareas-columna` (fuera de `GRID_TAREAS_COLUMNA`) SHALL no presentar scroll
vertical propio bajo ningún escenario. El scroll vertical SHALL quedar confinado exclusivamente al
contenedor `.dataTables_scrollBody` de `GRID_TAREAS_COLUMNA`, manteniendo fijos el título y
cualquier control de acción ubicado por encima de la grilla.

#### Scenario: La modal no scrollea aunque la grilla tenga muchas filas
- **WHEN** se abre `modal-tareas-columna` para una columna con suficientes tareas como para exceder
  el alto disponible de la grilla
- **THEN** el modal completo (fuera de `.dataTables_scrollBody`) SHALL permanecer sin scrollbar
  vertical, y el título junto con los controles superiores SHALL permanecer visibles mientras se
  scrollea la grilla

#### Scenario: La grilla scrollea internamente cuando excede su alto disponible
- **WHEN** `GRID_TAREAS_COLUMNA` lista más filas de las que caben en el alto disponible del modal
- **THEN** el contenedor `.dataTables_scrollBody` SHALL mostrar su propio scroll vertical para
  recorrer las filas, sin afectar al resto del modal

#### Scenario: Una columna con pocas filas no rompe el layout
- **WHEN** se abre `modal-tareas-columna` para una columna cuyas tareas caben sin necesidad de
  scroll
- **THEN** el modal SHALL mostrarse sin scrollbar en ningún contenedor, con el layout del título,
  controles y grilla igual de consistente que en el caso con scroll activo
