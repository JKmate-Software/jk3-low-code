# compactacion-paneles-columna-derecha Specification

## Purpose

Define cuándo el header de cada panel de la columna derecha de `abm/detalleTicketInterno`
(control `CONTROL_FORM_1704235`) muestra icono + título con un mensaje breve de "sin información",
y cuándo el borde que separa header de body depende de si hay contenido real, para eliminar el
espacio en blanco sin sentido de los paneles vacíos.

## Requirements

### Requirement: Icono en el header de cada panel de columna derecha
Todos los paneles de la columna derecha en `abm/detalleTicketInterno` (`#card-presupuesto`,
`#card-cotizaciones-internas`, panel "Agenda / planificación", panel "Facturación", panel
"Historial / trazabilidad") SHALL mostrar un icono junto al título en su header, pegado a la
izquierda.

#### Scenario: Carga inicial del formulario
- **WHEN** se ejecuta `FORM_ONLOAD` y se renderizan los paneles de `CONTROL_FORM_1704235`
- **THEN** cada header de panel de la columna derecha muestra icono + título alineados a la
  izquierda

### Requirement: Header compacto sin body ni borde cuando no hay contenido real ni botón visible
Un panel de la columna derecha de `abm/detalleTicketInterno` que no tiene contenido real en su
body y no tiene un botón de acción visible para el usuario actual SHALL ocultar el body
(`#contenedor-presupuesto`, `#contenedor-cotizaciones-internas`, `#agenda-lista`, según el panel) y
mostrar un texto breve de "sin información" alineado a la derecha del título, dentro del mismo
header, sin el borde superior que hoy separa header y body.

#### Scenario: Presupuesto asociado sin permiso y sin presupuesto
- **WHEN** el usuario actual no tiene permiso para asociar presupuesto
  (`detalle_ticket_interno/permiso-presupuestar-usuario`) y `#contenedor-presupuesto` no tiene
  presupuesto cargado
- **THEN** `#card-presupuesto` muestra únicamente el header, con "Sin presupuesto" a la derecha del
  título "Presupuesto asociado", sin `#btn-asociar-presupuesto` y sin borde superior

### Requirement: Botón visible en el body sin borde superior cuando no hay contenido real
Un panel de la columna derecha de `abm/detalleTicketInterno` que no tiene contenido real pero sí
tiene un botón de acción visible para el usuario actual SHALL mostrar ese botón en el body, en su
posición actual, sin el borde superior que hoy separa header y body.

#### Scenario: Presupuesto asociado con permiso y sin presupuesto
- **WHEN** el usuario actual tiene permiso para asociar presupuesto y `#contenedor-presupuesto` no
  tiene presupuesto cargado
- **THEN** `#card-presupuesto` muestra el header "Presupuesto asociado" y, en el body,
  `#btn-asociar-presupuesto` ("Asociar presupuesto"), sin borde superior entre header y body

#### Scenario: Cotizaciones internas sin cotizaciones cargadas
- **WHEN** `#contenedor-cotizaciones-internas` no tiene hitos de cotización interna para ese ticket
- **THEN** `#card-cotizaciones-internas` muestra el header "Cotizaciones internas" y, en el body,
  `#btn-cotizacion-interna` ("Enviar Cotización Interna"), sin borde superior entre header y body

### Requirement: Layout actual sin cambios cuando el panel tiene contenido real
Un panel de la columna derecha de `abm/detalleTicketInterno` que sí tiene contenido real en su body
(haya o no botón visible además) SHALL mantener el layout actual sin cambios: header, borde
superior, y body con el botón (si corresponde) más el contenido.

#### Scenario: Presupuesto asociado con presupuesto cargado
- **WHEN** `#contenedor-presupuesto` tiene al menos un presupuesto asociado al ticket
- **THEN** `#card-presupuesto` mantiene el borde superior entre header y body, mostrando el
  contenido de `#contenedor-presupuesto` igual que hoy

#### Scenario: Agenda con eventos planificados
- **WHEN** `#agenda-lista` tiene al menos un evento agendado para ese ticket
- **THEN** el panel "Agenda / planificación" mantiene el borde superior entre header y body,
  mostrando `#btn-ver-agenda` ("Agendar ticket") y el contenido de `#agenda-lista` igual que hoy
