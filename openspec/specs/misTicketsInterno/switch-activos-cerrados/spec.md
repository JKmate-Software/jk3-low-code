# misTicketsInterno/switch-activos-cerrados Specification

## Purpose

Permite al usuario de `abm/misTicketsInterno` operar los filtros de estado con 2 atajos, sin tocar
badges individuales: un switch "Todos/Ninguno" que marca/desmarca de un saque los 8 badges de
ESTADO más "Presupuesto pendiente", y un botón "Cancelado/Finalizado" que fija el filtro a los
tickets cerrados (FINALIZADO + CANCELADO) y, tocado de nuevo, revierte al filtro por defecto. Ambos
quedan sincronizados con la URL, los badges de estado (incluido "Presupuesto pendiente") y la
stat-card "Cerrados" ya existentes. El contador de "Limpiar filtros" refleja la cantidad real de
badges activos.

## Requirements

### Requirement: Controles switch Todos/Ninguno y botón Cancelado/Finalizado

El formulario `abm/misTicketsInterno` SHALL mostrar, dentro de `CONTROL_FORM_17042223`, en este
orden: `BADGE - #badge-finalizados` (`COD_PROCESO_SISTEMA_CONTROL` 17042325), el switch
"Todos/Ninguno" (con la clase `ms-auto`), el botón "Cancelado/Finalizado", y `BUTTON - #BTN_LIMPIAR`
(que SHALL NOT llevar `ms-auto`). El switch SHALL mostrar únicamente íconos (sin texto): un ícono
de tipo check para el estado "todos marcados" y un ícono de tipo x para cualquier otro estado.

#### Scenario: Switch y botón visibles junto al badge Finalizados y antes de Limpiar
- **WHEN** se carga `abm/misTicketsInterno`
- **THEN** el switch "Todos/Ninguno" y el botón "Cancelado/Finalizado" se renderizan, en ese orden,
  inmediatamente después de `badge-finalizados` y antes de `BTN_LIMPIAR`, agrupados con él al
  extremo derecho de la fila de badges

### Requirement: Activar el switch marca todos los badges de estado y "Presupuesto pendiente"

Al activar manualmente el switch (de "ninguno" a "todos"), el sistema SHALL dejar
`estadosFiltroActivos` con los 8 valores reales de ESTADO y `presupuestoPendienteActivo` en `true`,
refiltrar `GRID_MISTICKETS` en consecuencia, y reflejar ese set combinado en el parámetro `filtro`
de la URL (incluyendo el token reservado de "Presupuesto pendiente"). El switch SHALL NOT modificar
`fechaDesde`/`fechaHasta`.

#### Scenario: Toggle manual de "ninguno" a "todos"
- **WHEN** el usuario activa el switch estando en "ninguno"
- **THEN** los 8 badges de ESTADO y "Presupuesto pendiente" quedan marcados, la grilla los refleja,
  la URL queda con el `filtro` combinado, y `fechaDesde`/`fechaHasta` no cambian

### Requirement: Desactivar el switch desmarca todos los badges de estado y "Presupuesto pendiente"

Al desactivar manualmente el switch (de "todos" a "ninguno"), el sistema SHALL vaciar
`estadosFiltroActivos` y dejar `presupuestoPendienteActivo` en `false`, reflejando ese cambio en la
URL.

#### Scenario: Toggle manual de "todos" a "ninguno"
- **WHEN** el usuario desactiva el switch estando en "todos"
- **THEN** `estadosFiltroActivos` queda vacío, "Presupuesto pendiente" queda desmarcado, y la grilla
  no muestra resultados

### Requirement: Botón Cancelado/Finalizado fija y revierte el filtro de cerrados

Al activar el botón "Cancelado/Finalizado", el sistema SHALL dejar `estadosFiltroActivos` en
exactamente `{FINALIZADO, CANCELADO}` y `presupuestoPendienteActivo` en `false`, resaltar el botón
(estilo distinto al inactivo), y reflejar ese set en la URL, sin modificar `fechaDesde`/
`fechaHasta`. Al tocarlo de nuevo estando activo, el sistema SHALL revertir `estadosFiltroActivos` a
`ESTADOS_BADGE_DEFAULT` y `presupuestoPendienteActivo` a `true`, y quitar el resaltado del botón.

#### Scenario: Activar el botón Cancelado/Finalizado
- **WHEN** el usuario activa el botón "Cancelado/Finalizado" estando inactivo
- **THEN** `estadosFiltroActivos` queda como `{FINALIZADO, CANCELADO}`, "Presupuesto pendiente"
  queda desmarcado, el botón se resalta, y la URL refleja ese filtro

#### Scenario: Revertir el botón Cancelado/Finalizado
- **WHEN** el usuario toca de nuevo el botón "Cancelado/Finalizado" estando activo
- **THEN** `estadosFiltroActivos` vuelve a `ESTADOS_BADGE_DEFAULT`, "Presupuesto pendiente" vuelve a
  quedar marcado, y el botón deja de resaltarse

### Requirement: Estado inicial del switch y el botón reflejado desde la URL

Al cargar `abm/misTicketsInterno` con un parámetro `filtro` que incluya los 8 valores de ESTADO más
el token reservado de "Presupuesto pendiente", el switch SHALL aparecer activado ("todos") desde el
primer render. Al cargar con `filtro=FINALIZADO,CANCELADO` (sin el token de "Presupuesto
pendiente"), el botón "Cancelado/Finalizado" SHALL aparecer resaltado desde el primer render, sin
requerir ningún click previo en ningún caso.

#### Scenario: Carga directa con filtro de "todos" en la URL
- **WHEN** se carga `abm/misTicketsInterno` con el `filtro` de los 8 estados + el token de
  "Presupuesto pendiente"
- **THEN** el switch aparece en "todos" al terminar de cargar el formulario

#### Scenario: Carga directa con filtro de cerrados en la URL
- **WHEN** se carga `abm/misTicketsInterno?filtro=FINALIZADO,CANCELADO`
- **THEN** el botón "Cancelado/Finalizado" aparece resaltado al terminar de cargar el formulario, y
  el badge "Presupuesto pendiente" aparece desmarcado

### Requirement: Un `filtro` externo reemplaza también "Presupuesto pendiente"

"Presupuesto pendiente" SHALL NOT persistirse en un parámetro de URL separado del parámetro
`filtro`. Al cargar `abm/misTicketsInterno` con un `filtro` explícito en la URL que no incluya el
token reservado de "Presupuesto pendiente", el sistema SHALL dejar `presupuestoPendienteActivo` en
`false`, incluso si el link no menciona ese parámetro en absoluto.

#### Scenario: Link externo con un estado puntual no arrastra Presupuesto pendiente
- **WHEN** se carga `abm/misTicketsInterno?filtro=FINALIZADO` (ej. navegado desde la stat-card
  "Finalizados" de `abm/dashboardTicketsInterno`)
- **THEN** solo `badge-finalizados` queda marcado, y `badge-presupuesto-pendiente` queda
  desmarcado

### Requirement: Sincronización con la stat-card "Cerrados"

Al clickear la stat-card existente `#stat-cerrados-semana` (que ya fija `estadosFiltroActivos` a
`{FINALIZADO, CANCELADO}` más un rango de fecha de últimos 7 días vía `aplicarFiltroStatCard`), el
sistema SHALL mostrar el botón "Cancelado/Finalizado" resaltado (el set de ESTADO coincide), y el
switch SHALL NOT mostrarse en "todos" (el set no incluye todos los estados).

#### Scenario: Click en stat-card Cerrados resalta el botón Cancelado/Finalizado
- **WHEN** el usuario clickea `#stat-cerrados-semana`
- **THEN** el botón "Cancelado/Finalizado" pasa a mostrarse resaltado, aunque esa card también haya
  fijado un rango de fechas, y el switch permanece en "ninguno"

### Requirement: Badges individuales desincronizan el switch y el botón

Si, con el switch en "todos" o el botón "Cancelado/Finalizado" resaltado, el usuario modifica un
badge de estado individual (incluido "Presupuesto pendiente") y el set resultante deja de coincidir
exactamente con el caso correspondiente, el sistema SHALL mostrar el switch en "ninguno" y el botón
sin resaltar, igual que ya hace `sincronizarClasesBadges()` con los badges.

#### Scenario: Badge individual rompe el filtro exacto de "todos" o de cerrados
- **WHEN** con el switch en "todos" (o el botón "Cancelado/Finalizado" resaltado) el usuario tilda o
  destilda un badge de estado individual y el set resultante deja de coincidir exactamente
- **THEN** el switch se muestra en "ninguno" y el botón "Cancelado/Finalizado" deja de resaltarse

### Requirement: Contador de "Limpiar filtros" por conteo directo de badges activos

El contador que muestra `BTN_LIMPIAR` SHALL sumar 1 por cada badge de ESTADO activo y 1 más si
"Presupuesto pendiente" está activo, sin importar si ese conjunto coincide con
`ESTADOS_BADGE_DEFAULT`, sumado al resto de filtros secundarios ya contados (responsable, cliente,
prioridad, tipo, nro, fechas, agendado a, sin asignar, por agendar).

#### Scenario: Contador en el estado por defecto
- **WHEN** se carga `abm/misTicketsInterno` sin ningún parámetro de filtro en la URL
- **THEN** el contador de "Limpiar filtros" muestra 7 (6 badges de estado por defecto + "Presupuesto
  pendiente")

#### Scenario: Contador se oculta solo sin ningún filtro activo
- **WHEN** el switch está en "ninguno" (sin badges de estado ni "Presupuesto pendiente" activos) y
  no hay ningún filtro secundario activo
- **THEN** el contador de "Limpiar filtros" permanece oculto
