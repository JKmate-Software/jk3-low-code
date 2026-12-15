# filtro-listado-manuales Specification

## Purpose

Permite al usuario acotar el listado de manuales de `misManuales` (1125813953) a solo los
pendientes o solo los completados, usando los filtros ya visibles en pantalla.

## Requirements

### Requirement: Filtrar el listado de manuales por estado
El sistema SHALL filtrar las tarjetas de manual mostradas en `#htmlMisManuales` según el filtro
(`.mm-filtro`) que el usuario haga click, sin volver a consultar `PROC_GET_MANUALES_USUARIO`.

#### Scenario: Click en "Pendientes" oculta los manuales completados
- **WHEN** el usuario hace click en el filtro "Pendientes ([N])"
- **THEN** el sistema oculta toda tarjeta `.mm-manual-card` cuyo manual esté 100% completado
  (`porcentaje === 100`) y deja visibles solo las tarjetas de manuales pendientes

#### Scenario: Click en "Completados" oculta los manuales pendientes
- **WHEN** el usuario hace click en el filtro "Completados ([N])"
- **THEN** el sistema oculta toda tarjeta `.mm-manual-card` cuyo manual no esté 100% completado y
  deja visibles solo las tarjetas de manuales completados

#### Scenario: Click en "Todos" vuelve a mostrar el listado completo
- **WHEN** el usuario hace click en el filtro "Todos", habiendo un filtro distinto activo
- **THEN** el sistema muestra nuevamente todas las tarjetas `.mm-manual-card`, sin ocultar ninguna
  por estado

### Requirement: Resaltar visualmente el filtro activo
El sistema SHALL reflejar en todo momento cuál de los tres filtros (Todos/Pendientes/Completados)
está aplicado, moviendo la clase `mm-filtro-activo` al filtro clickeado y quitándosela a los otros
dos.

#### Scenario: El filtro clickeado queda resaltado y los demás no
- **WHEN** el usuario hace click en cualquiera de los tres filtros
- **THEN** ese filtro queda con la clase `mm-filtro-activo` y ningún otro filtro la conserva

### Requirement: Los contadores de la barra de filtros no cambian al filtrar
El sistema SHALL mantener sin recalcular los valores de "Pendientes ([N])" y "Completados ([N])"
mostrados en la barra de filtros al aplicar cualquiera de los tres filtros, ya que reflejan el
`tally` global y no la cantidad de tarjetas visibles en cada momento.

#### Scenario: Los contadores no cambian al alternar filtros
- **WHEN** el usuario alterna entre "Todos", "Pendientes" y "Completados"
- **THEN** los números mostrados junto a "Pendientes" y "Completados" en la barra de filtros
  permanecen iguales a los calculados por `armarViewModelManuales` al cargar el listado
