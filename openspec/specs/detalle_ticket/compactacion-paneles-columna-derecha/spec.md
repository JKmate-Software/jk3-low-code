# compactacion-paneles-columna-derecha Specification

## Purpose

Define cuándo el header de cada panel de la columna derecha de `abm/detalleTicket` (control
`CONTROL_FORM_1704235`) muestra icono + título con un mensaje breve de "sin información", y cuándo
el borde que separa header de body depende de si hay contenido real, para eliminar el espacio en
blanco sin sentido de los paneles vacíos.

## Requirements

### Requirement: Icono en el header de cada panel de columna derecha
Todos los paneles de la columna derecha en `abm/detalleTicket` (`#card-presupuesto`, panel "Agenda /
planificación") SHALL mostrar un icono junto al título en su header, pegado a la izquierda.

#### Scenario: Carga inicial del formulario
- **WHEN** se ejecuta `FORM_ONLOAD` y se renderizan los paneles de `CONTROL_FORM_1704235`
- **THEN** cada header de panel de la columna derecha muestra icono + título alineados a la
  izquierda

### Requirement: Header compacto sin body ni borde cuando no hay contenido real
Un panel de la columna derecha de `abm/detalleTicket` que no tiene contenido real en su body (este
formulario no muestra botones de acción en estos paneles para el cliente) SHALL ocultar el body
(`#contenedor-presupuesto`/`#presupuesto-vacio`, `#agenda-lista`, según el panel) y mostrar un texto
breve de "sin información" alineado a la derecha del título, dentro del mismo header, sin el borde
superior que hoy separa header y body.

#### Scenario: Presupuesto asociado sin presupuesto
- **WHEN** `#contenedor-presupuesto` no tiene presupuesto cargado (hoy se muestra
  `#presupuesto-vacio` con "No hay presupuesto asociado")
- **THEN** `#card-presupuesto` muestra únicamente el header, con "Sin presupuesto" a la derecha del
  título "Presupuesto asociado", sin `#presupuesto-vacio` visible en el body y sin borde superior

#### Scenario: Agenda sin eventos planificados
- **WHEN** `#agenda-lista` no tiene eventos agendados para ese ticket (`#agenda-contador` en "0
  actuales")
- **THEN** el panel "Agenda / planificación" muestra únicamente el header, con "Sin eventos
  agendados" a la derecha del título, sin `#agenda-lista` visible en el body y sin borde superior

### Requirement: Layout actual sin cambios cuando el panel tiene contenido real
Un panel de la columna derecha de `abm/detalleTicket` que sí tiene contenido real en su body SHALL
mantener el layout actual sin cambios: header, borde superior, y body con el contenido.

#### Scenario: Presupuesto asociado con presupuesto cargado
- **WHEN** `#contenedor-presupuesto` tiene al menos un presupuesto asociado al ticket
- **THEN** `#card-presupuesto` mantiene el borde superior entre header y body, mostrando el
  contenido de `#contenedor-presupuesto` igual que hoy

#### Scenario: Agenda con eventos planificados
- **WHEN** `#agenda-lista` tiene al menos un evento agendado para ese ticket
- **THEN** el panel "Agenda / planificación" mantiene el borde superior entre header y body,
  mostrando el contenido de `#agenda-lista` igual que hoy
