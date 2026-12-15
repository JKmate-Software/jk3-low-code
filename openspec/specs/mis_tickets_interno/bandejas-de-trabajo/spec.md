# mis_tickets_interno/bandejas-de-trabajo Specification

## Purpose

Agrupa los tickets de `abm/misTicketsInterno` en cards de "bandeja de trabajo" según su próxima
acción (`RESULTADOS_RECLAMOS`), como único mecanismo de filtro por estado/resultado de la pantalla,
reemplazando a las cards de métricas semanales y a los badges dinámicos existentes.

## Requirements

### Requirement: Cards de bandeja de trabajo agrupadas por código de resultado
`CONTROL_FORM_17042217` SHALL mostrar, cuando el selector "Mostrar" (ver
`mis_tickets_interno/panel-mas-filtros`) está en "Abiertos", 6 cards — Para revisar, Para
presupuestar, Para agendar, En gestión, A facturar, Esperando al cliente — cada una agrupando
tickets cuyo último `COD_RESULTADO_RECLAMO` pertenece al conjunto fijo de esa card: `{11}`, `{18,
13}`, `{12}`, `{14}`, `{15}`, `{8, 19, 17}` respectivamente. El agrupamiento SHALL resolverse por
código, nunca por el texto `DESCRIPCION` del resultado.

#### Scenario: Un ticket con resultado PARA ENVIAR PRESUPUESTO cae en la card "Para presupuestar"
- **WHEN** el último resultado de un ticket tiene `COD_RESULTADO_RECLAMO = 13`
- **THEN** ese ticket se cuenta en la card "Para presupuestar" y no en ninguna otra

### Requirement: Cada card muestra título, cantidad y descripción corta
Cada card de bandeja SHALL mostrar un título, la cantidad de tickets que agrupa y una línea
descriptiva corta de una oración. La card "Esperando al cliente" SHALL renderizarse en tono gris,
distinto del resto.

#### Scenario: Render de la card "A facturar"
- **WHEN** se renderizan las cards de bandeja de trabajo
- **THEN** la card "A facturar" muestra su título, la cantidad de tickets con
  `COD_RESULTADO_RECLAMO = 15` entre los tickets que pasan los demás filtros activos, y una
  descripción corta

### Requirement: Alerta de sin movimiento dentro de cada card, excepto "Esperando al cliente"
Cada card de bandeja de trabajo, salvo "Esperando al cliente", SHALL mostrar una alerta chica "N sin
movimiento +7 días" cuando `N > 0`, donde `N` es la cantidad de tickets de esa card cuya última
actualización supera los 7 días. Cuando `N = 0` la alerta SHALL no mostrarse.

#### Scenario: Card con tickets viejos muestra la alerta
- **WHEN** la card "Para revisar" agrupa 5 tickets y 2 de ellos no tuvieron movimiento en más de 7
  días
- **THEN** la card muestra "2 sin movimiento +7 días" además de la cantidad total (5)

#### Scenario: La card "Esperando al cliente" nunca muestra la alerta
- **WHEN** se renderiza la card "Esperando al cliente", sin importar cuántos de sus tickets lleven
  más de 7 días esperando
- **THEN** no se muestra ninguna alerta de "sin movimiento" en esa card

### Requirement: Click en una card filtra la grilla y la marca seleccionada
Al hacer click en una card de bandeja, la grilla SHALL filtrarse a los tickets de esa bandeja
únicamente y la card SHALL quedar marcada como seleccionada. Un segundo click sobre la misma card, o
el botón "Ver todas", SHALL quitar el filtro y la marca de selección.

#### Scenario: Seleccionar y deseleccionar una bandeja
- **WHEN** el operador hace click en la card "Para agendar"
- **THEN** la grilla muestra solo tickets con `COD_RESULTADO_RECLAMO = 12` y la card queda marcada
- **WHEN** el operador hace click de nuevo en "Para agendar"
- **THEN** la grilla vuelve a mostrar todos los tickets (sujeta a los demás filtros activos) y
  ninguna card queda marcada

### Requirement: Las cantidades de las cards son generales, no respetan Responsable/Cliente/Prioridad
La cantidad mostrada en cada card SHALL ser el conteo real de todos los tickets del sistema en esa
bandeja (vía `PROC_GET_CONTEO_BANDEJAS`, agregado en la base de datos), sin aplicar los filtros de
Responsable/Cliente/Prioridad/fechas activos en la grilla — solo respeta el selector Abiertos/
Cerrados. Decisión explícita del desarrollador (2026-10-21): contar sobre el mismo array que trae la
grilla (tope `P_CANTIDAD=1000` de `PROC_GET_TICKETS_ADMIN_PORTAL`) daba conteos parciales/engañosos
cuando el sistema tiene más de 1000 tickets en una bandeja.

#### Scenario: Filtrar por responsable NO cambia las cards
- **WHEN** el operador filtra por `select-responsable = "Juan Pérez"` y la card "En gestión" muestra
  1263
- **THEN** la card "En gestión" sigue mostrando 1263 (el total general), aunque la grilla filtrada
  por Juan Pérez muestre muchos menos tickets en esa bandeja

### Requirement: Con Mostrar=Cerrados, las cards cambian a Finalizados y Cancelados
Cuando el selector "Mostrar" está en "Cerrados", el conjunto de cards SHALL reducirse a 2:
Finalizados (`COD_RESULTADO_RECLAMO` en `{5, 16}`) y Cancelados (`COD_RESULTADO_RECLAMO` en `{100,
7}`), con el mismo comportamiento de click/selección y de cantidades filtradas que las cards de
Abiertos.

#### Scenario: Cambiar a Cerrados muestra las 2 cards de cierre
- **WHEN** el operador cambia el selector "Mostrar" a "Cerrados"
- **THEN** las 6 cards de bandeja de trabajo se reemplazan por 2 cards: Finalizados y Cancelados,
  cada una con su cantidad correspondiente
