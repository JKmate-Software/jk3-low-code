# grid-mis-pendientes-ancho-completo Specification

## Purpose

Garantiza que, en la solapa "Mis pendientes" de `misTicketsInterno`, las cards de `#contenedor-mis-pendientes` siempre ocupen el 100% del ancho disponible, sin dejar una columna vacía cuando la cantidad de cards no completa una fila entera del grid Bootstrap vigente.

## Requirements

### Requirement: Grid de Mis Pendientes sin hueco al final de fila
El contenedor `#contenedor-mis-pendientes` SHALL distribuir sus cards `.card-bandeja-trabajo` de
forma que, para cualquier cantidad de cards que no sea múltiplo exacto del número de columnas del
breakpoint activo (`row-cols-1`, `row-cols-sm-2`, `row-cols-md-3`, `row-cols-xl-6`), las cards
presentes ocupen el 100% del ancho de la fila, sin dejar un espacio vacío del tamaño de una columna
adicional.

#### Scenario: 5 cards en breakpoint xl (row-cols-xl-6)
- **WHEN** `renderizarCardsMisPendientes` pinta las 5 cards fijas de "Mis pendientes" dentro de
  `#contenedor-mis-pendientes` y el viewport está en el breakpoint `xl` (6 columnas)
- **THEN** las 5 cards ocupan el 100% del ancho de la fila, sin ninguna columna vacía al final

#### Scenario: Cantidad de cards múltiplo exacto de columnas
- **WHEN** la cantidad de cards visibles en `#contenedor-mis-pendientes` coincide exactamente con el
  número de columnas del breakpoint activo (ej. 3 cards en `row-cols-md-3`)
- **THEN** el layout se comporta igual que hoy: cada card ocupa su columna, sin huecos ni
  superposición

#### Scenario: Compatibilidad con `#contenedor-bandejas-trabajo`
- **WHEN** se aplica el fix de layout a `#contenedor-mis-pendientes`
- **THEN** `#contenedor-bandejas-trabajo` (grilla de bandejas de equipo, misma clase
  `.card-bandeja-trabajo` y mismas clases `row-cols-*`) sigue funcionando sin cambios de
  comportamiento, salvo que el mismo ajuste de grid le aplique naturalmente sin romper su layout
