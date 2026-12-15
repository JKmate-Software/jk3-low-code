# aviso-compromiso-proximo-card Specification

## Purpose

Da al usuario una señal visual sutil, a simple vista sobre el tablero kanban, de la fecha de
compromiso de cada tarea y de cuáles tienen esa fecha próxima (hoy, o dentro de 1-2 días) o
directamente vencida sin haberse completado, sin necesidad de abrir el detalle de cada una.

## Requirements

### Requirement: Card muestra la fecha de compromiso, no la de creación, salvo si la tarea está finalizada

La card de una tarea en el tablero (`construirTarea`) SHALL mostrar `tarea.FECHA_COMPROMISO` en la
zona donde antes se mostraba `tarea.FECHA_HORA_CREA`. SHALL no mostrar ninguna fecha en esa zona si
`FECHA_COMPROMISO` es nula, ni tampoco si `tarea.ESTADO_ASIGNACION` es `FINALIZADA` o `FINALIZA
DESARROLLO` (una tarea terminada no necesita seguir mostrando su fecha de compromiso).

#### Scenario: Tarea con fecha de compromiso cargada, no finalizada

- **WHEN** una tarea visible en el tablero tiene `FECHA_COMPROMISO` cargada y `ESTADO_ASIGNACION`
  distinto de `FINALIZADA` y de `FINALIZA DESARROLLO`
- **THEN** su card muestra esa fecha (formateada igual que el resto de fechas reducidas de la card),
  nunca `FECHA_HORA_CREA`

#### Scenario: Tarea sin fecha de compromiso cargada

- **WHEN** una tarea visible en el tablero tiene `FECHA_COMPROMISO` nula
- **THEN** su card no muestra ninguna fecha en esa zona

#### Scenario: Tarea finalizada, con o sin fecha de compromiso

- **WHEN** una tarea visible en el tablero tiene `ESTADO_ASIGNACION` `FINALIZADA` o `FINALIZA
  DESARROLLO`, tenga o no `FECHA_COMPROMISO` cargada
- **THEN** su card no muestra ninguna fecha de compromiso ni ningún punto de color por compromiso

### Requirement: Aviso visual sutil por compromiso próximo o vencido

La card de una tarea en el tablero (`construirTarea`), cuando muestra la fecha de compromiso (ver
requirement anterior), SHALL acompañarla de un indicador visual sutil (un punto de color chico
junto a esa fecha -- nunca un badge grande que compita con la barra de prioridad del borde
izquierdo de la card) y SHALL colorear el texto de la fecha con el mismo color, con un tooltip que
describe el motivo puesto sobre el texto de la fecha (no sobre el punto). El color depende de
cuántos días faltan/pasaron entre hoy y `FECHA_COMPROMISO`:

- **Amarillo** (`#EEBF32`, tooltip "Compromiso vence mañana" / "Compromiso vence en 2 días"):
  `FECHA_COMPROMISO` cae 1 o 2 días después de hoy.
- **Morado** (`#7B4DCC`, tooltip "Compromiso vence hoy"): `FECHA_COMPROMISO` cae en el día de hoy.
- **Rojo** (`#C42820`, tooltip "Compromiso vencido"): `FECHA_COMPROMISO` es anterior a hoy
  (vencida). Como el requirement anterior ya oculta la fecha completa en tareas finalizadas, este
  caso rojo solo puede ocurrir en una tarea no finalizada.

Estos tres rangos son excluyentes entre sí (fechas pasadas / hoy / +1-2 días no se solapan), por lo
que no hace falta definir prioridad entre colores. Fuera de estos rangos (`FECHA_COMPROMISO` más
lejana que pasado mañana) la fecha se muestra sin color especial, sin punto y sin tooltip.

#### Scenario: Compromiso es hoy

- **WHEN** una tarea visible en el tablero tiene `FECHA_COMPROMISO` igual a la fecha de hoy
- **THEN** su card muestra la fecha en morado junto con el punto de color morado, y el tooltip
  "Compromiso vence hoy" sobre el texto de la fecha

#### Scenario: Compromiso es mañana o pasado mañana

- **WHEN** una tarea visible en el tablero tiene `FECHA_COMPROMISO` igual a la fecha de mañana o de
  pasado mañana
- **THEN** su card muestra la fecha en amarillo junto con el punto de color amarillo, y el tooltip
  correspondiente ("Compromiso vence mañana" o "Compromiso vence en 2 días") sobre el texto de la
  fecha

#### Scenario: Compromiso vencido (tarea no finalizada)

- **WHEN** una tarea visible en el tablero tiene `FECHA_COMPROMISO` anterior a la fecha de hoy (y,
  por el requirement anterior, `ESTADO_ASIGNACION` distinto de `FINALIZADA`/`FINALIZA DESARROLLO`)
- **THEN** su card muestra la fecha en rojo junto con el punto de color rojo, y el tooltip
  "Compromiso vencido" sobre el texto de la fecha

#### Scenario: Compromiso lejano

- **WHEN** una tarea tiene `FECHA_COMPROMISO` posterior a pasado mañana
- **THEN** su card muestra la fecha sin color especial, sin punto de color y sin tooltip

#### Scenario: El indicador no rompe el layout de la card

- **WHEN** se muestra cualquiera de los tres puntos de color de compromiso en una card, en
  cualquiera de los estados del tablero donde puede mostrarse (POR INICIAR / INICIADA / EN_CURSO /
  REABIERTO)
- **THEN** el layout existente de la card (barra de prioridad, avatar de responsable, contenido)
  se mantiene sin superposiciones ni desbordes
